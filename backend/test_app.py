import io
import unittest
from unittest.mock import Mock, patch
from uuid import uuid4

from app import create_app
from errors import ApiError
from ingestion import extract_chunks
from services import Gemini, Store, validate_questions

USER = str(uuid4())
SUBJECT = str(uuid4())
QUIZ = str(uuid4())
SOURCE = {'id': str(uuid4()), 'filename': 'biology.txt', 'page': 1,
          'text': 'Mitosis produces two genetically identical daughter cells.'}
QUESTION = {'question': 'What does mitosis produce?', 'options': ['Two identical cells', 'Four cells', 'One cell', 'No cells'],
            'answer_index': 0, 'explanation': SOURCE['text'], 'source_ids': [SOURCE['id']], 'evidence': SOURCE['text']}


class ApiTests(unittest.TestCase):
    def setUp(self):
        self.store = Mock()
        self.ai = Mock()
        self.app = create_app({'TESTING': True, 'SUPABASE_URL': 'https://example.supabase.co',
            'SUPABASE_PUBLISHABLE_KEY': 'test', 'STORE': self.store, 'AI': self.ai})
        self.client = self.app.test_client()
        self.auth = patch('app.requests.get')
        response = self.auth.start().return_value
        response.status_code = 200
        response.json.return_value = {'id': USER, 'email': 'student@example.com'}
        self.addCleanup(self.auth.stop)
        self.headers = {'Authorization': 'Bearer test-session'}
        self.quiz = {'id': QUIZ, 'user_id': USER, 'subject_id': SUBJECT, 'title': 'Mitosis',
                     'questions': [QUESTION], 'sources': [SOURCE], 'created_at': '2026-12-11'}

    def test_liveness_and_json_errors(self):
        self.assertEqual(self.client.get('/api/health').status_code, 200)
        self.assertEqual(self.client.get('/unknown').status_code, 404)
        self.assertIn('error', self.client.get('/unknown').json)

    def test_every_data_route_requires_auth(self):
        for method, route in [('get','/api/me'),('get','/api/subjects'),('post','/api/subjects'),
            ('get',f'/api/subjects/{SUBJECT}/documents'),('post',f'/api/subjects/{SUBJECT}/documents'),
            ('get',f'/api/subjects/{SUBJECT}/quizzes'),('post',f'/api/subjects/{SUBJECT}/quizzes'),
            ('get',f'/api/quizzes/{QUIZ}'),('post',f'/api/quizzes/{QUIZ}/attempts'),('get','/api/attempts')]:
            with self.subTest(route=route,method=method):
                self.assertEqual(getattr(self.client,method)(route).status_code,401)
        self.store.one.assert_not_called()

    def test_invalid_token(self):
        with patch('app.requests.get') as auth:
            auth.return_value.status_code = 401
            self.assertEqual(self.client.get('/api/subjects',headers=self.headers).status_code,401)
        self.store.rows.assert_not_called()

    def test_subjects_scoped_to_verified_user(self):
        self.store.rows.return_value = []
        self.assertEqual(self.client.get('/api/subjects',headers=self.headers).status_code,200)
        self.assertEqual(self.store.rows.call_args.args,('qm_subjects',USER))

    def test_ownership_checked_before_upload_or_generation(self):
        self.store.one.side_effect = ApiError('Resource not found.',404)
        for suffix in ('documents','quizzes'):
            response = self.client.post(f'/api/subjects/{SUBJECT}/{suffix}',headers=self.headers,json={'focus':'Mitosis'})
            self.assertEqual(response.status_code,404)
        self.ai.embed.assert_not_called()
        self.store.insert.assert_not_called()

    def test_quiz_answers_hidden_until_submission(self):
        self.store.one.return_value = self.quiz
        response = self.client.get(f'/api/quizzes/{QUIZ}',headers=self.headers)
        self.assertEqual(response.status_code,200)
        self.assertEqual(set(response.json['quiz']['questions'][0]),{'question','options'})
        self.assertNotIn('sources',response.json['quiz'])
        self.assertEqual(self.store.one.call_args.args,('qm_quizzes',USER,QUIZ))

    def test_attempt_graded_on_server(self):
        self.store.one.return_value = self.quiz
        self.store.insert.return_value = [{'score':1,'total':1}]
        response = self.client.post(f'/api/quizzes/{QUIZ}/attempts',headers=self.headers,json={'answers':[0],'score':999})
        self.assertEqual(response.status_code,201)
        self.assertEqual(self.store.insert.call_args.args[1]['score'],1)
        self.assertEqual(response.json['review'][0]['evidence'],SOURCE['text'])

    def test_invalid_answers_and_boolean_rejected(self):
        self.store.one.return_value = self.quiz
        for answers in ([],[4],[True],['0'],None):
            self.assertEqual(self.client.post(f'/api/quizzes/{QUIZ}/attempts',headers=self.headers,json={'answers':answers}).status_code,400)
        self.store.insert.assert_not_called()

    def test_no_retrieval_no_generation(self):
        self.ai.embed.return_value = [[0.1]*768]
        self.store.call.return_value = []
        response = self.client.post(f'/api/subjects/{SUBJECT}/quizzes',headers=self.headers,json={'focus':'Mitosis'})
        self.assertEqual(response.status_code,422)
        self.ai.generate.assert_not_called()
        params = self.store.call.call_args.kwargs['data']
        self.assertEqual(params['p_user_id'],USER)
        self.assertEqual(params['p_subject_id'],SUBJECT)

    def test_ingestion_persists_failure_and_never_marks_ready(self):
        self.ai.embed.side_effect = ApiError('Quota reached',429)
        response = self.client.post(f'/api/subjects/{SUBJECT}/documents',headers=self.headers,
            data={'file':(io.BytesIO((SOURCE['text']*3).encode()),'notes.txt')})
        self.assertEqual(response.status_code,429)
        self.assertEqual(self.store.update.call_args.args[-1]['status'],'failed')
        self.assertEqual(self.store.insert.call_count,1)

    def test_upload_and_generation_success(self):
        self.ai.embed.return_value = [[0.1]*768]
        self.store.update.return_value = [{'status':'ready','chunk_count':1}]
        response = self.client.post(f'/api/subjects/{SUBJECT}/documents',headers=self.headers,
            data={'file':(io.BytesIO((SOURCE['text']*3).encode()),'notes.txt')})
        self.assertEqual(response.status_code,201)
        self.assertEqual(self.ai.embed.call_args.args[1],'RETRIEVAL_DOCUMENT')
        self.store.call.return_value = [{'id':SOURCE['id'],'filename':'biology.txt','page':1,'content':SOURCE['text']}]
        self.ai.generate.return_value = [QUESTION]
        self.store.insert.return_value = [self.quiz]
        response = self.client.post(f'/api/subjects/{SUBJECT}/quizzes',headers=self.headers,json={'focus':'Mitosis','count':1})
        self.assertEqual(response.status_code,201)
        self.assertNotIn('answer_index',response.json['quiz']['questions'][0])

    def test_validation_happens_before_ai(self):
        for data in ({'focus':'x','count':True},{'focus':'x','count':11},{'focus':''}):
            self.assertEqual(self.client.post(f'/api/subjects/{SUBJECT}/quizzes',headers=self.headers,json=data).status_code,400)
        self.ai.embed.assert_not_called()


class ProcessingTests(unittest.TestCase):
    def test_chunk_overlap_and_page(self):
        chunks = extract_chunks(('a'*4000).encode(),'notes.txt')
        self.assertEqual(len(chunks),3)
        self.assertEqual(chunks[0]['page'],1)
        self.assertEqual(len(chunks[0]['content']),2000)
        self.assertEqual(chunks[0]['content'][-200:],chunks[1]['content'][:200])

    def test_invalid_uploads(self):
        for content, name in [(b'short','x.txt'),(b'\xff','x.txt'),(b'data','x.docx'),(b'not a pdf','x.pdf'),(b'a'*100000,'x.txt')]:
            with self.subTest(name=name), self.assertRaises(ApiError): extract_chunks(content,name)

    def test_source_and_evidence_validation(self):
        self.assertEqual(validate_questions({'questions':[QUESTION]},1,[SOURCE]),[QUESTION])
        for change in ({'source_ids':['invented']},{'evidence':'Invented evidence that was not uploaded'},
                       {'answer_index':True},{'options':['a','a','b','c']}):
            with self.subTest(change=change), self.assertRaises(ValueError):
                validate_questions({'questions':[QUESTION|change]},1,[SOURCE])

    def test_store_filters_owner_and_does_not_expose_provider_error(self):
        store = Store({'SUPABASE_URL':'https://example.supabase.co','SUPABASE_SERVICE_ROLE_KEY':'secret'})
        with patch('services.requests.request') as req:
            req.return_value.ok = False
            with self.assertRaises(ApiError) as failure: store.rows('qm_subjects',USER)
            self.assertNotIn('secret',str(failure.exception))
            self.assertEqual(req.call_args.kwargs['params']['user_id'],'eq.'+USER)

    def test_embedding_dimension_and_quota_validation(self):
        ai = Gemini({'GEMINI_API_KEY':'secret','GEMINI_EMBEDDING_MODEL':'gemini-embedding-001'})
        with patch.object(ai,'call',return_value={'embeddings':[{'values':[1]}]}):
            with self.assertRaises(ApiError): ai.embed(['text'],'RETRIEVAL_QUERY')
        with patch('services.requests.post') as req:
            req.return_value.status_code = 429
            with self.assertRaises(ApiError) as failure: ai.embed(['text'],'RETRIEVAL_QUERY')
            self.assertEqual(failure.exception.status,429)

    def test_modern_secret_key_is_sent_only_as_api_key(self):
        store = Store({'SUPABASE_URL':'https://example.supabase.co',
                       'SUPABASE_SECRET_KEY':'sb_secret_test'})
        with patch('services.requests.request') as req:
            req.return_value.ok = True
            req.return_value.json.return_value = []
            store.rows('qm_subjects',USER)
            headers = req.call_args.kwargs['headers']
            self.assertEqual(headers['apikey'],'sb_secret_test')
            self.assertNotIn('Authorization',headers)


if __name__ == '__main__': unittest.main()
