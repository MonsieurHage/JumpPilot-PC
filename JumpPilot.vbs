' Jump Pilot PC - double-cliquer pour demarrer le serveur en arriere-plan
' puis ouvrir l'interface dans le navigateur par defaut.
Set fso = CreateObject("Scripting.FileSystemObject")
Set sh  = CreateObject("WScript.Shell")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
sh.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & dir & "\demarrer.ps1""", 0, False
