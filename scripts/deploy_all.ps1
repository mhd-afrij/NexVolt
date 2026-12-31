param(
  [switch]$SkipTests,
  [switch]$Android,
  [string]$DeviceId = "",
  [string]$ProjectId = "nexvolt-d1e0c"
)

$ErrorActionPreference = "Stop"

Write-Host "==> 1/4 Analyzing project..." -ForegroundColor Cyan
flutter analyze --no-fatal-infos
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

if (-not $SkipTests) {
  Write-Host "==> 2/4 Running Flutter tests..." -ForegroundColor Cyan
  flutter test
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} else {
  Write-Host "==> 2/4 Skipping Flutter tests (-SkipTests)" -ForegroundColor Yellow
}

Write-Host "==> 3/4 Building Web release..." -ForegroundColor Cyan
flutter build web --release
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "==> 4/4 Deploying Firebase Hosting & Firestore rules ($ProjectId)..." -ForegroundColor Cyan
firebase deploy --only hosting,firestore:rules --project=$ProjectId
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$adbPath = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
if ($Android -or (Test-Path $adbPath)) {
  if (Test-Path $adbPath) {
    $devices = & $adbPath devices | Select-String "\tdevice$"
    if ($devices.Count -gt 0) {
      $target = if ($DeviceId) { $DeviceId } else { ($devices[0].ToString().Split("`t"))[0] }
      Write-Host "==> Bonus: Building & installing debug APK to $target..." -ForegroundColor Cyan
      flutter build apk --debug
      if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
      & $adbPath -s $target install --no-streaming -r "build\app\outputs\flutter-apk\app-debug.apk"
      if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
      & $adbPath -s $target shell am start -n "com.nexvolt.app/com.example.nexvolt.MainActivity"
    }
  }
}

Write-Host "==> Deploy complete! Live at https://$ProjectId.web.app" -ForegroundColor Green
