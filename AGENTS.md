# QuizMate guidance

- Current direction: Flutter Android uses the Railway Flask API at https://quizmate-backend-production.up.railway.app. Supabase remains Auth/Storage/Postgres and Gemini provides embeddings/generation. Local Flask/LAN remains available for development. Read docs/ROADMAP.md.
- Supabase Auth already exists. Verify session access tokens server-side; enforce resource ownership in every data route. No shared APK tokens.
- RAG is central: PDF/TXT -> overlapping chunks -> Gemini document embeddings -> Supabase pgvector -> subject/user-scoped retrieval -> grounded quizzes with source excerpts -> server-scored attempts.
- Supabase Storage/Postgres hold durable data. The service-role and Gemini keys belong only in backend/.env or hosting environment variables, never Flutter.
- Data tables and retrieval RPC are backend-only; preserve RLS, revoked client grants, composite ownership constraints and answer hiding.
- Flutter features belong under lib/features and Python under backend. Keep changes small and avoid speculative frameworks.
- Run python -m unittest discover -s backend -v, flutter analyze, and flutter test. Distinguish mocked tests from real Supabase/Gemini and phone checks.

- User preference: light premium study UI. Keep upload actions obvious, navigation accessible and typography/spacing consistent.
- User explicitly requests GitHub commits at meaningful milestones, preserving working versions before redesigns. Use real changes, current timestamps and the established author identity; keep secrets and local configuration excluded.
