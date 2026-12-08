' Jump Pilot PC - mode "partout" : demarre le serveur local + un tunnel public
' Cloudflare, puis ouvre l'URL HTTPS dans le navigateur par defaut.
Set fso = CreateObject("Scripting.FileSystemObject")
Set sh  = CreateObject("WScript.Shell")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
sh.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & dir & "\demarrer-partout.ps1""", 0, False
