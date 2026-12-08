# Jump Pilot PC - mode "partout" : serveur local + tunnel public Cloudflare.
# Aucun droit administrateur, aucune ouverture de port : la connexion sortante
# vers Cloudflare cree une URL HTTPS accessible depuis n'importe quel navigateur.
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

# 1) Serveur local (en memoire, sans fenetre)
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
    Start-Process -FilePath $py -ArgumentList '-B', 'server.py' -WorkingDirectory $root -WindowStyle Hidden
    for ($i = 0; $i -lt 40; $i++) {
        Start-Sleep -Milliseconds 500
        if (Test-JumpPilot) { break }
    }
}

# 2) cloudflared (telecharge une fois dans tools\)
$cf = Join-Path $root 'tools\cloudflared.exe'
if (-not (Test-Path $cf)) {
    New-Item -ItemType Directory -Force -Path (Split-Path $cf) | Out-Null
    try {
        Invoke-WebRequest 'https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-windows-amd64.exe' `
            -OutFile $cf -UseBasicParsing -TimeoutSec 300
    } catch {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show("Impossible de telecharger cloudflared (verifie la connexion Internet).", "Jump Pilot PC") | Out-Null
        exit 1
    }
}

# 3) Un seul tunnel a la fois
Get-Process cloudflared -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -like '*JumpPilot-PC*' } |
    Stop-Process -Force -ErrorAction SilentlyContinue

$outLog = Join-Path $root 'tunnel.log'
$errLog = Join-Path $root 'tunnel.err.log'
Remove-Item $outLog, $errLog -Force -ErrorAction SilentlyContinue

Start-Process -FilePath $cf `
    -ArgumentList 'tunnel', '--url', $base, '--no-autoupdate' `
    -RedirectStandardOutput $outLog -RedirectStandardError $errLog -WindowStyle Hidden

# 4) Attendre l'URL publique
$url = $null
for ($i = 0; $i -lt 80; $i++) {
    Start-Sleep -Milliseconds 500
    if (Test-Path $errLog) {
        $m = Select-String -Path $errLog -Pattern 'https://[a-z0-9-]+\.trycloudflare\.com' -AllMatches -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($m) { $url = $m.Matches[0].Value; break }
    }
}

if ($url) {
    Set-Content -Path (Join-Path $root 'tunnel.txt') -Value $url -Encoding ASCII
    # Copie l'URL publique dans le presse-papiers pour l'envoyer au telephone.
    Set-Clipboard -Value $url -ErrorAction SilentlyContinue
    # On ouvre la page locale (toujours accessible), l'URL publique est affichee
    # dans le panneau et copiee dans le presse-papiers.
    Start-Process $base
} else {
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.MessageBox]::Show("Le tunnel n'a pas demarre. Consulte tunnel.err.log dans le dossier JumpPilot-PC.", "Jump Pilot PC") | Out-Null
}
