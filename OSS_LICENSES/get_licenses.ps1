# 1. Settings
$packages = @("bash", "curl", "openssl")
$baseDir = "licenses"

# Construct metadata server URL safely
$metaHost = "metadata.ftp-master." + "debian.org"
$metaBaseUrl = "https://" + $metaHost + "/changelogs/main"

# Create base directory if it doesn't exist
if (-not (Test-Path -Path $baseDir)) {
    New-Item -ItemType Directory -Path $baseDir | Out-Null
}

foreach ($pkg in $packages) {
    Write-Host "Fetching: $pkg ..." -NoNewline

    # Determine directory prefix (libX for lib* packages, otherwise first letter)
    if ($pkg -match "^lib.") {
        $prefix = $pkg.Substring(0, 4)
    } else {
        $prefix = $pkg.Substring(0, 1)
    }

    $dirUrl = "$metaBaseUrl/$prefix/$pkg/"

    try {
        # Fetch directory index HTML
        $dirResponse = Invoke-WebRequest -Uri $dirUrl -UseBasicParsing -ErrorAction Stop

        # Find all *_copyright links in the directory listing
        $matchesList = [regex]::Matches($dirResponse.Content, 'href="([^"]+_copyright)"')

        if ($matchesList.Count -gt 0) {
            # Pick the last (typically latest) copyright file listed
            $latestFile = $matchesList[$matchesList.Count - 1].Groups[1].Value
            $copyrightUrl = "$dirUrl$latestFile"

            # Download copyright text
            $copyrightText = (Invoke-WebRequest -Uri $copyrightUrl -UseBasicParsing -ErrorAction Stop).Content

            # Create package directory and save copyright file
            $pkgDir = Join-Path -Path $baseDir -ChildPath $pkg
            if (-not (Test-Path -Path $pkgDir)) {
                New-Item -ItemType Directory -Path $pkgDir | Out-Null
            }

            $outFilePath = Join-Path -Path $pkgDir -ChildPath "copyright"
            $copyrightText | Out-File -FilePath $outFilePath -Encoding utf8

            Write-Host " [OK -> $outFilePath]" -ForegroundColor Green
        } else {
            Write-Host " [SKIP: No copyright file in directory]" -ForegroundColor Yellow
        }
    }
    catch {
        Write-Host " [ERROR: $($_.Exception.Message)]" -ForegroundColor Red
    }

    Start-Sleep -Milliseconds 300
}

Write-Host "`nDone. All files saved under '$baseDir' directory." -ForegroundColor Cyan
