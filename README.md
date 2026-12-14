# QuizMate local development

Existing Supabase authentication now connects to a local Flask RAG quiz API. Start with [backend setup and phone connection](backend/README.md). Current decisions and outstanding live checks are in [the roadmap](docs/ROADMAP.md).

Local API -> Supabase Auth/Storage/Postgres -> Gemini embeddings -> scoped vector retrieval -> source-grounded quizzes -> scored attempts.

For a shorter Flutter launch command, copy `dev-config.example.json` to `dev-config.json`, fill in your Supabase URL and client publishable key, and run:

```powershell
flutter run --debug --dart-define-from-file=dev-config.json
```

Only the client publishable key belongs here; the service-role and Gemini keys go in `backend/.env`.

Your laptop must stay running and connected to the same Wi-Fi as the phone. This is local API hosting, not an offline app. Railway deployment comes later.

## Project structure

- `lib/`: Flutter app, shared API/configuration/theme, and auth/home/study features.
- `backend/`: Flask API, ingestion, retrieval, provider adapters, validation, SQL migrations and backend tests.
- `test/`: Flutter widget and configuration tests.
- `android/` and `ios/`: platform projects; both retained.
- `docs/`: roadmap, architecture and [hosting plan](docs/DEPLOYMENT.md).

Use this checkout as the source of truth. Historical staging copies and migration scripts in the separate development workspace are archives, not application dependencies. The local backend supervisor remains outside this repository in that workspace's `dev-runtime/` directory.

Keep `pubspec.lock`, SQL migrations, tests, local configuration and the backend virtual environment. Generated `build/`, `.dart_tool/` and Python caches are disposable; Flutter recreates build artifacts. Run `flutter clean` only when disk space or build troubleshooting warrants it, since routine cleaning slows the next build.

## Verification

Run `python -m unittest discover -s backend -v`, `flutter analyze`, and `flutter test`. Backend unit tests use mocked providers; real tablet/provider checks are separate.


## Accounts and branding

The app supports email sign-up/sign-in and Continue with Google. Follow [authentication setup](docs/AUTH_SETUP.md) to configure the Google OAuth provider, mobile redirect allowlist and confirmation-email delivery in Supabase. Google was disabled during implementation and requires this external setup before live use. These settings are independent of local versus Railway API hosting.

The QuizMate logo, launcher icons and native/Flutter splash screens share the same artwork. See [branding sources and regeneration](docs/BRANDING.md). The native icon/splash generators are development tools only.
