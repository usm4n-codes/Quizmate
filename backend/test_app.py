import unittest
from unittest.mock import Mock, patch

import requests

from app import create_app


class BackendTests(unittest.TestCase):
    def setUp(self):
        self.client = create_app({
            'TESTING': True,
            'SUPABASE_URL': 'https://example.supabase.co',
            'SUPABASE_PUBLISHABLE_KEY': 'test-publishable-key',
        }).test_client()

    def get_me(self, token='test-token'):
        return self.client.get('/api/me', headers={'Authorization': f'Bearer {token}'})

    def test_health_does_not_require_auth_or_configuration(self):
        client = create_app({'SUPABASE_URL': '', 'SUPABASE_PUBLISHABLE_KEY': ''}).test_client()
        self.assertEqual(client.get('/api/health').json['status'], 'ok')

    @patch('app.requests.get')
    def test_missing_or_malformed_token_does_not_call_supabase(self, get):
        for header in ('', 'Basic abc', 'Bearer', 'Bearer a b'):
            with self.subTest(header=header):
                response = self.client.get('/api/me', headers={'Authorization': header})
                self.assertEqual(response.status_code, 401)
        get.assert_not_called()

    @patch('app.requests.get')
    def test_verified_user_and_upstream_headers(self, get):
        get.return_value = Mock(status_code=200)
        get.return_value.json.return_value = {'id': 'user-1', 'email': 'test@example.com', 'private': 'hidden'}
        response = self.get_me()
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json, {'user': {'id': 'user-1', 'email': 'test@example.com'}})
        get.assert_called_once_with(
            'https://example.supabase.co/auth/v1/user',
            headers={'apikey': 'test-publishable-key', 'Authorization': 'Bearer test-token'},
            timeout=(3, 10), allow_redirects=False,
        )

    @patch('app.requests.get')
    def test_rejected_tokens_and_upstream_errors(self, get):
        for status, expected in ((401, 401), (403, 401), (429, 503), (500, 503), (302, 503)):
            with self.subTest(status=status):
                get.return_value = Mock(status_code=status)
                self.assertEqual(self.get_me().status_code, expected)

    @patch('app.requests.get')
    def test_network_failure(self, get):
        get.side_effect = requests.Timeout('sensitive upstream details')
        response = self.get_me()
        self.assertEqual(response.status_code, 503)
        self.assertNotIn('sensitive', response.get_data(as_text=True))

    @patch('app.requests.get')
    def test_bad_upstream_payload(self, get):
        get.return_value = Mock(status_code=200)
        for payload in ({}, [], {'id': None}):
            get.return_value.json.return_value = payload
            self.assertEqual(self.get_me().status_code, 503)
        get.return_value.json.side_effect = ValueError('invalid JSON')
        self.assertEqual(self.get_me().status_code, 503)

    @patch('app.requests.get')
    def test_missing_configuration(self, get):
        client = create_app({'SUPABASE_URL': '', 'SUPABASE_PUBLISHABLE_KEY': ''}).test_client()
        self.assertEqual(client.get('/api/me', headers={'Authorization': 'Bearer test'}).status_code, 503)
        get.assert_not_called()

    def test_routing_errors_are_json(self):
        self.assertEqual(self.client.get('/missing').status_code, 404)
        self.assertIn('error', self.client.get('/missing').json)
        self.assertEqual(self.client.post('/api/health').status_code, 405)


if __name__ == '__main__':
    unittest.main()
