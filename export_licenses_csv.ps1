function parse_license_line {
    param (
        [string]$Line
    )

    if ($Line -match '^\s*License:\s*(.+)$') {
        $licValue = $matches[1].Trim()
        if ($licValue -ne "") {
            return $licValue
        }
    }
    return $null
}

function extract_licenses_from_lines {
    param (
        [string[]]$Lines
    )

    $licenseList = @()
    foreach ($line in $Lines) {
        $licValue = parse_license_line -Line $line
        if ($null -ne $licValue -and $licenseList -notcontains $licValue) {
            $licenseList += $licValue
        }
    }

    if ($licenseList.Count -gt 0) {
        return ($licenseList -join " / ")
    } else {
        return "(No 'License:' field found - Free-form text)"
    }
}

function get_license_from_dir {
    param (
        [string]$PackageDirPath
    )

    $copyrightPath = Join-Path -Path $PackageDirPath -ChildPath "copyright"

    if (Test-Path -Path $copyrightPath) {
        $lines = Get-Content -Path $copyrightPath -Encoding UTF8
        return (extract_licenses_from_lines -Lines $lines)
    } else {
        return "(copyright file not found)"
    }
}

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
        $licenseStr = get_license_from_dir -PackageDirPath $dir.FullName

        $results += [PSCustomObject]@{
            PackageName = $pkgName
            License     = $licenseStr
        }
    }

    $results | Export-Csv -Path $OutputCsv -NoTypeInformation -Encoding UTF8
    Write-Host "Done. Exported $($results.Count) packages to $OutputCsv" -ForegroundColor Cyan
}

# Run only when executed directly (skip when dot-sourced by test scripts)
if ($MyInvocation.InvocationName -ne '.') {
    try {
        export_licenses_csv -TargetDir "OSS_LICENSES\licenses" -OutputCsv "licenses_summary.csv"
    }
    catch {
        Write-Host "[ERROR] $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
}
