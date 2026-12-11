# QuizMate local development

Existing Supabase authentication now connects to a local Flask RAG quiz API. Start with [backend setup and phone connection](backend/README.md). Current decisions and outstanding live checks are in [the roadmap](docs/ROADMAP.md).

Local API -> Supabase Auth/Storage/Postgres -> Gemini embeddings -> scoped vector retrieval -> source-grounded quizzes -> scored attempts.

For a shorter Flutter launch command, copy `dev-config.example.json` to `dev-config.json`, fill in your Supabase URL and client publishable key, and run:

```powershell
flutter run --debug --dart-define-from-file=dev-config.json
```

Only the client publishable key belongs here; the service-role and Gemini keys go in `backend/.env`.

Your laptop must stay running and connected to the same Wi-Fi as the phone. This is local API hosting, not an offline app. Railway deployment comes later.
