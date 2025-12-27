# copy_tflite_dll.ps1
# Usage: Run this from PowerShell. It will search the local pub cache for
# libtensorflowlite_c-win.dll (from any tflite_flutter package) and copy the
# first match into the Flutter windows build runner Debug blobs folder.

$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Resolve-Path (Join-Path $scriptDir "..")
$pubCache = Join-Path $env:LOCALAPPDATA "Pub\Cache\hosted\pub.dev"

if (-not (Test-Path $pubCache)) {
    Write-Error "Pub cache folder not found: $pubCache`nEnsure Flutter and pub have run at least once on this machine."
    exit 2
}

Write-Host "Searching pub cache for libtensorflowlite_c-win.dll..."
$found = Get-ChildItem -Path $pubCache -Filter libtensorflowlite_c-win.dll -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1

if (-not $found) {
    Write-Host "No prebuilt libtensorflowlite_c-win.dll found in pub cache."
    Write-Host "Try: flutter pub cache repair ; flutter pub get and then run this script again."
    exit 1
}

$source = $found.FullName
Write-Host "Found DLL: $source"

# Destination paths inside the project build output (Debug). Create if missing.
$destBlobs = Join-Path $repoRoot "build\windows\x64\runner\Debug\blobs"
$destRunner = Join-Path $repoRoot "build\windows\x64\runner\Debug"

New-Item -ItemType Directory -Force -Path $destBlobs | Out-Null

Copy-Item -Path $source -Destination $destBlobs -Force
Write-Host "Copied to: $destBlobs"

# Also copy into runner Debug (may help if another path is expected)
Copy-Item -Path $source -Destination $destRunner -Force
Write-Host "Also copied to: $destRunner"

Write-Host "Done. Now run:`n  flutter clean`n  flutter run -d windows -v`nIf the build still fails, paste the verbose log for further diagnosis."