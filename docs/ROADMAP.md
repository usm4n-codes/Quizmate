# QuizMate progress

Updated: 2026-12-11.

User decision: run the API on the laptop now, connect Android over local Wi-Fi, deploy to Railway later. Supersedes the earlier AWS deployment plan.

Implemented locally:
- Existing Supabase login/session/logout retained.
- Flask API with verified sessions and per-user subjects, documents, quizzes and attempts.
- Private originals in Supabase Storage; versioned SQL for Postgres and 768-dimensional pgvector.
- Bounded PDF/TXT extraction, overlapping chunks and Gemini retrieval embeddings.
- User/subject-scoped vector retrieval, structured MCQs, citation and exact-quote validation.
- Answers hidden before submission; server scoring and persisted attempts.
- Flutter subjects, upload, focus-based quiz generation, saved quizzes and source-based review.
- Debug-only LAN HTTP and configurable BACKEND_URL. Waitress locally; Gunicorn/Procfile for Railway later.

Required live setup/verification:
- Apply backend/migrations/001_rag.sql to the existing Supabase project.
- Configure backend/.env, including server-only service-role and Gemini keys and an available generation model.
- Test a real upload, retrieval, generation and attempt using two users to verify isolation.
- Confirm phone access to /api/health, then the full authenticated flow on the same Wi-Fi.

Limits: synchronous processing, 5 MiB/100 pages/40 chunks per file, no OCR, no background queue, no offline mode. Failed uploads may retain private originals and partial records; only ready documents are searchable. If a process dies, a processing record can remain; refresh before re-uploading. Generated facts still require human review: structural, citation and exact-quote checks do not independently prove semantic correctness. No Railway deployment has been performed.

Next milestones: real-device verification; processing jobs with retries/idempotency; registration/password recovery; attempt-history screen; delete/cleanup controls; offline saved quizzes; Railway deployment with HTTPS.

## Local verification (2026-12-11)

18 backend unit tests pass with mocked providers. Waitress startup smoke test returned health 200 and protected subjects 401 without a token; the temporary test server was stopped. Flutter analysis has no issues, the quiz-navigation widget test passes, and the Android debug APK builds successfully in the Android Studio project. The APK build used placeholder-free compilation without runtime service configuration and was not installed or tested on a phone. The installed Windows Flutter launcher had an invalid `$git` batch command; a one-command correction restored normal Flutter startup, with its original backed up in the Codex workspace. Real Supabase/Gemini, migration and physical-phone verification remain pending user configuration.

## Light premium UI (2026-12-12)

User reports the local emulator upload, generation and quiz flow worked. Refreshed sign-in and dashboard with a shared light theme, sage accents and consistent typography. Subject Notes/Quizzes tabs now keep Add notes reachable at the bottom; missing-note states lead to upload. Quiz selection, persistent navigation and source-based result review use the same visual system. Seven Flutter tests cover configuration, answer persistence, upload access after scrolling, missing-note guidance and large-text layouts. Fixture previews were rendered and inspected. No real multi-user isolation or Railway deployment verification is claimed.


## Upload usability and DOCX (2026-12-14)
- Added a persistent Add file action on Home, a subject chooser, direct navigation into newly created subjects, and labeled upload actions on both subject tabs. Upload errors persist for retry.
- Android uses the unrestricted system picker to avoid provider MIME filtering that greyed out valid files on the tablet. The app validates PDF/TXT/DOCX extensions before reading or uploading. The user confirmed the picker fix on the tablet.
- DOCX body paragraphs and tables feed the existing chunking/embedding flow; storage uses the Word MIME type. Added migration 002 for the private bucket allowlist. Existing development bucket configuration was updated and verified without changing privacy or the size limit.
- Validation: 21 backend tests (mocked provider calls), seven Flutter tests and clean analysis. DOCX extraction tests cover paragraphs/tables, uppercase extension, malformed/empty archives and expanded ZIP size limits. Real tablet DOCX upload and quiz generation remain unverified.


## Quiz source selection and provider reliability (2026-12-14)
- Quiz setup requires a named ready file, with automatic selection when exactly one file is ready; exposes 3/5/10 requested questions. Persistent generation errors preserve the selected file and topic. Quiz screens show source filenames before answering without exposing answers or evidence.
- Added a retrieval boundary that verifies file ownership, subject, processing state and embedding model before AI calls and filters chunks before ranking. Exact ranking is bounded by the existing 40-chunk file limit; legacy clients retain subject-scoped RPC retrieval. No migration required.
- Split generated-question validation from provider adapters. Accept 1..requested validated questions, while retaining exact evidence, citation, distinct-choice and answer checks. The previous exact-count rule conflicted with the prompt allowing fewer questions.
- Distinguish quota, access/configuration, service, timeout, blocked content, truncation, empty context and malformed output failures. Retry transient HTTP 5xx once; increase the output budget to 16,384 tokens; log only safe failure metadata.
- Architecture responsibilities and remaining production constraints are recorded in ARCHITECTURE.md. Durable jobs/idempotency, cleanup, per-user rate limits and pagination remain future work.
- Live verification: Supabase settings/tables/private bucket/retrieval RPC and Gemini model availability passed. A real Gemini request produced a 768-dimensional embedding and three validated questions from synthetic notes without database writes. This does not verify the full tablet or two-user flow.
- Validation: 30 backend tests passed with mocked services, eight Flutter tests passed and Flutter analysis reported no issues. The selector test verifies that generation stays disabled until a ready file is chosen and failed files are excluded.
- Android debug builds succeeded. The universal APK hit tablet storage limits; a 68,287,820-byte armeabi-v7a APK matching the tablet installed successfully with app data retained and launched. The backend was restarted and returned healthy. A full quiz using uploaded tablet notes remains a separate manual verification.
