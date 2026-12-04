$Repo = "<TON_USER>/<TON_REPO>"
$VersionFile = "$env:LOCALAPPDATA\bruno-updater-version.txt"

# 1. Récupérer la dernière Release sur ton fork
$ApiUrl = "https://api.github.com/repos/$Repo/releases/latest"
try {
    $Release = Invoke-RestMethod -Uri $ApiUrl -Headers @{ "User-Agent" = "Bruno-Updater" }
} catch {
    Write-Error "Impossible de contacter GitHub : $_"
    exit 1
}

$LatestTag = $Release.tag_name
$InstalledTag = if (Test-Path $VersionFile) { Get-Content $VersionFile -Raw } else { "" }

if ($InstalledTag.Trim() -eq $LatestTag) {
    Write-Host "Bruno est déjà à jour ($LatestTag)." -ForegroundColor Green
    exit 0
}

# 2. Trouver l'asset .exe
$Asset = $Release.assets | Where-Object { $_.name -like "*x64.exe" } | Select-Object -First 1
if (-not $Asset) {
    Write-Error "Aucun fichier .exe trouvé dans la release $LatestTag."
    exit 1
}

# 3. Fermer Bruno s'il tourne
$BrunoProcess = Get-Process -Name "Bruno" -ErrorAction SilentlyContinue
if ($BrunoProcess) {
    Write-Host "Fermeture de Bruno en cours..." -ForegroundColor Yellow
    Stop-Process -Name "Bruno" -Force
    Start-Sleep -Seconds 2
}

# 4. Télécharger et installer silencieusement
$InstallerPath = Join-Path $env:TEMP $Asset.name
Write-Host "Téléchargement de Bruno $LatestTag..." -ForegroundColor Cyan
Invoke-WebRequest -Uri $Asset.browser_download_url -OutFile $InstallerPath

Write-Host "Installation silencieuse en cours..." -ForegroundColor Cyan
Start-Process -FilePath $InstallerPath -ArgumentList "/S" -Wait

# 5. Sauvegarder la version et nettoyer
Set-Content -Path $VersionFile -Value $LatestTag -NoNewline
Remove-Item $InstallerPath -Force

Write-Host "Bruno $LatestTag installé avec succès !" -ForegroundColor Green
