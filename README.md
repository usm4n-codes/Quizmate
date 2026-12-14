# QuizMate

Flutter study app with a Railway-hosted Flask RAG API, Supabase authentication/private Storage/Postgres/pgvector, and Gemini embeddings and quiz generation. Supabase remains the durable data platform.

## Run against Railway

The API base URL is https://quizmate-backend-production.up.railway.app. Public health is `/api/health`; data routes require a Supabase session. Initial live checks returned health 200 and unauthenticated subjects 401. These checks do not prove real upload/generation or account isolation.

For a fresh checkout, copy `dev-config.railway.example.json` to ignored `dev-config.json` and fill in only the Supabase URL and client publishable key. The active development configuration already points to Railway. Run:

```powershell
flutter run --debug --dart-define-from-file=dev-config.json
```

For the existing 32-bit tablet:

```powershell
flutter build apk --debug --target-platform android-arm --dart-define-from-file=dev-config.json
```

The app requires internet access; the laptop backend, shared Wi-Fi and USB forwarding are not required for Railway builds. Server secrets and the Gemini key belong only in Railway's environment or local `backend/.env`, never in Flutter.

## Local development

Local hosting remains supported. Use the LAN URL from `dev-config.example.json`, or override just the API address when running:

```powershell
flutter run --debug --dart-define-from-file=dev-config.json --dart-define=BACKEND_URL=http://YOUR_LAPTOP_IP:5000
```

Start the laptop API and connect over the same Wi-Fi; see [backend setup](backend/README.md). Emulator HTTP configuration remains separate. Local HTTP is debug-only; cloud and release builds use HTTPS. See [deployment details](docs/DEPLOYMENT.md) and [roadmap](docs/ROADMAP.md).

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

The app supports email sign-up/sign-in and Continue with Google. Follow [authentication setup](docs/AUTH_SETUP.md) to configure the Google OAuth provider, mobile redirect allowlist and confirmation-email delivery in Supabase. Google has since been enabled in Supabase; real account flows still require device verification. These settings are independent of local versus Railway API hosting.

The QuizMate logo, launcher icons and native/Flutter splash screens share the same artwork. See [branding sources and regeneration](docs/BRANDING.md). The native icon/splash generators are development tools only.
