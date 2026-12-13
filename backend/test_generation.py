import json
import unittest
from unittest.mock import Mock, patch
from uuid import uuid4

import requests

from errors import ApiError
from retrieval import retrieve_sources
from services import Gemini, validate_questions
from test_app import SOURCE, QUESTION, USER, SUBJECT
import test_app


class SelectedFileTests(unittest.TestCase):
    def setUp(self):
        self.store, self.ai = Mock(), Mock()
        self.document_id = str(uuid4())
        self.store.one.return_value = {'subject_id': SUBJECT, 'status': 'ready',
            'embedding_model': 'model', 'filename': 'chosen.txt'}
        self.ai.embed.return_value = [[1., 0.]]

    def retrieve(self):
        return retrieve_sources(self.store, self.ai, USER, SUBJECT, 'topic', 'model', self.document_id)

    def test_selected_file_is_filtered_before_ranking(self):
        self.store.rows.return_value = [
            {'id': 'irrelevant', 'content': 'wrong', 'page': 1, 'embedding': '[0,1]'},
            {'id': 'relevant', 'content': SOURCE['text'], 'page': 2, 'embedding': '[2,0]'}]
        sources = self.retrieve()
        self.assertEqual([s['id'] for s in sources], ['relevant'])
        self.assertEqual(sources[0]['filename'], 'chosen.txt')
        self.assertEqual(self.store.rows.call_args.args, ('qm_chunks', USER))
        self.assertEqual(self.store.rows.call_args.kwargs['document_id'], 'eq.' + self.document_id)
        self.assertEqual(self.store.rows.call_args.kwargs['subject_id'], 'eq.' + SUBJECT)
        self.store.call.assert_not_called()

    def test_wrong_subject_unready_and_stale_index_rejected_before_ai(self):
        for change in ({'subject_id': str(uuid4())}, {'status': 'processing'}, {'embedding_model': 'old'}):
            with self.subTest(change=change):
                self.store.one.return_value = {'subject_id': SUBJECT, 'status': 'ready',
                    'embedding_model': 'model', 'filename': 'chosen.txt'} | change
                with self.assertRaises(ApiError):
                    self.retrieve()
        self.ai.embed.assert_not_called()

    def test_inaccessible_file_rejected_before_ai(self):
        self.store.one.side_effect = ApiError('Not found', 404)
        with self.assertRaises(ApiError):
            self.retrieve()
        self.ai.embed.assert_not_called()


class GeminiGenerationTests(unittest.TestCase):
    def setUp(self):
        self.ai = Gemini({'GEMINI_API_KEY': 'secret', 'GEMINI_GENERATION_MODEL': 'model'})

    def result(self, reason='STOP', payload=None):
        return {'candidates': [{'finishReason': reason, 'content': {'parts': [
            {'text': json.dumps(payload if payload is not None else {'questions': [QUESTION]})}]}}]}

    def test_shorter_grounded_quiz_is_accepted_but_empty_or_oversized_is_not(self):
        self.assertEqual(validate_questions({'questions': [QUESTION]}, 5, [SOURCE]), [QUESTION])
        for questions in ([], [QUESTION, QUESTION]):
            with self.assertRaises(ValueError):
                validate_questions({'questions': questions}, 1, [SOURCE])

    def test_distinct_finish_and_validation_errors(self):
        for result, status, message in [
            (self.result('MAX_TOKENS'), 502, 'response limit'),
            (self.result('SAFETY'), 422, 'blocked'),
            (self.result(payload={'questions': []}), 422, 'do not support'),
            (self.result(payload={'questions': [QUESTION | {'evidence': 'invented unsupported quote'}]}), 502, 'invalid quiz'),
            ({'promptFeedback': {'blockReason': 'SAFETY'}}, 422, 'blocked'),
        ]:
            with self.subTest(message=message), patch.object(self.ai, 'call', return_value=result):
                with self.assertRaises(ApiError) as failure:
                    self.ai.generate('topic', 5, [SOURCE])
                self.assertEqual(failure.exception.status, status)
                self.assertIn(message, str(failure.exception))

    def test_transient_server_error_is_retried_once(self):
        bad, good = Mock(status_code=503, ok=False), Mock(status_code=200, ok=True)
        good.json.return_value = {'ok': True}
        with patch('services.requests.post', side_effect=[bad, good]) as post, patch('services.time.sleep'):
            self.assertEqual(self.ai.call('model', 'generateContent', {}), {'ok': True})
            self.assertEqual(post.call_count, 2)

    def test_quota_and_configuration_failures_are_not_retried(self):
        for status, expected in [(429, 429), (403, 503), (404, 503), (400, 503)]:
            with self.subTest(status=status), patch('services.requests.post', return_value=Mock(status_code=status, ok=False)) as post:
                with self.assertRaises(ApiError) as failure:
                    self.ai.call('model', 'generateContent', {})
                self.assertEqual(failure.exception.status, expected)
                self.assertEqual(post.call_count, 1)
                self.assertNotIn('secret', str(failure.exception))

    def test_timeout_explains_provider_failure(self):
        with patch('services.requests.post', side_effect=requests.Timeout):
            with self.assertRaises(ApiError) as failure:
                self.ai.call('model', 'generateContent', {})
            self.assertEqual(failure.exception.status, 504)


class FileApiTests(unittest.TestCase):
    setUp = test_app.ApiTests.setUp

    def test_invalid_document_id_rejected_before_ai(self):
        response = self.client.post(f'/api/subjects/{SUBJECT}/quizzes', headers=self.headers,
            json={'focus': 'Mitosis', 'document_id': 'invalid'})
        self.assertEqual(response.status_code, 400)
        self.ai.embed.assert_not_called()
