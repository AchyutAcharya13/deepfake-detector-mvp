# serve_mvp.ps1 — serve the release folder locally on port 8000
# Usage: run from the repository root in PowerShell:
#   .\scripts\serve_mvp.ps1

$port = 8000
$releaseDir = Join-Path (Resolve-Path "$(Split-Path -Parent $PSScriptRoot)\release") ""
if (-not (Test-Path $releaseDir)) {
  Write-Error "Release folder not found: $releaseDir"
  exit 1
}

Write-Host "Serving $releaseDir on http://localhost:$port"
# Use Python's simple server if available
$python = (Get-Command python -ErrorAction SilentlyContinue) -or (Get-Command python3 -ErrorAction SilentlyContinue)
if ($python) {
  & $python.Path -m http.server $port --directory $releaseDir
} else {
  Write-Error "Python not found. Please run: cd release ; python -m http.server 8000"
}
