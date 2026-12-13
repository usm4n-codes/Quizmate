import unittest
from unittest.mock import Mock, patch
from uuid import uuid4

from errors import ApiError
from retrieval import retrieve_sources
import test_app


class ScopeApiTests(unittest.TestCase):
    setUp = test_app.ApiTests.setUp

    def post(self, data):
        return self.client.post(f'/api/subjects/{test_app.SUBJECT}/quizzes', headers=self.headers,
                                json={'focus': 'Mitosis', 'count': 3} | data)

    def test_explicit_and_legacy_scopes_forward_the_exact_selection(self):
        first, second = str(uuid4()), str(uuid4())
        self.ai.generate.return_value = [test_app.QUESTION]
        self.store.insert.return_value = [self.quiz]
        for data, expected_id, expected_ids in [
            ({'scope': 'file', 'document_id': first}, first, None),
            ({'scope': 'selected', 'document_ids': [first, second]}, None, [first, second]),
            ({'scope': 'subject'}, None, None),
            ({'document_id': first}, first, None),
            ({}, None, None),
        ]:
            with self.subTest(data=data), patch('app.retrieve_sources', return_value=[test_app.SOURCE]) as retrieve:
                response = self.post(data)
                self.assertEqual(response.status_code, 201)
                self.assertEqual(retrieve.call_args.args[2:4], (test_app.USER, test_app.SUBJECT))
                self.assertEqual(retrieve.call_args.args[-1], expected_id)
                self.assertEqual(retrieve.call_args.kwargs['document_ids'], expected_ids)
                self.assertNotIn('answer_index', response.json['quiz']['questions'][0])

    def test_ambiguous_or_invalid_selection_rejected_before_ai(self):
        valid = str(uuid4())
        for data in [
            {'scope': 'invalid'}, {'scope': []}, {'scope': 'file'},
            {'scope': 'file', 'document_id': 'bad'},
            {'scope': 'file', 'document_id': valid, 'document_ids': [valid]},
            {'scope': 'selected'}, {'scope': 'selected', 'document_ids': []},
            {'scope': 'selected', 'document_ids': 'bad'},
            {'scope': 'selected', 'document_ids': [valid, valid]},
            {'scope': 'selected', 'document_ids': [str(uuid4()) for _ in range(11)]},
            {'scope': 'selected', 'document_ids': ['invalid']},
            {'scope': 'selected', 'document_ids': [valid], 'document_id': valid},
            {'scope': 'subject', 'document_id': valid},
            {'scope': 'subject', 'document_ids': []},
            {'document_ids': [valid]},
        ]:
            with self.subTest(data=data):
                self.assertEqual(self.post(data).status_code, 400)
        self.ai.embed.assert_not_called()
        self.ai.generate.assert_not_called()
        self.store.insert.assert_not_called()

    def test_unowned_selected_file_prevents_generation_and_save(self):
        first, second = str(uuid4()), str(uuid4())
        self.store.one.side_effect = [{'id': test_app.SUBJECT},
            {'subject_id': test_app.SUBJECT, 'status': 'ready',
             'embedding_model': self.app.config['GEMINI_EMBEDDING_MODEL']}, ApiError('Not found', 404)]
        response = self.post({'scope': 'selected', 'document_ids': [first, second]})
        self.assertEqual(response.status_code, 404)
        self.ai.embed.assert_not_called()
        self.store.insert.assert_not_called()


class MultiFileRetrievalTests(unittest.TestCase):
    def setUp(self):
        self.store, self.ai = Mock(), Mock()
        self.first, self.second = str(uuid4()), str(uuid4())
        self.ai.embed.return_value = [[1., 0.]]
        self.store.one.side_effect = lambda table, user, row: {
            'subject_id': test_app.SUBJECT, 'status': 'ready', 'embedding_model': 'model', 'filename': row + '.txt'}

    def retrieve(self, ids):
        return retrieve_sources(self.store, self.ai, test_app.USER, test_app.SUBJECT,
                                'topic', 'model', document_ids=ids)

    def test_multiple_files_are_scoped_and_share_the_context_budget(self):
        self.store.rows.side_effect = lambda table, user, **filters: [
            {'id': filters['document_id'] + str(n), 'page': 1, 'content': 'Evidence', 'embedding': [1., 0.]}
            for n in range(20)]
        sources = self.retrieve([self.first, self.second])
        self.assertEqual(len(sources), 12)
        self.assertEqual({s['filename'] for s in sources}, {self.first + '.txt', self.second + '.txt'})
        self.assertEqual(sum(s['filename'] == self.first + '.txt' for s in sources), 6)
        for call in self.store.rows.call_args_list:
            self.assertEqual(call.args, ('qm_chunks', test_app.USER))
            self.assertEqual(call.kwargs['subject_id'], 'eq.' + test_app.SUBJECT)
            self.assertIn(call.kwargs['document_id'], ['eq.' + self.first, 'eq.' + self.second])
            self.assertEqual(call.kwargs['limit'], '40')
        self.ai.embed.assert_called_once()
        self.store.call.assert_not_called()

    def test_no_relevant_chunks_does_not_fall_back_to_other_files(self):
        self.store.rows.return_value = [{'id': 'wrong', 'page': 1, 'content': 'Unrelated', 'embedding': [0., 1.]}]
        with self.assertRaises(ApiError) as failure:
            self.retrieve([self.first, self.second])
        self.assertEqual(failure.exception.status, 422)
        self.store.call.assert_not_called()

    def test_empty_selection_never_expands_to_subject(self):
        with self.assertRaises(ApiError):
            self.retrieve([])
        self.ai.embed.assert_not_called()
        self.store.call.assert_not_called()

    def test_subject_search_keeps_user_subject_and_model_filters(self):
        self.store.call.return_value = [{'id': 'chunk', 'filename': 'lecture.txt', 'page': 3, 'content': 'Evidence'}]
        sources = self.retrieve(None)
        self.assertEqual(sources[0]['page'], 3)
        self.store.one.assert_not_called()
        self.store.rows.assert_not_called()
        self.assertEqual(self.store.call.call_args.kwargs['data'], {
            'p_user_id': test_app.USER, 'p_subject_id': test_app.SUBJECT,
            'query_embedding': [1., 0.], 'p_model': 'model', 'match_count': 12})
