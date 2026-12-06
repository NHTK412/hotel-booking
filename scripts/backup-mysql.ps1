<#
.SYNOPSIS
  Automated MySQL 8 logical backup script for Hotel Booking v2.0 (HBV2-37).
  Supports RPO <= 15 minutes when scheduled via Task Scheduler / Cron every 15m
  (or combined with MySQL binlog archiving).
#>
param(
    [string]$ContainerName = "hotelbooking-mysql",
    [string]$Database = "hotelbooking",
    [string]$DbUser = "root",
    [Parameter(Mandatory = $true)][string]$DbPassword,
    [string]$BackupDir = ".\backups\mysql",
    [int]$RetentionDays = 7
)

$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null

$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$sqlFile = Join-Path $BackupDir "${Database}_${timestamp}.sql"
$zipFile = "${sqlFile}.zip"

Write-Host "[BACKUP] Starting single-transaction dump for '$Database'..."
docker exec $ContainerName mysqldump `
    --single-transaction --routines --triggers --events `
    -u$DbUser "-p$DbPassword" $Database | Out-File -FilePath $sqlFile -Encoding utf8

Compress-Archive -Path $sqlFile -DestinationPath $zipFile -Force
Remove-Item -Path $sqlFile -Force

$hash = (Get-FileHash -Path $zipFile -Algorithm SHA256).Hash
"$hash  $(Split-Path $zipFile -Leaf)" | Out-File -FilePath "$zipFile.sha256" -Encoding ascii

# Retention cleanup
Get-ChildItem -Path $BackupDir -Filter "${Database}_*.zip*" |
    Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-$RetentionDays) } |
    Remove-Item -Force

Write-Host "[BACKUP] Completed: $zipFile (SHA256: $hash)"
