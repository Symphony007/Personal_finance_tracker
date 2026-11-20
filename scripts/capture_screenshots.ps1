$chrome = "C:\Program Files\Google\Chrome\Application\chrome.exe"
$destDir = "D:\Side project\Dev folders\Personal_finance\fintrack\screenshots"
if (!(Test-Path $destDir)) { New-Item -ItemType Directory -Force -Path $destDir }

$targets = @(
    @{ name = "desktop_overview_light.png"; url = "http://127.0.0.1:5173/"; width = 1280; height = 900; dark = $false },
    @{ name = "desktop_overview_dark.png"; url = "http://127.0.0.1:5173/"; width = 1280; height = 900; dark = $true },
    @{ name = "desktop_transactions_light.png"; url = "http://127.0.0.1:5173/transactions"; width = 1280; height = 900; dark = $false },
    @{ name = "desktop_transactions_dark.png"; url = "http://127.0.0.1:5173/transactions"; width = 1280; height = 900; dark = $true },
    @{ name = "desktop_import_light.png"; url = "http://127.0.0.1:5173/import"; width = 1280; height = 900; dark = $false },
    @{ name = "desktop_import_dark.png"; url = "http://127.0.0.1:5173/import"; width = 1280; height = 900; dark = $true },
    @{ name = "desktop_quick_add_light.png"; url = "http://127.0.0.1:5173/?quickadd=true"; width = 1280; height = 900; dark = $false },
    @{ name = "desktop_quick_add_dark.png"; url = "http://127.0.0.1:5173/?quickadd=true"; width = 1280; height = 900; dark = $true },
    @{ name = "mobile_overview_light.png"; url = "http://127.0.0.1:5173/"; width = 375; height = 812; dark = $false },
    @{ name = "mobile_overview_dark.png"; url = "http://127.0.0.1:5173/"; width = 375; height = 812; dark = $true },
    @{ name = "mobile_transactions_light.png"; url = "http://127.0.0.1:5173/transactions"; width = 375; height = 812; dark = $false },
    @{ name = "mobile_transactions_dark.png"; url = "http://127.0.0.1:5173/transactions"; width = 375; height = 812; dark = $true },
    @{ name = "mobile_import_light.png"; url = "http://127.0.0.1:5173/import"; width = 375; height = 812; dark = $false }
)

foreach ($t in $targets) {
    $tempOut = "$env:TEMP\$($t.name)"
    if (Test-Path $tempOut) { Remove-Item $tempOut }
    $profile = "$env:TEMP\chrome_shot_profile_$($t.width)_$($t.dark)"
    
    $argsList = @(
        '--headless=new',
        "--user-data-dir=$profile",
        '--no-sandbox',
        "--screenshot=$tempOut",
        "--window-size=$($t.width),$($t.height)",
        '--virtual-time-budget=2000'
    )
    $targetUrl = $t.url
    if ($t.dark) {
        if ($targetUrl.Contains("?")) { $targetUrl += "&theme=dark" } else { $targetUrl += "?theme=dark" }
        $argsList += '--force-dark-mode'
    }
    $argsList += $targetUrl

    Start-Process -FilePath $chrome -ArgumentList $argsList -Wait
    if (Test-Path $tempOut) {
        Copy-Item -Path $tempOut -Destination "$destDir\$($t.name)" -Force
        Write-Host "Captured: $($t.name)"
    } else {
        Write-Host "Failed to capture: $($t.name)"
    }
}
