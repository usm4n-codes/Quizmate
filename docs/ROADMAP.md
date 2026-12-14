# QuizMate progress

Updated: 2026-12-15.

Current stage: the user deployed Flask on Railway at https://quizmate-backend-production.up.railway.app. Supabase remains the durable platform; the laptop API/LAN workflow remains a development fallback. This supersedes earlier local-first, Railway-later and AWS deployment plans. Earlier dated sections below record historical milestones.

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


## Multiple lectures and whole-subject quizzes (2026-12-14)
- Backed up the previous working milestone on GitHub before implementation (`1548995`).
- Added One file / Selected files / Whole subject scopes. Selection is preserved while switching scopes; refresh removes unavailable selected IDs. Failed/processing files cannot be selected. Selected-files scope allows 1–10 files; whole-subject search supports larger lecture collections through the existing scoped vector RPC.
- Backend validates scope/IDs and every selected file before embedding; rejects ambiguous, empty, duplicate or oversized selections. Relevant passages from multiple files share the 12-passage context budget instead of allowing one lecture to dominate. Single-file and legacy request formats continue to work. No database migration or replacement of saved quizzes/embeddings.
- Whole-subject search is topic based; neither scope promises that every selected lecture contributes a question. The UI explains this distinction.
- Validation: 37 backend tests passed with mocked providers, ten Flutter tests passed, and Flutter analysis is clean. New coverage includes ownership rejection before AI calls, exact scope routing, legacy requests, invalid scope combinations, context limits, no fallback outside selected files and scope-switching UI state.
- Final verification in the Android Studio checkout: all 37 backend tests and ten Flutter tests passed; analysis and whitespace checks were clean; the 32-bit Android debug APK built, installed with existing data retained, and launched. The restarted local backend returned healthy. A live Gemini test retrieved two synthetic lectures and generated three citation/evidence-validated questions without Supabase writes. Full manual quiz interaction on the tablet has not been claimed.


## Repository cleanup (2026-12-14)
- Removed the unused Cupertino icon dependency and Flutter template comments; retained application features, both platform projects and the lockfile.
- Removed the obsolete Render blueprint. Supabase remains the durable platform; local API hosting continues, with Railway planned later. See DEPLOYMENT.md.
- Documented the active project structure and ignored Python tooling caches. Historical workspace copies are archived separately; the local supervisor remains available.
- Validation: backend unit tests, Flutter analysis and Flutter widget tests passed during cleanup. No production deployment or new live-provider verification is claimed.


## Delete subjects, files and quizzes (2026-12-14)
- Added authenticated, owner-filtered DELETE routes for subjects, documents and quizzes. File/subject cleanup uses exact owned Storage paths before database deletion. Existing cascade constraints remove dependent chunks and attempts; no migration is required.
- Subject deletion visits all document pages, including more than 100 files. File deletion preserves saved quiz source snapshots and attempts. Quiz deletion preserves uploaded files. Subject deletion removes its files, quizzes and attempts.
- Added labeled delete buttons and explicit confirmation dialogs on Home, Notes and Quizzes. Cancel sends no deletion; failures retain the item, and successful file deletion removes stale quiz-source selections. Duplicate actions are disabled while deletion is pending.
- A per-user/subject mutation gate rejects overlapping upload, generation, submission or deletion with HTTP 409 in the supported single-process server. Distributed lifecycle coordination and durable cleanup remain prerequisites for multiple API workers/replicas.
- Verification: 50 backend unit tests with mocked providers, 15 Flutter tests, clean Flutter analysis and whitespace checks, and a successful Android armeabi-v7a debug build. The APK installed on the connected tablet with existing app data retained. The local backend was restarted, returned healthy, and rejected unauthenticated requests to all three DELETE routes with 401 without touching user data.
- Real authenticated deletion against Supabase and manual tablet confirmation remain separate end-to-end checks. Storage/database deletion is not a shared transaction; partial failures retain database paths for refresh and explicit retry. Supabase remains the durable platform; Railway hosting remains a later stage.


## Registration, Google authentication and branding (2026-12-14)
- Added email registration with password confirmation and server-confirmation messaging; existing email/password sign-in remains. Both account modes offer Continue with Google through Supabase browser OAuth and PKCE. Google creates new accounts or signs existing accounts in through the same flow; launching the browser never opens Home without a real session.
- Registered `com.quizmate.app://auth/callback` on Android and iOS, with Flutter's default deep-link navigation disabled in favor of Supabase/app-links handling. Added callback error display. Session persistence, backend token verification and resource ownership are preserved.
- Created an original QuizMate book/checkmark/Q logo with the built-in image tool. Added native launcher icons and launch screens, reused the logo on authentication/Home, and added a Flutter startup screen with initialization retry and no artificial delay. Asset generators are development-only; the original artwork and regeneration tooling are committed.
- Read-only live auth settings showed registration/email enabled, confirmation required and Google disabled. The user confirmed Google Cloud OAuth was not yet configured and requested setup steps. AUTH_SETUP.md provides the exact Google and mobile redirect URLs, test-user setup and SMTP requirements. Provider credentials/settings and verification policy were not changed.
- Verification: 50 backend unit tests with mocked providers, 24 Flutter tests including mocked authentication and startup failure/retry, clean analysis, and whitespace checks. Sign-in, sign-up and splash fixtures were rendered and inspected. The armeabi-v7a Android debug APK built and installed on the tablet with app data retained; a harmless callback URL resolved to the running QuizMate activity without creating an account or changing authentication.
- Live email registration/delivery, Google consent/new-account/returning-user flows and iOS builds remain unverified. Google must be enabled/configured before a live login can complete. Supabase remains the account/storage/database platform; Railway hosting is still a later stage.


## Railway client cutover (2026-12-15)
- Verified the user-provided public API: `/api/health` returned HTTP 200 with `status=ok`/`service=quizmate-backend`; unauthenticated `/api/subjects` returned HTTP 401. No real user data was changed by these checks.
- Switched ignored `dev-config.json` to the Railway HTTPS base URL while retaining the existing Supabase client settings. Archived the previous local configuration outside Git. Added a placeholder-only Railway client example and retained local/emulator configurations and explicit LAN overrides.
- Updated connection messages to refer to the server/internet rather than requiring the laptop. Updated the hosting guide, README, backend guide, architecture and agent guidance for the deployed stage. Google/Supabase callback URLs and all stored data remain unchanged.
- Validation: 50 backend unit tests (mocked providers), 24 Flutter tests, clean Flutter analysis and whitespace checks; the armeabi-v7a debug APK built successfully and installed on the connected tablet with app data retained. Public backend checks verify availability and authentication protection, not real authenticated upload/generation/scoring/deletion or two-user isolation.
- Remaining verification: unplug USB, use an internet connection independent of the laptop, and complete a quiz from uploaded notes plus disposable deletion/isolation tests. Keep one API worker/replica; background jobs, quotas, idempotency and distributed cleanup remain production-hardening tasks.
