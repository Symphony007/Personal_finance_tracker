<#
.SYNOPSIS
    Builds the frontend and runs Fintrack in a single process.
.DESCRIPTION
    Builds the React/Vite frontend to fintrack/frontend/dist,
    then starts FastAPI with uvicorn on 127.0.0.1:8000.
    Access the web app at http://127.0.0.1:8000/
.PARAMETER Demo
    If specified, runs using the demo database (data/demo.db).
#>
param (
    [switch]$Demo
)

$ErrorActionPreference = "Stop"
$root = $PSScriptRoot

Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Fintrack — Single Process Runner" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# 1. Build Frontend
Write-Host "`n[1/2] Building frontend (Vite + React)..." -ForegroundColor Yellow
$frontendDir = Join-Path $root "fintrack\frontend"
Push-Location $frontendDir
try {
    npm run build
    if ($LASTEXITCODE -ne 0) {
        throw "Frontend build failed with exit code $LASTEXITCODE"
    }
} finally {
    Pop-Location
}
Write-Host "Frontend build completed successfully." -ForegroundColor Green

# 2. Select Database Mode
if ($Demo) {
    Write-Host "`n[2/2] Starting server in DEMO mode (data/demo.db)..." -ForegroundColor Yellow
    $env:FINTRACK_DB = "demo"
} else {
    Write-Host "`n[2/2] Starting server in PRODUCTION mode (data/fintrack.db)..." -ForegroundColor Yellow
    $env:FINTRACK_DB = ""
}

# 3. Resolve Python executable
$venvPython = Join-Path $root ".venv\Scripts\python.exe"
if (!(Test-Path $venvPython)) {
    $venvPython = "python"
}

Write-Host "`nApp running at: http://127.0.0.1:8000" -ForegroundColor Cyan
Write-Host "API docs at:    http://127.0.0.1:8000/docs" -ForegroundColor Cyan
Write-Host "Press Ctrl+C to stop.`n" -ForegroundColor Gray

& $venvPython -m uvicorn app.main:app --app-dir "$root\fintrack\backend" --host 127.0.0.1 --port 8000
