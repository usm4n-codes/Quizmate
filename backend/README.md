# QuizMate backend

Small Flask foundation for the Supabase + Gemini RAG backend. Document processing and quiz generation are future milestones; see [the roadmap](../docs/ROADMAP.md).

## Local development (PowerShell)

From `Quizmate/backend`:

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
$env:SUPABASE_URL = 'https://fuzgzsfjzjxfsnkwzirg.supabase.co'
$env:SUPABASE_PUBLISHABLE_KEY = 'YOUR_PROJECT_PUBLISHABLE_KEY'
.\.venv\Scripts\python.exe -m flask --app app run
```

`.env.example` documents settings; the app reads environment variables and does not automatically load `.env` files. Gunicorn runs on Render's Linux host; Flask's development server runs locally on Windows.

## API contract

| Request | Authentication | Success |
| --- | --- | --- |
| `GET /api/health` | None | `{"status":"ok","service":"quizmate-backend"}` |
| `GET /api/me` | `Authorization: Bearer <Supabase session access token>` | `{"user":{"id":"...","email":"..."}}` |

Errors use `{"error":"message"}`. Missing/invalid/expired tokens return 401; missing configuration or unavailable Supabase returns 503. Unknown routes return 404 and unsupported methods return 405, both as JSON. Health checks only prove this Flask process is responding; they do not prove Supabase connectivity. `/api/me` validates a user through Supabase Auth with a bounded network timeout; it does not decode an unverified JWT or use a shared app token. This adds an Auth network call to each request, an intentional simple starting point.

## Deploy to Render

First push these files to the existing Quizmate GitHub repository. Then choose **New > Blueprint**, connect that repository and select `render.yaml`. Enter the existing project's **publishable key** when prompted. No Gemini or service-role key is needed for this milestone.

Alternatively choose **New > Web Service** with:

| Setting | Value |
| --- | --- |
| Branch | `main` |
| Runtime | Python 3 |
| Root directory | `backend` |
| Instance | Free |
| Build command | `pip install -r requirements.txt` |
| Start command | `gunicorn app:app --bind 0.0.0.0:$PORT --workers 1 --threads 4 --timeout 30 --access-logfile -` |
| Health check path | `/api/health` |
| `PYTHON_VERSION` | `3.13.7` |
| `SUPABASE_URL` | `https://fuzgzsfjzjxfsnkwzirg.supabase.co` |
| `SUPABASE_PUBLISHABLE_KEY` | Your existing project's publishable key |

After deployment, open `https://YOUR-SERVICE.onrender.com/api/health`. It must return status `ok`. `/api/me` without a token must return 401. Use a valid login session access token to verify `/api/me` returns that user's ID; do not paste access tokens in GitHub or chat. Save the deployed base URL for the later Flutter connection milestone. Do not mark phone integration complete until a release APK works over mobile data with the laptop off.

Free hosting can have startup delays. No durable files belong on Render's local disk. Future uploads go to Supabase Storage, with document chunks, vectors and processing status in Postgres. Native Flutter does not need browser CORS configuration.

## Validation

```powershell
python -m unittest discover -s backend -v
```

Run from the repository root after installing backend requirements. Tests mock Supabase; live verification requires a configured publishable key and a real session. Gunicorn startup must be checked on Linux/Render.

References: [Render Flask deployment](https://render.com/docs/deploy-flask), [Supabase token verification](https://supabase.com/docs/guides/auth/jwts).
