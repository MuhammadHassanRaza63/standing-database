<#
  Prepares the cloud PostgreSQL database that the Vercel deployment uses.
  Run it from your own computer (the import is too long for a serverless function).

  Usage (PowerShell, from the project folder):
    .\deploy\setup-cloud-db.ps1 -DatabaseUrl "postgresql://USER:PASSWORD@HOST/DB?sslmode=require"
    .\deploy\setup-cloud-db.ps1 -DatabaseUrl "..." -Workbook "D:\path\to\file.xlsb" -SkipAdmin

  Steps: create tables -> import the workbook -> create an admin login.
  Later data refreshes: run it again with -SkipAdmin and the new workbook.
#>
param(
    [Parameter(Mandatory = $true)][string]$DatabaseUrl,
    [string]$Workbook = "",
    [switch]$SkipAdmin
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$python = Join-Path $root ".venv\Scripts\python.exe"
if (-not (Test-Path $python)) { throw "Virtual environment not found. Run: python -m venv .venv; .venv\Scripts\pip install -r requirements.txt" }

if (-not $Workbook) {
    $Workbook = Get-ChildItem -Path $root -Filter *.xlsb | Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $Workbook -or -not (Test-Path $Workbook)) { throw "Workbook not found. Pass -Workbook 'D:\path\file.xlsb'." }

# Only for this PowerShell session; nothing is written to disk.
$env:DATABASE_URL = $DatabaseUrl
$env:DJANGO_DEBUG = "0"
$env:DJANGO_SECRET_KEY = "local-setup-only"

Write-Host "1/3 Creating tables in the cloud database..." -ForegroundColor Cyan
& $python manage.py migrate --noinput
if ($LASTEXITCODE -ne 0) { throw "migrate failed" }

Write-Host "2/3 Importing $Workbook (a few minutes)..." -ForegroundColor Cyan
& $python manage.py import_workbook "$Workbook"
if ($LASTEXITCODE -ne 0) { throw "import failed" }

if (-not $SkipAdmin) {
    Write-Host "3/3 Create the admin login for the website:" -ForegroundColor Cyan
    & $python manage.py createsuperuser
}

Remove-Item Env:DATABASE_URL, Env:DJANGO_DEBUG, Env:DJANGO_SECRET_KEY
Write-Host "Cloud database is ready." -ForegroundColor Green
