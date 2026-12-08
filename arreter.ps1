# Jump Pilot PC - arrete le serveur local et le tunnel public.
$ErrorActionPreference = 'SilentlyContinue'

Get-Process cloudflared -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -like '*JumpPilot-PC*' } |
    Stop-Process -Force -ErrorAction SilentlyContinue

Get-Process pythonw -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -like '*JumpPilot-PC*' } |
    Stop-Process -Force -ErrorAction SilentlyContinue

Add-Type -AssemblyName System.Windows.Forms
[System.Windows.Forms.MessageBox]::Show("Jump Pilot PC est arrete (serveur et tunnel).", "Jump Pilot PC") | Out-Null
