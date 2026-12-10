# 1. Settings
$packages = @("bash", "curl", "openssl")
$outputFile = "OSS_LICENSES.txt"

# Construct metadata server URL safely
$metaHost = "metadata.ftp-master." + "debian.org"
$metaBaseUrl = "https://" + $metaHost + "/changelogs/main"

# Initialize output file
"================================================================================" | Out-File -FilePath $outputFile -Encoding utf8
"THIRD-PARTY SOFTWARE NOTICES AND INFORMATION" | Out-File -FilePath $outputFile -Append -Encoding utf8
"================================================================================" | Out-File -FilePath $outputFile -Append -Encoding utf8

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

            # Append to output file
            "" | Out-File -FilePath $outputFile -Append -Encoding utf8
            "--------------------------------------------------------------------------------" | Out-File -FilePath $outputFile -Append -Encoding utf8
            "Package: $pkg ($latestFile)" | Out-File -FilePath $outputFile -Append -Encoding utf8
            "Source URL: $copyrightUrl" | Out-File -FilePath $outputFile -Append -Encoding utf8
            "--------------------------------------------------------------------------------" | Out-File -FilePath $outputFile -Append -Encoding utf8
            $copyrightText | Out-File -FilePath $outputFile -Append -Encoding utf8

            Write-Host " [OK: $latestFile]" -ForegroundColor Green
        } else {
            Write-Host " [SKIP: No copyright file in directory]" -ForegroundColor Yellow
        }
    }
    catch {
        Write-Host " [ERROR: $($_.Exception.Message)]" -ForegroundColor Red
    }

    Start-Sleep -Milliseconds 300
}

Write-Host "`nDone. Saved to $outputFile" -ForegroundColor Cyan
