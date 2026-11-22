# Personal Finance Tracker Database Backup Script
# Compatible with Windows PowerShell 5.1

param(
    [string]$BackupDir = "backups"
)

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $scriptDir

# Resolve backup directory path
if ([System.IO.Path]::IsPathRooted($BackupDir)) {
    $targetDir = $BackupDir
} else {
    $targetDir = Join-Path $scriptDir $BackupDir
}

# Ensure backup directory exists
if (-not (Test-Path $targetDir)) {
    New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
}

# Check source database file
$sourceDb = Join-Path $scriptDir "data\fintrack.db"
if (-not (Test-Path $sourceDb)) {
    Write-Error "Source database file not found at: $sourceDb"
    exit 1
}

# Generate filename with current date and time
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$backupFileName = "fintrack_backup_$timestamp.db"
$backupFilePath = Join-Path $targetDir $backupFileName

# Perform consistent backup using Python sqlite3 backup API
Write-Host "Backing up database to $backupFilePath..."
python -c "import sqlite3, sys; src = sqlite3.connect(sys.argv[1]); dst = sqlite3.connect(sys.argv[2]); src.backup(dst); dst.close(); src.close(); print('Backup written successfully.')" $sourceDb $backupFilePath
if ($LASTEXITCODE -ne 0) {
    Write-Error "Backup operation failed."
    exit 1
}

# Retention: keep only the 30 most recent backups
$allBackups = Get-ChildItem -Path $targetDir -Filter "fintrack_backup_*.db" | Sort-Object Name -Descending
if ($allBackups.Count -gt 30) {
    $staleBackups = $allBackups | Select-Object -Skip 30
    foreach ($stale in $staleBackups) {
        Remove-Item -Path $stale.FullName -Force
        Write-Host "Pruned old backup: $($stale.Name)"
    }
}

$remaining = (Get-ChildItem -Path $targetDir -Filter "fintrack_backup_*.db").Count
Write-Host "Backup complete. Total backups retained: $remaining (max 30)."
