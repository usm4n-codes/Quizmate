# QuizMate: progress and direction

Updated: 2026-12-08. This file is the source of truth for project status.

Goal: students turn their own study documents into source-grounded quizzes using RAG, then attempt quizzes and review saved results on an Android phone independently of the developer's laptop.

```mermaid
flowchart TD
    A[ACHIEVED: Flutter login, session routing and logout] --> B[CURRENT: Backend foundation built locally]
    B --> C[NEXT: Push and deploy to Render]
    C --> D[Connect Flutter and test release APK with laptop off]
    D --> E[Registration, subjects and per-user ownership]
    E --> F[Upload notes to Supabase Storage]
    F --> G[Extract text and split into chunks]
    G --> H[Gemini embeddings stored in Supabase pgvector]
    H --> I[RAG: retrieve relevant document passages]
    I --> J[Generate and validate quizzes with source references]
    J --> K[Interactive attempts, scores and history]
    K --> L[Limited offline caching and synchronization]
    classDef done fill:#dcfce7,stroke:#15803d,color:#14532d
    classDef current fill:#fef3c7,stroke:#b45309,color:#78350f
    class A done
    class B current
```

| Milestone | Status | Completion evidence |
| --- | --- | --- |
| Flutter authentication | Achieved | Login confirmed by user; analysis and configuration test passed at previous milestone; pushed to GitHub |
| Flask cloud foundation | Built locally | Health endpoint, Supabase-verified user endpoint, tests, Render configuration |
| Render deployment | Next | Public health endpoint and real authenticated request succeed |
| Flutter cloud integration | Planned | Release APK calls backend on another phone with laptop off |
| Registration and subjects | Planned | Students create accounts; users cannot access others' subjects |
| Document ingestion | Planned | Original files, processing status, text chunks and embeddings persist in Supabase |
| RAG quiz generation | Planned | Relevant chunks retrieved; questions, answers and source references validated and saved |
| Attempts and history | Planned | Interactive quizzes, scores and past attempts work per user |
| Offline support | Planned | Downloaded quiz attempts survive disconnection and sync without duplicates |

## Architecture decisions

- Flutter uses Supabase Auth directly; protected Flask requests carry the user's session access token.
- Flask runs through Gunicorn on Render. The first endpoint verifies the token with Supabase Auth.
- Supabase Cloud provides Postgres/pgvector and durable file storage. MongoDB is not part of this architecture; the separate old prototype is reference material.
- Gemini supplies embeddings and generation through the backend. RAG retrieves the student's passages before generation; it is the central feature.
- Future data routes must enforce ownership and database/storage policies. `/api/me` establishes identity only; it does not implement document authorization.
- Process documents and generation in bounded batches with persisted progress. Background execution while the app is closed is not promised by this foundation.
- Online AI first; downloaded JSON quizzes and offline attempts later. Drag interaction details, file limits and model selection remain decisions for their milestones.

## Working consistently

Build one milestone at a time. Keep API setup in `backend/README.md`, status here, and code beside its feature. Update this file when a milestone changes, distinguishing local completion from live deployment. Put future SQL changes in versioned migration files when database work begins. Test failure paths as well as success; keep secrets and tokens out of commits.
