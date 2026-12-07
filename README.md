# QuizMate

Flutter Android study app. Current milestone: Supabase email/password login, session routing and logout.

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

Planned: Flask/Gunicorn on Render, Supabase storage and pgvector, Gemini generation and embeddings, interactive quizzes and limited offline JSON caching. These features are not implemented yet.
