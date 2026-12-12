# Deploying to Vercel

The website runs on Vercel as one Python serverless function (`api/index.py`).
Data lives in a cloud PostgreSQL database. SQLite cannot be used on Vercel.
Workbook imports run from your own computer into that database, because an
import takes minutes and the upload page has been removed.

```
Browser ──► Vercel (Django, region sin1/Singapore) ──► PostgreSQL (Neon, ap-southeast-1)
                                                        ▲
Your PC: deploy\setup-cloud-db.ps1 (migrate + import) ──┘
```

## 1. Create the PostgreSQL database (once)

Use either option. The Vercel function region in `vercel.json` must sit next to the database region (Neon ap-southeast-1 → Vercel `sin1`; Neon us-east-2 → Vercel `iad1`; Neon ap-south-1 → Vercel `bom1`).

- **Vercel dashboard → Storage → Create → Neon (Postgres)**. Connect it to the project; Vercel
  adds `DATABASE_URL` to the project's environment variables automatically.
- Or create a project at neon.tech and copy its connection string.

Copy the connection string. It looks like
`postgresql://USER:PASSWORD@ep-xxx.ap-south-1.aws.neon.tech/neondb?sslmode=require`.

## 2. Fill the database from your PC (once, then after every new workbook)

PowerShell, in the project folder:

```powershell
.\deploy\setup-cloud-db.ps1 -DatabaseUrl "postgresql://...?sslmode=require"
```

This creates the tables, imports the newest `.xlsb` in the folder (or pass
`-Workbook "D:\path\file.xlsb"`), pre-computes the dashboard, and asks for an
admin username and password.

For a later monthly refresh, skip the admin step:

```powershell
.\deploy\setup-cloud-db.ps1 -DatabaseUrl "postgresql://..." -Workbook "D:\new.xlsb" -SkipAdmin
```

## 3. Deploy the website

```powershell
npm i -g vercel              # already installed on this PC
vercel login
vercel link                  # create or choose the Vercel project
```

Set the environment variables (Production):

| Variable | Value |
|---|---|
| `DJANGO_SECRET_KEY` | long random text: `python -c "import secrets; print(secrets.token_urlsafe(50))"` |
| `DATABASE_URL` | the connection string from step 1 (already set if you used Vercel Storage) |
| `DJANGO_ALLOWED_HOSTS` | only for a custom domain, e.g. `kpi.example.com` |
| `DJANGO_CSRF_TRUSTED_ORIGINS` | only for a custom domain, e.g. `https://kpi.example.com` |

```powershell
vercel env add DJANGO_SECRET_KEY production
vercel env add DATABASE_URL production
vercel --prod
```

Open the `https://<project>.vercel.app` address and sign in with the admin from step 2.

## What was set up

| File | Purpose |
|---|---|
| `api/index.py` | Vercel entry point. Loads Django's WSGI app. |
| `vercel.json` | Sends every URL to Django. Region `sin1` (next to Neon ap-southeast-1), 60 s limit, bundles `apps/` and `config/`. |
| `.python-version` | Python 3.12 on Vercel. Tests pass on 3.12. |
| `.vercelignore` | Keeps the local database, workbooks, `.venv` and caches out of the upload. |
| `requirements.txt` | Adds `psycopg` (PostgreSQL) and `whitenoise` (CSS/JS/images). |
| `config/settings.py` | Detects Vercel. Reads `DATABASE_URL`, uses a database cache shared by all function instances, serves static files with WhiteNoise, and turns on HTTPS redirect, HTTPS-only cookies and HSTS. It refuses to start without a secret key or a database. |
| `apps/core/migrations/0002_cache_table.py` | Creates the `django_cache` table during `migrate`. |
| `deploy/setup-cloud-db.ps1` | Migrate, import and admin creation against the cloud database. |

Local development is unchanged: without `DATABASE_URL` the app uses `standing_db.sqlite3` and the file cache.

## Notes

- If you change the database region, change `"regions"` in `vercel.json` to match
  (e.g. `fra1` for Frankfurt, `iad1` for US East).
- The first request after a quiet period starts a new function (cold start, about 1–3 s).
  Dashboard results come from the database cache filled by the import, so pages stay fast.
- Users and access scopes are managed in `/admin/` on the deployed site.
