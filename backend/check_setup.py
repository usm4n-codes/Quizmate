"""Read-only setup checks. Never prints configuration values or provider bodies."""
import os
from pathlib import Path

import requests
from dotenv import load_dotenv

load_dotenv(Path(__file__).with_name('.env'))


def main():
    failures = []

    def report(ok, label):
        print(('OK   ' if ok else 'FIX  ') + label)
        if not ok:
            failures.append(label)
        return ok

    def configured(name):
        value = os.getenv(name, '').strip()
        return value if value and 'YOUR_' not in value.upper() else ''

    def get(url, headers, params=None):
        try:
            response = requests.get(url, headers=headers, params=params, timeout=(5, 20), allow_redirects=False)
            return response.status_code, response.json()
        except (requests.RequestException, ValueError):
            return 0, {}

    url = configured('SUPABASE_URL').rstrip('/')
    client_key = configured('SUPABASE_PUBLISHABLE_KEY')
    server_key = configured('SUPABASE_SECRET_KEY') or configured('SUPABASE_SERVICE_ROLE_KEY')
    gemini_key = configured('GEMINI_API_KEY')
    generation = configured('GEMINI_GENERATION_MODEL')
    embedding = configured('GEMINI_EMBEDDING_MODEL') or 'gemini-embedding-001'
    for name in ('SUPABASE_URL', 'SUPABASE_PUBLISHABLE_KEY', 'GEMINI_API_KEY'):
        report(bool(configured(name)), f'{name} is filled in backend/.env')
    report(bool(server_key), 'SUPABASE_SECRET_KEY (or legacy SUPABASE_SERVICE_ROLE_KEY) is filled')
    if url and not url.startswith('https://'):
        report(False, 'SUPABASE_URL must use HTTPS')
        url = ''
    if url and client_key:
        status, _ = get(url + '/auth/v1/settings', {'apikey': client_key})
        report(status == 200, 'Supabase URL and client key accepted')
    if url and server_key:
        headers = {'apikey': server_key}
        if not server_key.startswith('sb_secret_'):
            headers['Authorization'] = 'Bearer ' + server_key
        for table in ('qm_subjects', 'qm_documents', 'qm_chunks', 'qm_quizzes', 'qm_attempts'):
            status, _ = get(url + '/rest/v1/' + table, headers, {'select': 'id', 'limit': '0'})
            report(status == 200, f'Database table {table} exists and server key is accepted')
        status, bucket = get(url + '/storage/v1/bucket/quizmate-notes', headers)
        report(status == 200 and isinstance(bucket, dict) and bucket.get('public') is False,
               'Private quizmate-notes storage bucket exists')
        try:
            response = requests.post(url + '/rest/v1/rpc/qm_match_chunks', headers=headers,
                json={'p_user_id': '00000000-0000-0000-0000-000000000000',
                      'p_subject_id': '00000000-0000-0000-0000-000000000000',
                      'query_embedding': [1.0] + [0.0] * 767, 'p_model': embedding, 'match_count': 1},
                timeout=(5, 20), allow_redirects=False)
            report(response.status_code == 200, 'Scoped pgvector retrieval function is callable')
        except requests.RequestException:
            report(False, 'Scoped pgvector retrieval function is callable')
    if gemini_key:
        status, payload = get('https://generativelanguage.googleapis.com/v1beta/models',
                              {'x-goog-api-key': gemini_key}, {'pageSize': '1000'})
        if report(status == 200, 'Gemini key accepted by model-list API (no generation requested)'):
            models = {m['name'].removeprefix('models/'): m for m in payload.get('models', [])}
            report(embedding in models and 'embedContent' in models[embedding].get('supportedGenerationMethods', []),
                   'Configured embedding model is listed with embedContent support')
            report(bool(generation) and generation in models and
                   'generateContent' in models[generation].get('supportedGenerationMethods', []),
                   'GEMINI_GENERATION_MODEL is listed with generateContent support')
            if not generation or generation not in models:
                choices = [name for name, m in models.items() if name.startswith('gemini-') and
                           'generateContent' in m.get('supportedGenerationMethods', []) and
                           not any(word in name for word in ('image', 'audio', 'robotics', 'computer-use'))]
                print('Available generation candidates (choose a text model with structured output):')
                print('\n'.join('  ' + name for name in choices[:30]))
    else:
        report(bool(generation), 'GEMINI_GENERATION_MODEL is filled in backend/.env')
    print('\nSetup checks passed.' if not failures else '\nFix the items above, then rerun this checker.')
    print('Real login, embeddings, generation quotas and phone access still require a full app test.')
    return 1 if failures else 0


if __name__ == '__main__':
    raise SystemExit(main())
