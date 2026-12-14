"""Local-first RAG quiz API, using Supabase Auth, Storage and pgvector."""
import os
import threading
from functools import wraps
from pathlib import Path
from uuid import UUID, uuid4

import requests
from dotenv import load_dotenv
from flask import Flask, g, jsonify, request
from werkzeug.exceptions import HTTPException
from werkzeug.utils import secure_filename

from errors import ApiError
from ingestion import extract_chunks
from services import Gemini, Store
from retrieval import retrieve_sources

load_dotenv(Path(__file__).with_name('.env'))


def identifier(value):
    try:
        return str(UUID(str(value)))
    except (ValueError, TypeError, AttributeError) as exc:
        raise ApiError('Invalid resource ID.') from exc


def body():
    value = request.get_json(silent=True)
    if not isinstance(value, dict):
        raise ApiError('A JSON object is required.')
    return value


def text_field(data, name, maximum):
    value = data.get(name)
    if not isinstance(value, str) or not value.strip() or len(value.strip()) > maximum:
        raise ApiError(f'{name} must contain 1–{maximum} characters.')
    return value.strip()


def public_quiz(quiz):
    return {k: quiz[k] for k in ('id', 'subject_id', 'title', 'created_at')} | {
        'source_files': sorted({source['filename'] for source in quiz.get('sources', [])}),
        'questions': [{'question': q['question'], 'options': q['options']} for q in quiz['questions']]}


def create_app(config=None):
    app = Flask(__name__)
    app.config.from_mapping(
        SUPABASE_URL=os.getenv('SUPABASE_URL', '').rstrip('/'),
        SUPABASE_PUBLISHABLE_KEY=os.getenv('SUPABASE_PUBLISHABLE_KEY', ''),
        SUPABASE_SERVICE_ROLE_KEY=os.getenv('SUPABASE_SERVICE_ROLE_KEY', ''),
        SUPABASE_SECRET_KEY=os.getenv('SUPABASE_SECRET_KEY', ''),
        GEMINI_API_KEY=os.getenv('GEMINI_API_KEY', ''),
        GEMINI_EMBEDDING_MODEL=os.getenv('GEMINI_EMBEDDING_MODEL', 'gemini-embedding-001'),
        GEMINI_GENERATION_MODEL=os.getenv('GEMINI_GENERATION_MODEL', ''),
        MAX_CONTENT_LENGTH=6 * 1024 * 1024,
    )
    if config:
        app.config.update(config)
    store = app.config.get('STORE') or Store(app.config)
    ai = app.config.get('AI') or Gemini(app.config)
    slots = threading.BoundedSemaphore(2)
    active_subjects = set()
    mutation_guard = threading.Lock()

    def authenticated(fn):
        @wraps(fn)
        def wrapped(*args, **kwargs):
            parts = request.headers.get('Authorization', '').split()
            if len(parts) != 2 or parts[0].lower() != 'bearer':
                raise ApiError('A Bearer access token is required.', 401)
            url, key = app.config['SUPABASE_URL'], app.config['SUPABASE_PUBLISHABLE_KEY']
            if not url.startswith('https://') or not key:
                raise ApiError('Authentication is not configured.', 503)
            try:
                response = requests.get(url + '/auth/v1/user',
                    headers={'apikey': key, 'Authorization': 'Bearer ' + parts[1]},
                    timeout=(3, 10), allow_redirects=False)
                if response.status_code in (401, 403):
                    raise ApiError('Invalid or expired access token.', 401)
                if response.status_code != 200:
                    raise ApiError('Authentication service is unavailable.', 503)
                user = response.json()
                if not isinstance(user, dict) or not isinstance(user.get('id'), str):
                    raise ValueError('Invalid user')
                g.user_id = identifier(user['id'])
                g.user = {'id': g.user_id, 'email': user.get('email')}
            except (requests.RequestException, ValueError) as exc:
                raise ApiError('Authentication service is unavailable.', 503) from exc
            return fn(*args, **kwargs)
        return wrapped

    def bounded(fn):
        @wraps(fn)
        def wrapped(*args, **kwargs):
            if not slots.acquire(blocking=False):
                raise ApiError('Server is processing other notes. Try again shortly.', 429)
            try:
                return fn(*args, **kwargs)
            finally:
                slots.release()
        return wrapped

    def subject_mutation(fn):
        """Prevent delete/write races in the supported single-process API."""
        @wraps(fn)
        def wrapped(*args, **kwargs):
            subject_id = kwargs.get('subject_id')
            if subject_id is None:
                quiz = store.one('qm_quizzes', g.user_id, identifier(kwargs['quiz_id']))
                subject_id = quiz['subject_id']
            key = (g.user_id, identifier(subject_id))
            with mutation_guard:
                if key in active_subjects:
                    raise ApiError('This subject is busy. Wait for the current operation, then retry.', 409)
                active_subjects.add(key)
            try:
                return fn(*args, **kwargs)
            finally:
                with mutation_guard:
                    active_subjects.remove(key)
        return wrapped

    @app.get('/api/health')
    def health():
        return jsonify(status='ok', service='quizmate-backend')

    @app.get('/api/me')
    @authenticated
    def me():
        return jsonify(user=g.user)

    @app.route('/api/subjects', methods=['GET', 'POST'])
    @authenticated
    def subjects():
        if request.method == 'GET':
            return jsonify(subjects=store.rows('qm_subjects', g.user_id, order='created_at.desc', limit='100'))
        name = text_field(body(), 'name', 80)
        return jsonify(subject=store.insert('qm_subjects', {'user_id': g.user_id, 'name': name})[0]), 201

    @app.get('/api/subjects/<subject_id>/documents')
    @authenticated
    def documents(subject_id):
        subject_id = identifier(subject_id)
        store.one('qm_subjects', g.user_id, subject_id)
        return jsonify(documents=store.rows('qm_documents', g.user_id,
            subject_id='eq.' + subject_id, order='created_at.desc', limit='100',
            select='id,subject_id,filename,status,chunk_count,error,created_at'))

    @app.delete('/api/subjects/<subject_id>')
    @authenticated
    @subject_mutation
    def delete_subject(subject_id):
        subject_id = identifier(subject_id)
        store.one('qm_subjects', g.user_id, subject_id)
        # The library UI stops at 100 rows, but deletion must visit every file.
        documents = []
        offset = 0
        while True:
            page = store.rows('qm_documents', g.user_id, subject_id='eq.' + subject_id,
                              order='id.asc', limit='100', offset=str(offset))
            documents.extend(page)
            if len(page) < 100:
                break
            offset += len(page)
        store.remove_originals(g.user_id, documents)
        # Existing composite foreign keys cascade documents/chunks/quizzes/attempts.
        store.delete('qm_subjects', g.user_id, subject_id)
        return jsonify(deleted=True)

    @app.delete('/api/subjects/<subject_id>/documents/<document_id>')
    @authenticated
    @subject_mutation
    def delete_document(subject_id, document_id):
        subject_id, document_id = identifier(subject_id), identifier(document_id)
        store.one('qm_subjects', g.user_id, subject_id)
        document = store.one('qm_documents', g.user_id, document_id)
        if document['subject_id'] != subject_id:
            raise ApiError('File not found in this subject.', 404)
        store.remove_originals(g.user_id, [document])
        # Chunks cascade; saved quizzes retain their independent source snapshots.
        store.delete('qm_documents', g.user_id, document_id)
        return jsonify(deleted=True)

    @app.post('/api/subjects/<subject_id>/documents')
    @authenticated
    @subject_mutation
    @bounded
    def upload(subject_id):
        subject_id = identifier(subject_id)
        store.one('qm_subjects', g.user_id, subject_id)
        file = request.files.get('file')
        if not file or not file.filename:
            raise ApiError('A file is required.')
        filename = secure_filename(file.filename)[:160]
        if not filename:
            raise ApiError('Invalid filename.')
        data = file.read(5 * 1024 * 1024 + 1)
        if not data or len(data) > 5 * 1024 * 1024:
            raise ApiError('File must contain 1 byte to 5 MiB.')
        chunks = extract_chunks(data, filename)
        doc_id = str(uuid4())
        path = f'{g.user_id}/{doc_id}/{filename}'
        store.insert('qm_documents', {'id': doc_id, 'user_id': g.user_id,
            'subject_id': subject_id, 'filename': filename, 'storage_path': path,
            'status': 'processing', 'embedding_model': app.config['GEMINI_EMBEDDING_MODEL']})
        try:
            store.call('POST', '/storage/v1/object/quizmate-notes/' + path,
                       content=data, mime=('application/pdf' if filename.lower().endswith('.pdf') else
                             'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
                             if filename.lower().endswith('.docx') else 'text/plain'))
            vectors = ai.embed([c['content'] for c in chunks], 'RETRIEVAL_DOCUMENT')
            store.insert('qm_chunks', [c | {'user_id': g.user_id, 'subject_id': subject_id,
                'document_id': doc_id, 'embedding': vector}
                for c, vector in zip(chunks, vectors, strict=True)])
            document = store.update('qm_documents', g.user_id, doc_id,
                {'status': 'ready', 'chunk_count': len(chunks), 'error': None})[0]
        except Exception as exc:
            try:
                store.update('qm_documents', g.user_id, doc_id,
                    {'status': 'failed', 'error': 'Processing failed. Upload again after checking server configuration/quota.'})
            except Exception:
                app.logger.warning('Could not persist failed document status')
            raise exc
        return jsonify(document=document), 201

    @app.route('/api/subjects/<subject_id>/quizzes', methods=['GET', 'POST'])
    @authenticated
    def quizzes(subject_id):
        subject_id = identifier(subject_id)
        store.one('qm_subjects', g.user_id, subject_id)
        if request.method == 'GET':
            return jsonify(quizzes=store.rows('qm_quizzes', g.user_id, subject_id='eq.' + subject_id,
                select='id,subject_id,title,created_at', order='created_at.desc', limit='100'))
        return generate_quiz(subject_id=subject_id)

    @subject_mutation
    @bounded
    def generate_quiz(subject_id):
        store.one('qm_subjects', g.user_id, subject_id)
        data = body()
        focus = text_field(data, 'focus', 300)
        count = data.get('count', 5)
        if type(count) is not int or not 1 <= count <= 10:
            raise ApiError('count must be an integer from 1 to 10.')
        scope = data.get('scope')
        if scope is None:
            if 'document_ids' in data:
                raise ApiError('Specify scope when selecting multiple files.')
            scope = 'file' if data.get('document_id') is not None else 'subject'
        if scope not in ('file', 'selected', 'subject'):
            raise ApiError('scope must be file, selected or subject.')
        document_id = None
        document_ids = None
        if scope == 'file':
            if 'document_ids' in data:
                raise ApiError('Use document_id for a single-file quiz.')
            document_id = identifier(data.get('document_id'))
        elif scope == 'selected':
            if data.get('document_id') is not None:
                raise ApiError('Use document_ids for selected-files quizzes.')
            ids = data.get('document_ids')
            if not isinstance(ids, list) or not 1 <= len(ids) <= 10:
                raise ApiError('Choose 1–10 files, or use whole subject for more lectures.')
            document_ids = [identifier(value) for value in ids]
            if len(set(document_ids)) != len(document_ids):
                raise ApiError('Selected file IDs must be unique.')
        elif data.get('document_id') is not None or 'document_ids' in data:
            raise ApiError('Whole-subject scope cannot include file IDs.')
        sources = retrieve_sources(store, ai, g.user_id, subject_id, focus,
                                   app.config['GEMINI_EMBEDDING_MODEL'], document_id,
                                   document_ids=document_ids)
        questions = ai.generate(focus, count, sources)
        quiz = store.insert('qm_quizzes', {'user_id': g.user_id, 'subject_id': subject_id,
            'title': focus, 'questions': questions, 'sources': sources})[0]
        return jsonify(quiz=public_quiz(quiz)), 201

    @app.get('/api/quizzes/<quiz_id>')
    @authenticated
    def quiz_detail(quiz_id):
        return jsonify(quiz=public_quiz(store.one('qm_quizzes', g.user_id, identifier(quiz_id))))

    @app.delete('/api/quizzes/<quiz_id>')
    @authenticated
    @subject_mutation
    def delete_quiz(quiz_id):
        quiz_id = identifier(quiz_id)
        store.one('qm_quizzes', g.user_id, quiz_id)
        store.delete('qm_quizzes', g.user_id, quiz_id)
        return jsonify(deleted=True)

    @app.post('/api/quizzes/<quiz_id>/attempts')
    @authenticated
    @subject_mutation
    def submit(quiz_id):
        quiz = store.one('qm_quizzes', g.user_id, identifier(quiz_id))
        answers = body().get('answers')
        if (not isinstance(answers, list) or len(answers) != len(quiz['questions']) or
                any(type(a) is not int or a not in (-1, 0, 1, 2, 3) for a in answers)):
            raise ApiError('Provide one answer per question: 0–3, or -1 to skip.')
        score = sum(a == q['answer_index'] for a, q in zip(answers, quiz['questions']))
        attempt = store.insert('qm_attempts', {'user_id': g.user_id, 'quiz_id': quiz['id'],
            'answers': answers, 'score': score, 'total': len(answers)})[0]
        return jsonify(attempt=attempt, review=quiz['questions'], sources=quiz['sources']), 201

    @app.get('/api/attempts')
    @authenticated
    def attempts():
        return jsonify(attempts=store.rows('qm_attempts', g.user_id, order='created_at.desc', limit='100'))

    @app.errorhandler(ApiError)
    def api_error(error):
        return jsonify(error=str(error)), error.status

    @app.errorhandler(HTTPException)
    def http_error(error):
        return jsonify(error=error.description), error.code

    @app.errorhandler(Exception)
    def unexpected_error(error):
        app.logger.error('Unhandled request failure: %s', type(error).__name__)
        return jsonify(error='Internal server error.'), 500

    return app


app = create_app()

if __name__ == '__main__':
    from waitress import serve
    serve(app, host='0.0.0.0', port=int(os.getenv('PORT', '5000')), threads=4)
