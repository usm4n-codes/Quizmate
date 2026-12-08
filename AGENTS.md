# QuizMate project guidance

- Read `docs/ROADMAP.md` for the current milestone and agreed architecture; update it when status changes.
- Keep Flutter feature code under `lib/features/` and Python code under `backend/`. Keep the backend small; add modules only when an implemented feature needs them.
- Use Supabase Auth, Postgres/pgvector and Storage; Flask/Gunicorn on Render; Gemini for RAG embeddings and quiz generation. Do not introduce MongoDB or shared APK API tokens.
- Follow the API contract in `backend/README.md`: `/api/` routes, JSON responses, `{"error":"message"}` failures. Verify access tokens server-side and enforce ownership on future data routes.
- Put configuration in environment variables. Never commit access tokens, Gemini keys, privileged Supabase keys or signing credentials.
- For backend changes, run `python -m unittest discover -s backend -v` from the repository root. For Flutter changes, run `flutter analyze` and `flutter test`.
- Keep deployment configuration and instructions aligned. Report local tests separately from real Supabase, Render and phone verification.
- Work in small milestones; avoid speculative abstractions and update the existing documentation rather than creating competing plans.
