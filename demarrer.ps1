# Jump Pilot PC - demarrage en arriere-plan (sans fenetre) + ouverture de l'interface.
# Le serveur tourne uniquement en memoire (aucune installation, aucun service).
$ErrorActionPreference = 'SilentlyContinue'

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root
$port = 8000
$base = "http://127.0.0.1:$port"

function Test-JumpPilot {
    try {
        $r = Invoke-WebRequest "$base/api/status" -UseBasicParsing -TimeoutSec 1
        return ($r.StatusCode -eq 200)
    } catch { return $false }
}

if (-not (Test-JumpPilot)) {
    $py = Join-Path $root '.venv\Scripts\pythonw.exe'
    if (-not (Test-Path $py)) {
        $cmd = Get-Command pythonw.exe -ErrorAction SilentlyContinue
        if ($cmd) { $py = $cmd.Source }
    }
    if (-not $py -or -not (Test-Path $py)) {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show("Python est introuvable. Installe Python ou recree le dossier .venv.", "Jump Pilot PC") | Out-Null
        exit 1
    }
    # -B : pas de fichiers .pyc, tout reste en memoire. Fenetre masquee.
    Start-Process -FilePath $py -ArgumentList '-B', 'server.py' -WorkingDirectory $root -WindowStyle Hidden
    for ($i = 0; $i -lt 40; $i++) {
        Start-Sleep -Milliseconds 500
        if (Test-JumpPilot) { break }
    }
}

Start-Process $base
