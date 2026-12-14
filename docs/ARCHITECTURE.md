# QuizMate architecture

The current runtime is Flutter Android → Railway Flask API → Supabase and Gemini; the local Flask API remains a development fallback. Supabase Auth provides the session token. Flutter never receives the service key or Gemini key.

## Responsibilities

- `lib/core/api/quiz_api.dart`: authenticated transport, refresh of expired sessions, multipart upload and network errors. Mutating requests are not automatically replayed.
- Feature `*_screen.dart` files: navigation, async state and user actions. Feature `*_content.dart` files: display and callbacks, independently exercised by widget tests.
- `backend/app.py`: HTTP input validation, session verification, ownership checks, concurrency limits, persistence and server-side grading.
- `backend/ingestion.py`: bounded PDF/TXT/DOCX extraction and overlapping chunks.
- `backend/retrieval.py`: selected-file and multiple-file ownership/readiness/index checks and source retrieval. A selected file is filtered by verified user, subject and document before cosine ranking. With the enforced 40-chunk upload bound, exact ranking in Python is small and requires no schema migration. At most 12 relevant passages are sent for generation. Selected-files scope accepts 1–10 files and validates them all before embedding; relevant passages share the twelve-slot context budget by round-robin ranking so a long lecture cannot crowd out every other selected lecture. Whole-subject scope and legacy clients without `document_id` use the existing user/subject/model-scoped pgvector RPC across all eligible documents. Whole-subject retrieval searches across the subject but does not guarantee every lecture appears in a quiz.
- `backend/services.py`: Supabase REST and Gemini adapters; provider-specific request/response handling. Retry one transient HTTP 5xx response with a short delay; do not retry quota, configuration, timeout or database writes automatically.
- `backend/quiz_validation.py`: provider-independent checks for 1..requested questions, distinct choices, integer answer indexes, unique stems, known citations and exact evidence quotes. Persist only a validated quiz.

## Quiz flow

Choose one file, selected files or the whole subject → enter a topic and question count → verify ownership → embed the topic → retrieve matching passages within the chosen scope → generate structured questions → validate → save → return questions and source filenames, with answers and evidence hidden. Submission is scored using the saved answers on the server. Source excerpts and explanations become available in the review.

Gemini may return fewer questions when the passages are insufficient for the requested count. Empty results are a source/topic issue; malformed JSON, invalid citations and truncated output are provider failures. These must not all be described as a broad topic. Error logs contain status/model/action or finish reason, never provider bodies, keys or note text. These checks establish structure and traceable evidence, not semantic proof.

## Remaining constraints

Uploads and generation remain synchronous, with two expensive operations per process. Processing records can survive process termination; failed uploads can leave private originals until manually deleted. There is no durable queue, reconciliation job, per-user quota, idempotency key or pagination UI. A timeout after persistence can cause duplicate quizzes or attempts if retried. Address these together with durable processing jobs before multi-user production hosting. Do not add blind retries to writes.

Lists stop at 100 records; scanned PDFs need OCR; DOCX uses logical page 1. The 0.25 cosine threshold is a retrieval heuristic. Email registration and Google OAuth are implemented in Flutter; provider configuration and real account flows need live verification. Password recovery, offline support and production hardening remain separate milestones; Railway is deployed with cloud end-to-end verification pending. The Android package still uses the development identifier and debug release signing; production packaging needs a separate release setup.

## Verification

Run backend unittest discovery, Flutter analysis and widget tests. Live setup checks verify provider configuration separately; `python backend/smoke_gemini.py` makes a small billable embedding/generation request with synthetic notes and no database writes. Real login, two-user isolation and tablet interaction need separate end-to-end verification.

## Scope API compatibility

New clients send `scope`: `file` with `document_id`, `selected` with a unique `document_ids` list of 1–10 UUIDs, or `subject` with no file IDs. Ambiguous combinations fail before AI calls. Legacy `document_id` requests still select one file; legacy requests without any file selection retain subject-wide retrieval. An empty selected-files list never expands into a subject search. The existing database schema, embeddings and saved quizzes are retained. No migration is required. The source filename list reflects passages actually retrieved; it is not a promise of complete lecture coverage.

## Deletion

Authenticated DELETE routes verify ownership before touching data. File deletion removes the private original via the Storage API, then deletes the document row; existing foreign keys cascade its chunks. Saved quizzes retain source snapshots, explanations and attempts. Quiz deletion cascades its attempts but preserves files. Subject deletion enumerates all document pages, removes the originals in batches of 100, then deletes the subject; existing composite foreign keys cascade its documents, chunks, quizzes and attempts. No migration is required.

Storage is removed first so database rows still identify files if storage cleanup fails. A storage or database failure returns an error and keeps the UI item visible for refresh/retry. These systems do not share a transaction: after partial cleanup or a database failure, some originals may already be gone. The remaining records retain the exact paths for an explicit retry; already-missing objects are safe to remove again. A timeout may have completed deletion, so refresh before retrying. Quizzes remain usable from their saved source snapshots.

A process-local per-user/subject mutation gate rejects conflicting upload, generation, submission and deletion with HTTP 409; it releases on success and failure and does not accumulate inactive subject locks. The supported Waitress process and single Gunicorn worker use this gate. Before using multiple workers/replicas, replace it with database-coordinated lifecycle handling and a durable cleanup queue. No automatic write retries are added.


## Authentication and startup

Email sign-up and sign-in use Supabase Auth directly. New email accounts may need confirmation; no session is assumed from a user object alone. Google uses browser-based OAuth with PKCE and `com.quizmate.app://auth/callback`, registered in Android/iOS and the Supabase redirect allowlist. The same Google flow registers new users or opens existing accounts. Only Supabase auth-state events open Home; browser launch does not imply authentication. Callback errors remain visible on the auth screen. Backend token verification and ownership checks are unchanged.

Native launcher/splash assets share the QuizMate logo with Flutter. The Flutter startup screen waits for Supabase initialization, displays a retry action on failure, and introduces no artificial delay. Supabase debug logging is disabled to keep callback details out of logs. Google provider credentials and SMTP settings stay in Supabase, never in the APK. See AUTH_SETUP.md for the external setup and remaining real-device checks.
