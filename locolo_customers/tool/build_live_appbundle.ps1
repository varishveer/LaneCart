# Builds a Play Store AAB pointed at the live HTTPS Customers API.
# Usage:
#   powershell -ExecutionPolicy Bypass -File tool\build_live_appbundle.ps1
#   powershell -ExecutionPolicy Bypass -File tool\build_live_appbundle.ps1 -ApiUrl "https://api.yourdomain.com"

param(
  [string]$ApiUrl = "https://api.lanecart.app"
)

$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")

if ($ApiUrl -notmatch '^https://') {
  throw "Live API URL must start with https:// (got: $ApiUrl)"
}

Write-Host "Building appbundle with API_BASE_URL=$ApiUrl"
flutter build appbundle `
  --dart-define=APP_ENV=production `
  --dart-define=API_BASE_URL=$ApiUrl

Write-Host ""
Write-Host "Done. Output: build\app\outputs\bundle\release\app-release.aab"
