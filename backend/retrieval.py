"""Source selection and retrieval, independent of HTTP and quiz generation."""
import json
import math

from errors import ApiError


def retrieve_sources(store, ai, user_id, subject_id, focus, model, document_id=None):
    if document_id:
        document = store.one('qm_documents', user_id, document_id)
        if document['subject_id'] != subject_id:
            raise ApiError('File not found in this subject.', 404)
        if document['status'] != 'ready':
            raise ApiError('This file is not ready. Choose a processed file.', 422)
        if document['embedding_model'] != model:
            raise ApiError('This file uses an older study index. Upload it again.', 422)
    vector = ai.embed([focus], 'RETRIEVAL_QUERY')[0]
    if document_id:
        # A file has at most 40 chunks. Filtering BEFORE ranking prevents other
        # files from crowding the chosen file out of the subject-wide RPC.
        chunks = store.rows('qm_chunks', user_id, subject_id='eq.' + subject_id,
                            document_id='eq.' + document_id,
                            select='id,page,content,embedding', limit='40')
        matches = []
        for chunk in chunks:
            embedding = chunk['embedding']
            if isinstance(embedding, str):
                embedding = json.loads(embedding)
            norm = math.sqrt(sum(v * v for v in embedding))
            if len(embedding) != len(vector) or not norm:
                raise ApiError('The file study index is invalid. Upload it again.', 422)
            query_norm = math.sqrt(sum(v * v for v in vector))
            similarity = sum(a * b for a, b in zip(vector, embedding)) / (norm * query_norm) if query_norm else 0
            if similarity >= 0.25:
                matches.append(chunk | {'filename': document['filename'], 'similarity': similarity})
        matches.sort(key=lambda m: m['similarity'], reverse=True)
        matches = matches[:12]
    else:
        # Backwards compatibility for older installed clients.
        matches = store.call('POST', '/rest/v1/rpc/qm_match_chunks', data={
            'p_user_id': user_id, 'p_subject_id': subject_id, 'query_embedding': vector,
            'p_model': model, 'match_count': 12})
    if not matches:
        raise ApiError('No matching passages in the selected notes. Try a topic covered by the file.', 422)
    return [{'id': m['id'], 'filename': m['filename'], 'page': m['page'], 'text': m['content']}
            for m in matches]
