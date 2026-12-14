# QuizMate hosting

## Railway deployment

The user deployed the backend from GitHub through Railway. The public API is:

```text
https://quizmate-backend-production.up.railway.app
```

On 2026-12-15, a live GET to `/api/health` returned 200 with `status=ok` and `service=quizmate-backend`; GET `/api/subjects` without authentication returned 401. The user's deployment logs show Gunicorn listening on port 8080 and a successful Railway healthcheck. Actual authenticated upload, retrieval, generation, scoring, deletion and two-user isolation still require end-to-end checks on the cloud-backed app.

Only Flask runs in Railway. Supabase retains Auth, private originals and Postgres/pgvector; Gemini remains the AI provider. Existing subjects, embeddings and quizzes are not migrated or reset. Google continues to use the Supabase OAuth callback and existing app callback, independently of the API hostname.

## Service settings

- Source: `usm4n-codes/Quizmate`, branch `main`, root directory `/backend`.
- Build: Railpack with Python 3.13 and `requirements.txt`.
- Start: `gunicorn app:app --bind 0.0.0.0:$PORT --workers 1 --threads 4 --timeout 600` (also recorded in `backend/Procfile`).
- One replica, one worker. The subject mutation gate is process-local.
- Healthcheck: `/api/health`. Railway supplies `PORT`; the public domain targets the listening port.
- Server environment: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `SUPABASE_SECRET_KEY` (or legacy service-role fallback), `GEMINI_API_KEY`, `GEMINI_EMBEDDING_MODEL`, `GEMINI_GENERATION_MODEL`, `RAILPACK_PYTHON_VERSION=3.13`, `PYTHONUNBUFFERED=1`.
- No Railway database or persistent API disk is required for current behavior. Secrets stay in service variables, outside Git and the APK.

## Android configuration

Use `dev-config.railway.example.json` as the template for ignored `dev-config.json`. Only client settings belong there. `BACKEND_URL` is the base HTTPS address without `/api/health` or `/api`. Changing it requires rebuilding the APK because it is a compile-time Dart define. The current development config points to Railway; local and emulator examples remain available. Existing debug signing/package identity are retained so a debug APK update can keep app data. Production signing remains a separate task.

## Verification and limits

Test the full flow with disposable notes and two users. Verify operation over a different internet connection and without the laptop API or USB forwarding. Refresh after a timeout before retrying writes.

Uploads/generation remain synchronous; deployment interruption and proxy timeouts can leave processing records or completed writes with no response. The 600-second Gunicorn timeout does not override Railway's edge limits. Avoid redeploying during active writes. Before unrestricted public use or multiple API replicas, implement durable jobs, distributed lifecycle coordination, quotas, idempotency and reconciliation as described in ARCHITECTURE.md. Provider quotas and hosting usage still apply.

## Local fallback

The laptop Waitress API and LAN/USB workflow remain supported for development. See `backend/README.md`. Use an explicit local `BACKEND_URL` override for those debug builds. The Windows supervisor remains in the separate development workspace; Railway builds do not depend on it. Do not stop or remove that supervisor as a side effect of changing a client build.
