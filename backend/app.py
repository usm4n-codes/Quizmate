"""QuizMate cloud foundation. Run locally with: flask --app app run."""

import os

import requests
from flask import Flask, jsonify, request
from werkzeug.exceptions import HTTPException


def create_app(config=None):
    app = Flask(__name__)
    app.config.from_mapping(
        SUPABASE_URL=os.getenv('SUPABASE_URL', '').rstrip('/'),
        SUPABASE_PUBLISHABLE_KEY=os.getenv('SUPABASE_PUBLISHABLE_KEY', ''),
        MAX_CONTENT_LENGTH=1024 * 1024,
    )
    if config:
        app.config.update(config)

    @app.get('/api/health')
    def health():
        # Liveness only: a Supabase outage must not cause Render restart loops.
        return jsonify(status='ok', service='quizmate-backend')

    @app.get('/api/me')
    def me():
        parts = request.headers.get('Authorization', '').split()
        if len(parts) != 2 or parts[0].lower() != 'bearer':
            return jsonify(error='A Bearer access token is required.'), 401

        url = app.config['SUPABASE_URL']
        key = app.config['SUPABASE_PUBLISHABLE_KEY']
        if not url or not key:
            return jsonify(error='Authentication is not configured.'), 503
        if not url.startswith('https://'):
            return jsonify(error='Authentication is not configured.'), 503

        try:
            response = requests.get(
                f'{url}/auth/v1/user',
                headers={'apikey': key, 'Authorization': f'Bearer {parts[1]}'},
                timeout=(3, 10),
                allow_redirects=False,
            )
            if response.status_code in (401, 403):
                return jsonify(error='Invalid or expired access token.'), 401
            if response.status_code != 200:
                return jsonify(error='Authentication service is unavailable.'), 503
            user = response.json()
            if not isinstance(user, dict) or not isinstance(user.get('id'), str) or not user['id']:
                return jsonify(error='Authentication service is unavailable.'), 503
        except (requests.RequestException, ValueError):
            return jsonify(error='Authentication service is unavailable.'), 503

        # Return only the fields Flutter needs, never tokens or full auth metadata.
        return jsonify(user={'id': user['id'], 'email': user.get('email')})

    @app.errorhandler(HTTPException)
    def http_error(error):
        return jsonify(error=error.description), error.code

    @app.errorhandler(Exception)
    def unexpected_error(error):
        app.logger.exception('Unhandled request error')
        return jsonify(error='Internal server error.'), 500

    return app


app = create_app()
