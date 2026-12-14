# Hosting plan

## Current stage: local API

Run Flask/Waitress on the laptop using `backend/start-local.ps1`. Android connects over local Wi-Fi or the existing USB port forwarding. See [backend setup](../backend/README.md).

Supabase remains the authentication, private file storage and Postgres/pgvector provider at every stage. Gemini remains the embedding and quiz generation provider. Neither service moves into the API host.

## Later stage: Railway API

Railway will host only the Python API. Keep `backend/requirements.txt` and `backend/Procfile` for that stage. The Procfile starts Gunicorn and reads the host-provided `PORT`.

Configure server credentials in the hosting environment, keep the existing Supabase project and migrations, then build Flutter with the API HTTPS URL as `BACKEND_URL`. Do not put server secrets in Flutter. No cloud deployment is performed by this cleanup.

Before public multi-user hosting, resolve the durable job, idempotency, cleanup and quota constraints documented in [architecture](ARCHITECTURE.md), and verify end-to-end ownership isolation. Railway-specific provisioning and platform settings should be verified when deployment starts.

The obsolete Render blueprint has been removed to avoid maintaining a second hosting plan.
