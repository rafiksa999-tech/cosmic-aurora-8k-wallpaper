# Cosmic Aurora 8K Live Wallpaper — Automatic Windows Installer (Lively Wallpaper)
# Usage: Save this file in the same folder as cosmic_aurora_8k_wallpaper.html (or Downloads),
# then right-click -> "Run with PowerShell" (or run: powershell -ExecutionPolicy Bypass -File .\set_windows_live_wallpaper.ps1)

$ErrorActionPreference = "Stop"

function Find-LivelyExe {
    $candidates = @(
        "$env:LOCALAPPDATA\Programs\Lively Wallpaper\Lively.exe",
        "${env:ProgramFiles(x86)}\Lively Wallpaper\Lively.exe",
        "$env:ProgramFiles\Lively Wallpaper\Lively.exe"
    )
    foreach ($path in $candidates) {
        if ($path -and (Test-Path -LiteralPath $path)) {
            return $path
        }
    }

    # Check PATH / Windows App Execution Alias (e.g., Microsoft Store install)
    foreach ($cmdName in @("Lively.exe", "livelycu.exe")) {
        $cmd = Get-Command $cmdName -ErrorAction SilentlyContinue
        if ($cmd -and $cmd.Source) {
            return $cmd.Source
        }
    }
    return $null
}

Write-Host ""
Write-Host "=== Cosmic Aurora 8K Live Wallpaper Setup (Windows) ===" -ForegroundColor Cyan

# 1. Locate cosmic_aurora_8k_wallpaper.html
$htmlName = "cosmic_aurora_8k_wallpaper.html"
$searchPaths = @(
    (Join-Path $PSScriptRoot $htmlName),
    (Join-Path "$env:USERPROFILE\Downloads" $htmlName),
    (Join-Path "$env:USERPROFILE\Desktop" $htmlName)
)

$sourceHtml = $null
foreach ($p in $searchPaths) {
    if (Test-Path -LiteralPath $p) {
        $sourceHtml = (Resolve-Path -LiteralPath $p).Path
        break
    }
}

if (-not $sourceHtml) {
    Write-Host "[!] Could not find $htmlName." -ForegroundColor Yellow
    Write-Host "    Download it to your Downloads folder (or next to this script) and run again." -ForegroundColor Yellow
    Write-Host "    Checked:"
    $searchPaths | ForEach-Object { Write-Host "      - $_" }
    Read-Host "Press Enter to exit"
    exit 1
}

# 2. Copy to a permanent local folder so deleting Downloads won't break your wallpaper
$destDir = Join-Path $env:LOCALAPPDATA "CosmicAuroraWallpaper"
New-Item -ItemType Directory -Path $destDir -Force | Out-Null
$destHtml = Join-Path $destDir $htmlName
Copy-Item -LiteralPath $sourceHtml -Destination $destHtml -Force
Write-Host "[+] Saved wallpaper to: $destHtml" -ForegroundColor Green

# 3. Install Lively Wallpaper via winget if not already installed
$livelyExe = Find-LivelyExe
if (-not $livelyExe) {
    Write-Host "[*] Lively Wallpaper not found. Installing via winget..." -ForegroundColor Cyan
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Host "[!] winget is not available on this Windows PC." -ForegroundColor Red
        Write-Host "    Install Lively Wallpaper from the Microsoft Store, then drag and drop:" -ForegroundColor Yellow
        Write-Host "      $destHtml" -ForegroundColor White
        Read-Host "Press Enter to exit"
        exit 1
    }

    winget install --id rocksdanister.LivelyWallpaper -e --accept-source-agreements --accept-package-agreements
    Start-Sleep -Seconds 3
    $livelyExe = Find-LivelyExe
}

if (-not $livelyExe) {
    Write-Host "[!] Lively Wallpaper installed, but its executable path wasn't detected yet." -ForegroundColor Yellow
    Write-Host "    Open 'Lively Wallpaper' from the Start Menu and drag-and-drop this file into it:" -ForegroundColor Yellow
    Write-Host "      $destHtml" -ForegroundColor White
    Read-Host "Press Enter to exit"
    exit 1
}

Write-Host "[+] Found Lively Wallpaper: $livelyExe" -ForegroundColor Green

# 4. Ensure Lively is running before sending setwp
$running = Get-Process -Name "Lively", "Lively.UI.WinUI" -ErrorAction SilentlyContinue
if (-not $running) {
    Write-Host "[*] Launching Lively Wallpaper..." -ForegroundColor Cyan
    Start-Process -FilePath $livelyExe
    Start-Sleep -Seconds 6
}

# 5. Apply Cosmic Aurora as the active live wallpaper on primary display
Write-Host "[*] Applying Cosmic Aurora live wallpaper..." -ForegroundColor Cyan
try {
    & $livelyExe setwp --file "$destHtml"
    Write-Host ""
    Write-Host "[OK] Done! Cosmic Aurora should now be live on your desktop." -ForegroundColor Green
    Write-Host "     - Controls auto-hide when your cursor is idle."
    Write-Host "     - If Lively opens an import prompt, click OK to finish adding it to your library."
    Write-Host "     - Tip: Open the HTML in Chrome/Edge anytime to switch palettes or click 'Save 8K PNG'."
} catch {
    Write-Host "[!] Could not invoke setwp automatically: $($_.Exception.Message)" -ForegroundColor Yellow
    Write-Host "    In Lively Wallpaper, click '+' (Add Wallpaper) and select:" -ForegroundColor Yellow
    Write-Host "      $destHtml" -ForegroundColor White
}

Write-Host ""
Read-Host "Press Enter to close"
