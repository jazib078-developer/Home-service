<#
.SYNOPSIS
  Starts the local persistence API server along with the Admin Web Portal
  and Customer/Worker Mobile App pointing to the shared backend.
#>

$root = Split-Path -Parent $PSScriptRoot
Write-Host "Starting Home Service Dev API on http://localhost:8085..." -ForegroundColor Cyan
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$root'; dart run tools/dev_api/bin/server.dart"

Start-Sleep -Seconds 2

Write-Host "Launching Admin Web Portal in Chrome..." -ForegroundColor Cyan
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$root\apps\admin_web'; flutter run -d chrome --dart-define=API_URL=http://localhost:8085"

Write-Host "Launching Mobile App (Windows Desktop)..." -ForegroundColor Cyan
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$root\apps\mobile_app'; flutter run -d windows --dart-define=API_URL=http://localhost:8085"
