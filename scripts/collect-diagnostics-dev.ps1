# Run in a separate DEV PowerShell terminal. Ctrl+C stops collection.
param([switch]$Once)
$ErrorActionPreference = 'Stop'
$collector = Join-Path $PSScriptRoot 'collect-diagnostics.py'
$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) { throw 'Python 3 is required on the Docker host.' }
do {
    & $python.Source $collector --environment develop
    if ($LASTEXITCODE -ne 0) { Write-Warning 'Diagnostic collection failed.' }
    if ($Once) { exit $LASTEXITCODE }
    Start-Sleep -Seconds 60
} while ($true)
