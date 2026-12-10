# 1. Settings
$targetScript = Join-Path -Path $PSScriptRoot -ChildPath "export_licenses_csv.ps1"
$testRoot = Join-Path -Path $PSScriptRoot -ChildPath "TestWorkspace_$(Get-Random)"

if (-not (Test-Path -Path $targetScript)) {
    Write-Host "[ERROR] Target script not found: $targetScript" -ForegroundColor Red
    exit 1
}

Write-Host "Starting function execution test..." -ForegroundColor Cyan

try {
    # 2. Load function via dot-sourcing
    . $targetScript

    # Verify that the function is defined in the current session
    $cmd = Get-Command -Name "export_licenses_csv" -CommandType Function -ErrorAction SilentlyContinue
    if ($null -eq $cmd) {
        throw "Function 'export_licenses_csv' was not found after loading $targetScript"
    }
    Write-Host "[OK] Function 'export_licenses_csv' is loaded." -ForegroundColor Green

    # 3. Setup: Create isolated temporary workspace
    $mockLicensesDir = Join-Path -Path $testRoot -ChildPath "OSS_LICENSES\licenses"
    $expectedDirs = @("pkg-one", "pkg-two")

    foreach ($dirName in $expectedDirs) {
        $pkgPath = Join-Path -Path $mockLicensesDir -ChildPath $dirName
        New-Item -ItemType Directory -Path $pkgPath -Force | Out-Null
        "License: MIT" | Out-File -FilePath (Join-Path -Path $pkgPath -ChildPath "copyright") -Encoding UTF8
    }

    # 4. Execute: Call the function inside the temporary workspace
    Push-Location -Path $testRoot
    export_licenses_csv
    Pop-Location

    # 5. Assert: Verify CSV creation and content
    $generatedCsv = Join-Path -Path $testRoot -ChildPath "licenses_summary.csv"
    if (-not (Test-Path -Path $generatedCsv)) {
        throw "Function ran, but CSV file was not created."
    }

    $csvData = Import-Csv -Path $generatedCsv -Encoding UTF8
    $actualDirs = @($csvData | ForEach-Object { $_.PackageName })
    $diff = Compare-Object -ReferenceObject $expectedDirs -DifferenceObject $actualDirs

    if ($null -eq $diff) {
        Write-Host "[PASS] 'export_licenses_csv' executed successfully and output matched!" -ForegroundColor Green
    } else {
        Write-Host "[FAIL] Output directory names did not match." -ForegroundColor Red
    }
}
catch {
    if ((Get-Location).Path -eq $testRoot) { Pop-Location }
    Write-Host "[FAIL] Test failed: $($_.Exception.Message)" -ForegroundColor Red
}
finally {
    # 6. Teardown: Remove temporary workspace
    if (Test-Path -Path $testRoot) {
        Remove-Item -Path $testRoot -Recurse -Force
    }
}
