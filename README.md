# Standing Database — Central network KPI platform

Django + HTML/CSS/JS web app that replaces the "Central Database" sheet of
`Network KPIs Report - Grid Excellence Till Nov26.xlsb` with a real database.

## Run locally (Windows)

```powershell
python -m venv .venv
.venv\Scripts\pip install -r requirements.txt
.venv\Scripts\python manage.py migrate
.venv\Scripts\python manage.py createsuperuser
.venv\Scripts\python manage.py import_workbook "Network KPIs Report - Grid Excellence Till Nov26.xlsb"
.venv\Scripts\python manage.py runserver
```

Open http://127.0.0.1:8000 and sign in. Load each new monthly workbook with
the same `import_workbook` command.

Tests: `.venv\Scripts\python manage.py test apps`

## Pages

| Page | What it shows |
|---|---|
| Central Database (`/`) | Site counts, sub-regions, KPI insights (YTD / Last Q / Last month × Platinum+ / PGS / SB), 14-month trends, site composition. Filter by sub-region, grid, revenue group. |
| Grid performance | All grids ranked on latest-month KPIs, heat colours, chronic sites, open issues. |
| Sites | Search + 18 filters, sortable latest KPIs, CSV export of the full site master. |
| Site 360 (`/sites/<id>/`) | Profile, latest KPIs vs group average, 25-month history charts, issues. |
| Operational issues | VSWR, Down cells, T-Prime, TXN alarms, E-Band, RSL, DGs … one tracker with edit + audit history. |
| Admin | Master data, KPI catalogue and thresholds, user access scope. |

## Architecture

```
apps/core       Region > SubRegion > Grid, District, UserScope (row-level access)
apps/network    Site master (one row per site)
apps/kpis       KPI catalogue, thresholds, SiteKPIMonthly facts (site, kpi, month, value), analytics
apps/ops        Issue + IssueEvent (audit) for all operational sheets
apps/ingestion  Workbook readers, Tracker unpivot, ops importer, import_workbook command
apps/web        Pages, JSON API (/api/...), templates, static CSS/JS (no build step, no CDN JS)
```

* The wide Tracker sheet (one column per KPI per month) is stored "long":
  a new month = new rows, a new KPI = one row in **Admin › KPIs** with its
  Tracker label (`source_group`) or header word (`source_tag`). No code change.
* Re-importing a workbook replaces only the months it contains; sites missing
  from the file are marked inactive. Issue edits made in the app survive re-imports.
* User access: **Admin › User scopes** limits a user to sub-regions/grids;
  every page, API call and export respects it.

## Production

**Vercel:** see [DEPLOY.md](DEPLOY.md). It covers the cloud PostgreSQL database,
`deploy/setup-cloud-db.ps1` and `vercel --prod`.

**Own server:** set `DJANGO_DEBUG=0`, `DJANGO_SECRET_KEY`, `DJANGO_ALLOWED_HOSTS` and
`DATABASE_URL` (PostgreSQL). Serve with gunicorn (Linux) or waitress (Windows)
behind Nginx/IIS. Static files are served by WhiteNoise.

## Definitions

* Last month = latest month with data for that KPI; Last Q = 3 months ending
  there; YTD = January of that year up to last month.
* Value = average of all site-month values in the period (complaints: average
  monthly total).
* Chronic below base = cell availability under the base target for 3
  consecutive months (Platinum+/PGS < 98 %, SB < 95 %).
