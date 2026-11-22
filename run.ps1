# Personal Finance Tracker startup script
# Compatible with Windows PowerShell 5.1

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $scriptDir

Write-Host "Checking requirements..."
if (-not (Get-Command "python" -ErrorAction SilentlyContinue)) {
    Write-Error "Python is not found in PATH. Please install Python 3.11+."
    exit 1
}

if (-not (Get-Command "npm" -ErrorAction SilentlyContinue)) {
    Write-Error "npm is not found in PATH. Please install Node.js."
    exit 1
}

# Ensure data directory exists
if (-not (Test-Path "data")) {
    New-Item -ItemType Directory -Path "data" | Out-Null
}

# Install frontend dependencies if needed
if (-not (Test-Path "frontend\node_modules")) {
    Write-Host "Installing frontend dependencies..."
    Push-Location "frontend"
    npm install
    Pop-Location
}

# Build frontend
Write-Host "Building frontend assets..."
Push-Location "frontend"
npm run build
if ($LASTEXITCODE -ne 0) {
    Write-Error "Frontend build failed."
    Pop-Location
    exit 1
}
Pop-Location

# Start backend server
Write-Host "Starting Personal Finance Tracker on http://127.0.0.1:8000"
Write-Host "Press Ctrl+C to stop the server."
python -m uvicorn backend.app.main:app --host 127.0.0.1 --port 8000
