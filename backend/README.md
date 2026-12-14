# QuizMate RAG backend

Flask runs on Railway (or on your laptop for local development); Supabase provides existing authentication, private Storage and Postgres/pgvector. Gemini embeds passages and generates source-grounded quizzes. Internet is required even though the API is local.

## One-time setup

1. Open the existing Supabase project's SQL editor. Run `migrations/001_rag.sql` once. It creates only `qm_*` resources and the private `quizmate-notes` bucket. Do not rerun this migration over existing tables.
2. Copy `.env.example` to `.env`. Set the same Supabase URL/publishable key used by Flutter. Obtain the project's server-only secret key (`sb_secret_...`) and put it in `SUPABASE_SECRET_KEY`, plus a Gemini API key. An existing legacy service-role JWT can alternatively go in `SUPABASE_SERVICE_ROLE_KEY`. Set a `GEMINI_GENERATION_MODEL` that supports `generateContent` and structured output in your project. The default embedding integration uses `gemini-embedding-001`, retrieval task types, and 768 dimensions; changing it requires re-ingestion and possibly an integration/migration change. Never use the service-role or Gemini key in Flutter.
3. From the project root run:

```powershell
./backend/start-local.ps1
```

The script creates a Python venv, installs requirements, loads `.env` through the app, and starts Waitress on `0.0.0.0:5000`. To start again without reinstalling:

```powershell
./backend/.venv/Scripts/python.exe ./backend/app.py
```

Test `http://127.0.0.1:5000/api/health`. This proves liveness only, not Supabase or Gemini configuration.

## Connect the Android phone

To check configuration without printing secrets or generating quiz content, run from the project root:

```powershell
./backend/.venv/Scripts/python.exe ./backend/check_setup.py
```

If the generation model is blank and your Gemini key is valid, the checker lists available candidates. Pick a text model with structured output and put its model ID in `GEMINI_GENERATION_MODEL`. These checks verify resource existence and model-list access; they do not verify real generation quota or a signed-in user's full flow.

Keep phone and laptop on the same Wi-Fi, and keep the laptop awake with the server running. Current Wi-Fi IPv4 is `192.168.100.125`; use `ipconfig` if it changes. Open `http://192.168.100.125:5000/api/health` in the phone browser first. Do not use localhost/127.0.0.1 on the phone. Android emulator uses `http://10.0.2.2:5000` instead.

If Windows blocks the connection, allow inbound TCP 5000 for **Private networks / LocalSubnet only**. A firewall rule is not automatically created. Guest Wi-Fi/client isolation can also block connections; use a shared hotspot if necessary.

From the Flutter project root:

```powershell
flutter pub get
flutter run --debug --dart-define=BACKEND_URL=http://192.168.100.125:5000 --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

LAN HTTP is enabled only in the debug Android manifest. Release builds require an HTTPS backend. The existing Supabase login remains; after signing in, create a subject, upload a short selectable-text PDF/TXT, enter a topic, generate five questions and submit. The backend verifies the Supabase access token and ownership for every protected route. Quizzes persist and reopen; explanations/quotes appear after server-side scoring.

## API

All protected routes use `Authorization: Bearer <Supabase session access token>`. JSON errors are `{"error":"message"}`. Invalid/expired sessions return 401, unknown or unowned resources 404, invalid inputs 400, no relevant context or blocked content 422, quotas/busy server 429, invalid/truncated Gemini output or service failures 502, Gemini timeout 504, Supabase failures/missing configuration 503.

| Route | Input / result |
| --- | --- |
| GET /api/health | Public liveness |
| GET /api/me | Verified user |
| GET / POST /api/subjects | Subjects / JSON `name` |
| GET /api/subjects/{id}/documents | Processing state and filenames |
| POST /api/subjects/{id}/documents | Multipart `file`; synchronous processing |
| GET /api/subjects/{id}/quizzes | Saved quiz summaries |
| POST /api/subjects/{id}/quizzes | JSON `focus`, `count` (1–10, default 5), `scope` (`file`, `selected`, `subject`) with the corresponding file selection; see below |
| GET /api/quizzes/{id} | Questions/options and source filenames, without answers |
| POST /api/quizzes/{id}/attempts | JSON `answers`: 0–3, or -1 to skip; score/review/sources |
| GET /api/attempts | Latest 100 attempts for this user |
| DELETE /api/subjects/{id} | Remove subject, its stored files, chunks, quizzes and attempts |
| DELETE /api/subjects/{id}/documents/{document_id} | Remove one original and its indexed chunks; retain saved quizzes |
| DELETE /api/quizzes/{id} | Remove one quiz and its attempts; retain uploaded files |

Lists currently return at most 100 records. Delete buttons are available for subjects on Home and files/quizzes on their respective tabs, with confirmation of what will be removed. Subject deletion enumerates all document pages, including files beyond the first 100. Pagination UI remains future work.

## RAG behavior and limits

Uploads: 5 MiB, 100 pages, 40 chunks, UTF-8 TXT or text-based PDF. Chunks are up to 2,000 characters with 200 overlap and retain page numbers. No OCR. Extraction and embedding are synchronous; up to two expensive requests run concurrently per process. This is a prototype concurrency bound, not a per-user rate limit or cost cap.

Only `ready` documents with the configured embedding model can be retrieved. RPC retrieval filters verified user and subject before cosine ranking, selects at most twelve passages with similarity >= 0.25, and sends only those passages to Gemini. This threshold is a heuristic, not a confidence probability. Generated questions must have four distinct choices, a valid answer, known source IDs, and a verbatim supporting quote. These checks do not independently establish semantic correctness. Review generated study content.

Gemini transient HTTP 5xx responses are retried once; quota/configuration failures and timeouts are not automatically retried. Generation accepts 1 through the requested number of validated questions, preserving useful shorter quizzes. The UI offers 3, 5 or 10 questions and an explicit quiz scope. Selected-file retrieval checks ownership, subject, ready state and embedding model, then ranks at most 40 chunks in Python before selecting up to 12 passages; it does not filter an already limited subject-wide result. No new SQL migration is required. See [architecture](../docs/ARCHITECTURE.md).

On failure, documents are marked failed when possible and excluded from search. Private originals can remain until the file or subject is deleted. Restarting a process may leave processing records; refresh before deleting or re-uploading. No processing queue, automatic upload retry or automatic reconciliation is implemented. A timed-out generation/attempt might already have saved, so refresh before retrying. Note content goes to Gemini; use suitable study materials for your provider account's data terms.

Deletion returns `{"deleted": true}` only after cleanup succeeds. All database deletes filter the verified user and resource ID. Storage uses exact server-owned paths through the [Supabase Storage removal API](https://supabase.com/docs/guides/storage/management/delete-objects); SQL is not used to delete storage objects. HTTP 409 means another mutation in the same subject is in progress. Storage cleanup precedes database deletion; these are not atomic across services, and partial failure can remove some originals while retaining their database records for retry. Refresh after a timeout before retrying. See [deletion architecture](../docs/ARCHITECTURE.md#deletion) for concurrency and hosting limits.

## Railway hosting

Set Railway's service root to `backend`, install `requirements.txt`, and use the `Procfile` command. Configure the same environment variables in Railway. Supabase holds persistent data; this API requires no persistent local disk. Update Flutter's `BACKEND_URL` to the Railway HTTPS URL and rebuild. `PORT` comes from Railway. Synchronous uploads can exceed host/proxy timeouts; add a durable job worker before promising large or background uploads. The user has now deployed the service at https://quizmate-backend-production.up.railway.app. Public health and unauthenticated access checks passed; the full authenticated cloud flow remains to be verified. See [current deployment](../docs/DEPLOYMENT.md).

## Validation

From the project root: `python -m unittest discover -s backend -v`, `flutter analyze`, `flutter test`. Backend tests mock Supabase/Gemini. Real provider, SQL migration, phone connectivity and cloud deployment require separate live verification.

References: [Gemini embeddings](https://ai.google.dev/api/embeddings), [structured output](https://ai.google.dev/gemini-api/docs/structured-output), [Supabase semantic search](https://supabase.com/docs/guides/ai/semantic-search), [private storage](https://supabase.com/docs/guides/storage/security/access-control).


## DOCX uploads
Apply `migrations/002_docx_uploads.sql` once in the Supabase SQL editor to allow DOCX in the existing private storage bucket. The current development bucket has already been updated through the Storage API. The migration makes this configuration reproducible for another environment; no access policies change.

DOCX paragraphs and tables are extracted using Python ZIP/XML libraries, with no additional dependency. Headers, footers, text boxes and image OCR are not included. DOCX citations use logical page 1 because Word pagination depends on rendering. Legacy `.doc` files are unsupported. The 5 MiB upload and 40-chunk limits remain; expanded ZIP contents are limited to 20 MiB and the document XML to 8 MiB.


## Quiz scope
- One file: `{"focus":"Mitosis","count":5,"scope":"file","document_id":"FILE_UUID"}`.
- Selected files: `{"focus":"Mitosis","count":5,"scope":"selected","document_ids":["FIRST_UUID","SECOND_UUID"]}`. Choose 1–10 unique ready files from this subject. All ownership/readiness/model checks happen before Gemini calls. Matching passages are ranked within each file and interleaved within the total 12-passage limit.
- Whole subject: `{"focus":"Mitosis","count":5,"scope":"subject"}`. Searches all eligible ready files using the existing pgvector RPC, filtered by verified user, subject and embedding model. It is topic-based retrieval, not a guarantee of balanced coverage of every lecture.

Ambiguous scope/ID combinations and empty/oversized selections return 400. A selected unowned or wrong-subject file returns 404; unready/outdated files or no matching passages return 422. No silent fallback to other files occurs. Legacy requests with `document_id` still select one file; requests with neither scope nor file IDs retain subject-wide behavior. No database migration or re-embedding is needed. Saved quizzes, server-side grading and citations use the same schema.
