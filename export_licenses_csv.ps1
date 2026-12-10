function export_licenses_csv {
    param (
        [string]$TargetDir = "OSS_LICENSES\licenses",
        [string]$OutputCsv = "licenses_summary.csv"
    )

    if (-not (Test-Path -Path $TargetDir)) {
        throw "Directory not found: $TargetDir"
    }

    $results = @()
    $subDirs = Get-ChildItem -Path $TargetDir -Directory

    foreach ($dir in $subDirs) {
        $pkgName = $dir.Name
        $copyrightPath = Join-Path -Path $dir.FullName -ChildPath "copyright"

        if (Test-Path -Path $copyrightPath) {
            $lines = Get-Content -Path $copyrightPath -Encoding UTF8
            $licenseList = @()
            foreach ($line in $lines) {
                if ($line -match '^\s*License:\s*(.+)$') {
                    $licValue = $matches[1].Trim()
                    if ($licValue -ne "" -and $licenseList -notcontains $licValue) {
                        $licenseList += $licValue
                    }
                }
            }
            $licenseStr = if ($licenseList.Count -gt 0) { $licenseList -join " / " } else { "(No 'License:' field found - Free-form text)" }
        } else {
            $licenseStr = "(copyright file not found)"
        }

        $results += [PSCustomObject]@{
            PackageName = $pkgName
            License     = $licenseStr
        }
    }

    $results | Export-Csv -Path $OutputCsv -NoTypeInformation -Encoding UTF8
}

# 1. Settings
$targetDir = "OSS_LICENSES\licenses"
$outputCsv = "licenses_summary.csv"

# Check if target directory exists
if (-not (Test-Path -Path $targetDir)) {
    Write-Host "[ERROR] Directory not found: $targetDir" -ForegroundColor Red
    exit
}

$results = @()

# Get all subdirectories under OSS_LICENSES\licenses
$subDirs = Get-ChildItem -Path $targetDir -Directory

foreach ($dir in $subDirs) {
    $pkgName = $dir.Name
    $copyrightPath = Join-Path -Path $dir.FullName -ChildPath "copyright"

    if (Test-Path -Path $copyrightPath) {
        # Read file content line by line
        $lines = Get-Content -Path $copyrightPath -Encoding UTF8

        # Extract strings after "License:"
        $licenseList = @()
        foreach ($line in $lines) {
            if ($line -match '^\s*License:\s*(.+)$') {
                $licValue = $matches[1].Trim()
                if ($licValue -ne "" -and $licenseList -notcontains $licValue) {
                    $licenseList += $licValue
                }
            }
        }

        # Join multiple licenses with " / " if found
        if ($licenseList.Count -gt 0) {
            $licenseStr = $licenseList -join " / "
        } else {
            $licenseStr = "(No 'License:' field found - Free-form text)"
        }
    } else {
        $licenseStr = "(copyright file not found)"
    }

    # Add to result array
    $results += [PSCustomObject]@{
        PackageName = $pkgName
        License     = $licenseStr
    }
}

# Export to CSV (UTF-8 with BOM so Excel opens it without garbled text)
$results | Export-Csv -Path $outputCsv -NoTypeInformation -Encoding UTF8

Write-Host "Done. Exported $($results.Count) packages to $outputCsv" -ForegroundColor Cyan
