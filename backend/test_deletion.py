import io
import threading
import unittest
from unittest.mock import Mock, call, patch
from uuid import uuid4

from app import create_app
from errors import ApiError
from services import Store

USER, SUBJECT, DOC, QUIZ = (str(uuid4()) for _ in range(4))


def document(doc_id=DOC):
    return {'id': doc_id, 'user_id': USER, 'subject_id': SUBJECT,
            'filename': 'notes.txt', 'storage_path': f'{USER}/{doc_id}/notes.txt',
            'status': 'ready'}


class DeleteTests(unittest.TestCase):
    def setUp(self):
        self.store, self.ai = Mock(), Mock()
        self.store.one.side_effect = lambda table, user, row: {
            'qm_subjects': {'id': SUBJECT},
            'qm_documents': document(),
            'qm_quizzes': {'id': QUIZ, 'subject_id': SUBJECT},
        }[table]
        self.store.rows.return_value = []
        self.app = create_app({'TESTING': True, 'SUPABASE_URL': 'https://example.supabase.co',
                               'SUPABASE_PUBLISHABLE_KEY': 'test', 'STORE': self.store, 'AI': self.ai})
        self.client = self.app.test_client()
        auth = patch('app.requests.get')
        response = auth.start().return_value
        response.status_code = 200
        response.json.return_value = {'id': USER}
        self.addCleanup(auth.stop)
        self.headers = {'Authorization': 'Bearer test'}
        self.routes = [f'/api/subjects/{SUBJECT}',
                       f'/api/subjects/{SUBJECT}/documents/{DOC}', f'/api/quizzes/{QUIZ}']

    def test_all_delete_routes_require_authentication(self):
        for route in self.routes:
            self.assertEqual(self.client.delete(route).status_code, 401)
        self.store.one.assert_not_called()
        self.store.delete.assert_not_called()
        self.store.remove_originals.assert_not_called()

    def test_unowned_or_missing_resources_cannot_be_deleted(self):
        self.store.one.side_effect = ApiError('Resource not found.', 404)
        for route in self.routes:
            self.assertEqual(self.client.delete(route, headers=self.headers).status_code, 404)
        self.store.delete.assert_not_called()
        self.store.remove_originals.assert_not_called()
        self.assertTrue(all(c.args[1] == USER for c in self.store.one.call_args_list))

    def test_invalid_ids_do_not_reach_storage(self):
        for route in ['/api/subjects/bad', f'/api/subjects/{SUBJECT}/documents/bad', '/api/quizzes/bad']:
            self.assertEqual(self.client.delete(route, headers=self.headers).status_code, 400)
        self.store.delete.assert_not_called()
        self.store.remove_originals.assert_not_called()

    def test_file_in_another_subject_cannot_be_deleted(self):
        self.store.one.side_effect = [{'id': SUBJECT}, document() | {'subject_id': str(uuid4())}]
        response = self.client.delete(self.routes[1], headers=self.headers)
        self.assertEqual(response.status_code, 404)
        self.store.remove_originals.assert_not_called()
        self.store.delete.assert_not_called()

    def test_file_deletion_removes_original_before_record_and_preserves_quizzes(self):
        response = self.client.delete(self.routes[1], headers=self.headers)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json, {'deleted': True})
        self.assertEqual(self.store.method_calls[-2:], [
            call.remove_originals(USER, [document()]), call.delete('qm_documents', USER, DOC)])
        self.ai.embed.assert_not_called()

    def test_subject_deletion_visits_more_than_one_page_before_deleting(self):
        first = [document(str(uuid4())) for _ in range(100)]
        last = [document(str(uuid4()))]
        self.store.rows.side_effect = [first, last]
        response = self.client.delete(self.routes[0], headers=self.headers)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(self.store.rows.call_args_list, [
            call('qm_documents', USER, subject_id='eq.' + SUBJECT, order='id.asc', limit='100', offset='0'),
            call('qm_documents', USER, subject_id='eq.' + SUBJECT, order='id.asc', limit='100', offset='100')])
        self.store.remove_originals.assert_called_once_with(USER, first + last)
        self.store.delete.assert_called_once_with('qm_subjects', USER, SUBJECT)

    def test_empty_subject_and_quiz_can_be_deleted(self):
        for route in (self.routes[0], self.routes[2]):
            self.assertEqual(self.client.delete(route, headers=self.headers).status_code, 200)
        self.assertEqual(self.store.delete.call_args_list, [
            call('qm_subjects', USER, SUBJECT), call('qm_quizzes', USER, QUIZ)])
        # Quiz deletion never removes uploaded files.
        self.store.remove_originals.assert_called_once_with(USER, [])

    def test_storage_failure_keeps_database_records_and_releases_subject(self):
        self.store.remove_originals.side_effect = ApiError('Storage unavailable. Retry.', 503)
        for route in self.routes[:2]:
            self.assertEqual(self.client.delete(route, headers=self.headers).status_code, 503)
        self.store.delete.assert_not_called()
        self.store.remove_originals.side_effect = None
        self.assertEqual(self.client.delete(self.routes[1], headers=self.headers).status_code, 200)

    def test_database_failure_is_reported_and_allows_explicit_retry(self):
        self.store.delete.side_effect = ApiError('Database unavailable. Retry.', 503)
        self.assertEqual(self.client.delete(self.routes[1], headers=self.headers).status_code, 503)
        self.store.delete.side_effect = None
        self.assertEqual(self.client.delete(self.routes[1], headers=self.headers).status_code, 200)

    def test_delete_and_writes_are_blocked_during_an_upload(self):
        entered, release = threading.Event(), threading.Event()
        def embed(*args):
            entered.set()
            if not release.wait(5):
                raise RuntimeError('Test upload was not released')
            return [[0.1] * 768]
        self.ai.embed.side_effect = embed
        self.store.update.return_value = [{'status': 'ready'}]
        responses = []
        def upload():
            with self.app.test_client() as client:
                responses.append(client.post(f'/api/subjects/{SUBJECT}/documents', headers=self.headers,
                    data={'file': (io.BytesIO(b'The Sun supplies energy that drives evaporation. ' * 3), 'notes.txt')}))
        worker = threading.Thread(target=upload)
        worker.start()
        try:
            self.assertTrue(entered.wait(3))
            for route in self.routes:
                self.assertEqual(self.client.delete(route, headers=self.headers).status_code, 409)
            self.assertEqual(self.client.post(f'/api/subjects/{SUBJECT}/quizzes', headers=self.headers,
                                             json={'focus': 'Water cycle'}).status_code, 409)
            self.assertEqual(self.client.post(f'/api/quizzes/{QUIZ}/attempts', headers=self.headers,
                                             json={'answers': [0]}).status_code, 409)
            self.store.delete.assert_not_called()
        finally:
            release.set()
            worker.join(6)
        self.assertFalse(worker.is_alive())
        self.assertEqual(responses[0].status_code, 201)
        self.assertEqual(self.client.delete(self.routes[1], headers=self.headers).status_code, 200)


class DeleteStoreTests(unittest.TestCase):
    def setUp(self):
        self.store = Store({})
        self.store.call = Mock(return_value=[])

    def test_database_delete_always_filters_owner_and_id(self):
        self.store.delete('qm_quizzes', USER, QUIZ)
        self.store.call.assert_called_once_with('DELETE', '/rest/v1/qm_quizzes',
                                               params={'user_id': 'eq.' + USER, 'id': 'eq.' + QUIZ})

    def test_storage_paths_are_exact_and_batched_and_missing_objects_are_ok(self):
        docs = [document(str(uuid4())) for _ in range(101)]
        self.store.remove_originals(USER, docs)
        calls = self.store.call.call_args_list
        self.assertEqual(len(calls), 2)
        self.assertEqual(calls[0].args, ('DELETE', '/storage/v1/object/quizmate-notes'))
        self.assertEqual(calls[0].kwargs['data']['prefixes'], [d['storage_path'] for d in docs[:100]])
        self.assertEqual(calls[1].kwargs['data']['prefixes'], [docs[-1]['storage_path']])

    def test_bad_path_or_owner_rejects_entire_batch_before_storage_calls(self):
        for change in ({'user_id': str(uuid4())}, {'storage_path': 'another-user/file'},
                       {'filename': '../notes.txt'}, {'filename': 'folder\\notes.txt'}):
            with self.subTest(change=change), self.assertRaises(ApiError):
                self.store.remove_originals(USER, [document(), document() | change])
        self.store.call.assert_not_called()


if __name__ == '__main__':
    unittest.main()
