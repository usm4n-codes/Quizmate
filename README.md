# QuizMate

Flutter Android study app centered on RAG: turn uploaded notes into source-grounded quizzes.

Flutter authentication is implemented. The Render backend foundation is built locally; deployment and Flutter integration are next. See the [progress map and roadmap](docs/ROADMAP.md) and [backend setup and deployment](backend/README.md).

## Run

Create a test user in Supabase Auth, start an Android device, then run:

```powershell
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

Use only the client publishable key. Never commit Gemini keys, service-role keys, database passwords or signing credentials.

## Validation

```powershell
flutter analyze
flutter test
```

Manual checks: empty fields, incorrect password, login, session restoration and logout.

## Structure and next steps

`lib/core/config` contains launch configuration; `lib/features/auth` contains the authentication service and screens; `lib/features/home` contains the signed-in screen.

`backend/` contains Flask health and Supabase token-verification endpoints, tests and deployment instructions. `render.yaml` configures Render hosting. Document uploads, Supabase storage/pgvector, Gemini embeddings, RAG retrieval and quiz generation, interactive attempts and limited offline JSON caching remain planned.
