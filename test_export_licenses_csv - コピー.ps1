# 1. Test Settings
$targetScript = Join-Path -Path $PSScriptRoot -ChildPath "export_licenses_csv.ps1"
$testRoot = Join-Path -Path $PSScriptRoot -ChildPath "TestWorkspace_$(Get-Random)"

if (-not (Test-Path -Path $targetScript)) {
    Write-Host "[ERROR] Target script not found: $targetScript" -ForegroundColor Red
    exit 1
}

Write-Host "Starting unit test for export_licenses_csv.ps1..." -ForegroundColor Cyan

try {
    # 2. Setup: Create isolated temporary workspace and mock directories
    $mockLicensesDir = Join-Path -Path $testRoot -ChildPath "OSS_LICENSES\licenses"
    $expectedDirs = @("test-pkg-alpha", "test-pkg-beta", "test-pkg-gamma")

    foreach ($dirName in $expectedDirs) {
        $pkgPath = Join-Path -Path $mockLicensesDir -ChildPath $dirName
        New-Item -ItemType Directory -Path $pkgPath -Force | Out-Null

        # Create dummy copyright file
        $dummyContent = "Format: https://debian.org`nLicense: MIT"
        $dummyContent | Out-File -FilePath (Join-Path -Path $pkgPath -ChildPath "copyright") -Encoding UTF8
    }

    # 3. Execute: Run target script inside the temporary workspace
    Push-Location -Path $testRoot
    & $targetScript
    Pop-Location

    # 4. Assert: Verify CSV creation and directory names
    $generatedCsv = Join-Path -Path $testRoot -ChildPath "licenses_summary.csv"

    if (-not (Test-Path -Path $generatedCsv)) {
        throw "CSV file was not created at $generatedCsv"
    }

    $csvData = Import-Csv -Path $generatedCsv -Encoding UTF8
    $actualDirs = @($csvData | ForEach-Object { $_.PackageName })

    # Compare expected vs actual directory names
    $diff = Compare-Object -ReferenceObject $expectedDirs -DifferenceObject $actualDirs

    if ($null -eq $diff) {
        Write-Host "[PASS] All directory names matched expected output!" -ForegroundColor Green
        Write-Host "  Expected: $($expectedDirs -join ', ')"
        Write-Host "  Actual:   $($actualDirs -join ', ')"
    } else {
        Write-Host "[FAIL] Directory names did not match." -ForegroundColor Red
        $diff | ForEach-Object { Write-Host "  Diff: $($_.InputObject) ($($_.SideIndicator))" -ForegroundColor Yellow }
    }
}
catch {
    # Ensure location is restored on error
    if ((Get-Location).Path -eq $testRoot) { Pop-Location }
    Write-Host "[FAIL] Exception occurred: $($_.Exception.Message)" -ForegroundColor Red
}
finally {
    # 5. Teardown: Clean up temporary workspace
    if (Test-Path -Path $testRoot) {
        Remove-Item -Path $testRoot -Recurse -Force
    }
}
