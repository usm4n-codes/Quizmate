"""Source selection and retrieval, independent of HTTP and quiz generation."""
import json
import math

from errors import ApiError


def retrieve_sources(store, ai, user_id, subject_id, focus, model, document_id=None, *, document_ids=None):
    if document_ids is not None and (document_id is not None or
            not isinstance(document_ids, list) or not 1 <= len(document_ids) <= 10):
        raise ApiError('Choose 1–10 files for selected-files scope.')
    selected_ids = document_ids if document_ids is not None else ([document_id] if document_id else [])
    documents = []
    # Validate EVERY selected file before any embedding/generation request.
    for selected_id in selected_ids:
        document = store.one('qm_documents', user_id, selected_id)
        if document['subject_id'] != subject_id:
            raise ApiError('File not found in this subject.', 404)
        if document['status'] != 'ready':
            raise ApiError('This file is not ready. Choose a processed file.', 422)
        if document['embedding_model'] != model:
            raise ApiError('This file uses an older study index. Upload it again.', 422)
        documents.append((selected_id, document))
    vector = ai.embed([focus], 'RETRIEVAL_QUERY')[0]
    if documents:
        # A file has at most 40 chunks. Filtering BEFORE ranking prevents other
        # files from crowding the chosen file out of the subject-wide RPC.
        ranked_files = []
        query_norm = math.sqrt(sum(v * v for v in vector))
        for selected_id, document in documents:
            chunks = store.rows('qm_chunks', user_id, subject_id='eq.' + subject_id,
                                document_id='eq.' + selected_id,
                                select='id,page,content,embedding', limit='40')
            ranked = []
            for chunk in chunks:
                embedding = chunk['embedding']
                if isinstance(embedding, str):
                    embedding = json.loads(embedding)
                norm = math.sqrt(sum(v * v for v in embedding))
                if len(embedding) != len(vector) or not norm:
                    raise ApiError('The file study index is invalid. Upload it again.', 422)
                similarity = sum(a * b for a, b in zip(vector, embedding)) / (norm * query_norm) if query_norm else 0
                if similarity >= 0.25:
                    ranked.append(chunk | {'filename': document['filename'], 'similarity': similarity})
            ranked.sort(key=lambda m: m['similarity'], reverse=True)
            if ranked:
                ranked_files.append(ranked)
        # Round-robin relevant files so one long lecture cannot consume all
        # twelve context slots. No irrelevant passages are added for coverage.
        ranked_files.sort(key=lambda rows: rows[0]['similarity'], reverse=True)
        matches = []
        for rank in range(12):
            for ranked in ranked_files:
                if rank < len(ranked) and len(matches) < 12:
                    matches.append(ranked[rank])
    else:
        # Backwards compatibility for older installed clients.
        matches = store.call('POST', '/rest/v1/rpc/qm_match_chunks', data={
            'p_user_id': user_id, 'p_subject_id': subject_id, 'query_embedding': vector,
            'p_model': model, 'match_count': 12})
    if not matches:
        raise ApiError('No matching passages in this quiz scope. Try a topic covered by the selected notes.', 422)
    return [{'id': m['id'], 'filename': m['filename'], 'page': m['page'], 'text': m['content']}
            for m in matches]
