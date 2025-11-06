# Run Flutter integration tests (Windows PowerShell helper)
# Usage: Open PowerShell at the repository root and run:
#   .\scripts\run_integration_tests.ps1
# The script will: check for Flutter, list connected devices, and attempt to run
# integration tests. If no device is connected it will stop and instruct you how
# to start an emulator.

Write-Host "== Integration Test Runner (PowerShell helper) ==" -ForegroundColor Cyan

# Check Flutter
try {
    $flutterVersion = flutter --version 2>&1
} catch {
    Write-Host "Could not run 'flutter'. Make sure Flutter is installed and on PATH." -ForegroundColor Red
    exit 1
}

Write-Host "Flutter found:" -ForegroundColor Green
Write-Host $flutterVersion

# Show connected devices
Write-Host "\nListing connected devices..." -ForegroundColor Cyan
$devices = flutter devices --machine | ConvertFrom-Json 2>$null
if (-not $devices) {
    Write-Host "No devices found. Start an Android emulator or connect a device and re-run this script." -ForegroundColor Yellow
    Write-Host "To start an Android emulator from command line, you can run (example):" -ForegroundColor Gray
    Write-Host "  & 'C:\\Users\\<you>\\AppData\\Local\\Android\\sdk\\emulator\\emulator.exe' -avd <AVD_NAME>" -ForegroundColor Gray
    Write-Host "Or open Android Studio > AVD Manager and start an emulator." -ForegroundColor Gray
    exit 2
}

Write-Host "Connected devices:" -ForegroundColor Green
foreach ($d in $devices) {
    Write-Host " - $($d.name) ($($d.id)) [${($d.platform)}]"
}

# Run integration tests using the integration_test package runner.
# Note: integration tests require a connected Android/iOS device or emulator.
$integrationPath = "integration_test"
if (-not (Test-Path $integrationPath)) {
    Write-Host "No integration_test folder found at $integrationPath. Nothing to run." -ForegroundColor Yellow
    exit 0
}

Write-Host "\nRunning integration tests..." -ForegroundColor Cyan
Write-Host "If the tests fail to run with 'flutter test', consider using the legacy 'flutter drive' command as a fallback (instructions printed below)." -ForegroundColor Gray

# Attempt the modern runner first
$exitCode = 0
try {
    flutter test integration_test 2>&1 | Tee-Object -Variable out
    $exitCode = $LASTEXITCODE
} catch {
    $exitCode = $LASTEXITCODE
}

if ($exitCode -ne 0) {
    Write-Host "\n'flutter test integration_test' returned non-zero exit code ($exitCode)." -ForegroundColor Yellow
    Write-Host "If you see errors related to instrumentation or platform plugins, try the legacy drive approach:" -ForegroundColor Gray
    Write-Host "  flutter drive --driver=integration_test/driver.dart --target=integration_test/favorites_flow_test.dart" -ForegroundColor Gray
    Write-Host "Note: For the drive approach you may need a 'test_driver/driver.dart' or 'integration_test/driver.dart' driver file; see Flutter docs." -ForegroundColor Gray
    exit $exitCode
}

Write-Host "\nIntegration tests completed. Check the output above for failures/passes." -ForegroundColor Green
exit 0
