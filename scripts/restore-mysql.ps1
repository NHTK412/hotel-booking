<#
.SYNOPSIS
  Restore drill script for Hotel Booking v2.0 MySQL 8 backups (HBV2-37).
  Verifies SHA-256 checksum, restores dump, and measures actual RTO elapsed seconds.
#>
param(
    [Parameter(Mandatory = $true)][string]$ZipBackupPath,
    [string]$ContainerName = "hotelbooking-mysql",
    [string]$TargetDatabase = "hotelbooking",
    [string]$DbUser = "root",
    [Parameter(Mandatory = $true)][string]$DbPassword
)

$ErrorActionPreference = "Stop"
$sw = [System.Diagnostics.Stopwatch]::StartNew()

if (-not (Test-Path $ZipBackupPath)) {
    throw "Backup archive not found: $ZipBackupPath"
}

$shaFile = "$ZipBackupPath.sha256"
if (Test-Path $shaFile) {
    $expectedHash = (Get-Content $shaFile).Split(" ")[0].Trim()
    $actualHash = (Get-FileHash -Path $ZipBackupPath -Algorithm SHA256).Hash
    if ($expectedHash -ne $actualHash) {
        throw "SHA-256 checksum mismatch! Expected=$expectedHash Actual=$actualHash"
    }
    Write-Host "[RESTORE] SHA-256 verified OK."
}

$tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("hb_restore_" + [Guid]::NewGuid().ToString("N"))
Expand-Archive -Path $ZipBackupPath -DestinationPath $tempDir -Force
$sqlFile = Get-ChildItem -Path $tempDir -Filter "*.sql" | Select-Object -First 1

Write-Host "[RESTORE] Restoring $($sqlFile.Name) into '$TargetDatabase'..."
Get-Content -Raw $sqlFile.FullName | docker exec -i $ContainerName mysql -u$DbUser "-p$DbPassword" $TargetDatabase

Remove-Item -Recurse -Force $tempDir
$sw.Stop()
Write-Host "[RESTORE] Completed in $([math]::Round($sw.Elapsed.TotalSeconds, 2))s (Target RTO <= 4h / 14400s)."
