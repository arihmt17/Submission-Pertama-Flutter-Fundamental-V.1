param(
	[switch]$RunIntegration
)

# Pre-submission test/check script for Windows PowerShell
# Run from the project root (where pubspec.yaml is)

Write-Host "Running pre-submission checks..." -ForegroundColor Cyan

# 1) Clean
Write-Host "flutter clean" -ForegroundColor Yellow
flutter clean
if ($LASTEXITCODE -ne 0) { Write-Error "flutter clean failed (exit $LASTEXITCODE)"; exit $LASTEXITCODE }

# 2) Get packages
Write-Host "flutter pub get" -ForegroundColor Yellow
flutter pub get
if ($LASTEXITCODE -ne 0) { Write-Error "flutter pub get failed (exit $LASTEXITCODE)"; exit $LASTEXITCODE }

# 3) Run unit & widget tests
Write-Host "Running unit & widget tests (flutter test)" -ForegroundColor Yellow
flutter test
$unitExit = $LASTEXITCODE
if ($unitExit -ne 0) { Write-Error "Unit/widget tests failed (exit $unitExit)"; exit $unitExit }

# 4) Optionally run integration tests
if ($RunIntegration) {
	Write-Host "Integration tests requested." -ForegroundColor Yellow

	# Check for integration_test folder
	if (-not (Test-Path "integration_test")) {
		Write-Host "No 'integration_test' directory found; skipping integration tests." -ForegroundColor Yellow
	} else {
		# List devices
		Write-Host "Checking connected devices..." -ForegroundColor Gray
		$devicesJson = flutter devices --machine 2>$null
		$hasDevice = $false
		try {
			if ($devicesJson) {
				$devices = $devicesJson | ConvertFrom-Json
				if ($devices.Count -gt 0) { $hasDevice = $true }
			}
		} catch {
			# ignore parsing errors
			$hasDevice = $false
		}

		if ($hasDevice) {
			Write-Host "Device/emulator detected. Running instrumented integration test using 'flutter drive'..." -ForegroundColor Green
			Write-Host "If you have multiple devices, the Flutter tool may prompt you to select one." -ForegroundColor Gray
			# Attempt to run instrumented integration test (recommended)
			flutter drive --driver=integration_test/driver.dart --target=integration_test/favorites_flow_test.dart
			$driveExit = $LASTEXITCODE
			if ($driveExit -ne 0) {
				Write-Error "Instrumented integration tests failed (exit $driveExit). You can try 'flutter test integration_test' as a fallback." ; exit $driveExit
			}
		} else {
			Write-Host "No connected device/emulator detected. Running integration tests as normal tests (flutter test integration_test)." -ForegroundColor Yellow
			flutter test integration_test
			$itExit = $LASTEXITCODE
			if ($itExit -ne 0) { Write-Error "Integration tests (flutter test) failed (exit $itExit)"; exit $itExit }
		}
	}
}

Write-Host "Pre-submission checks completed." -ForegroundColor Green
if (-not $RunIntegration) { Write-Host "Note: Integration tests were not run. To run them, re-run this script with -RunIntegration." -ForegroundColor Cyan }

# End
exit 0
