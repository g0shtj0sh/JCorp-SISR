# Crée la GPO JCORP-Postes-AgentGLPI (script de démarrage) et la lie à OU=Postes. À lancer sur JCORP-DC01 en administrateur du domaine,
# avec le contenu de JCORP-AgentGLPI.ps1 dans $env:SCRIPT_GLPI (exemple : $env:SCRIPT_GLPI = Get-Content .\JCORP-AgentGLPI.ps1 -Raw).
$nom = 'JCORP-Postes-AgentGLPI'
$dossier = 'C:\Windows\SYSVOL\sysvol\ad.jcorp\scripts\GLPI'
New-Item -ItemType Directory -Force $dossier | Out-Null
Copy-Item "\\JCORP-DC02\C$\JCorp\GLPI-Agent-1.21-x64.msi" "$dossier\" -ErrorAction SilentlyContinue
if (-not (Test-Path "$dossier\GLPI-Agent-1.21-x64.msi")) { Invoke-WebRequest -UseBasicParsing https://github.com/glpi-project/glpi-agent/releases/download/1.21/GLPI-Agent-1.21-x64.msi -OutFile "$dossier\GLPI-Agent-1.21-x64.msi" }
"MSI : " + (Get-FileHash "$dossier\GLPI-Agent-1.21-x64.msi").Hash.ToLower()
$gpo = Get-GPO -Name $nom -ErrorAction SilentlyContinue
if (-not $gpo) { $gpo = New-GPO -Name $nom -Comment 'Installe GLPI Agent 1.21 sur les postes (inventaire GLPI)' }
$base = "\\ad.jcorp\SysVol\ad.jcorp\Policies\{$($gpo.Id)}\Machine\Scripts"
New-Item -ItemType Directory -Force "$base\Startup" | Out-Null
Set-Content "$base\Startup\JCORP-AgentGLPI.ps1" -Value $env:SCRIPT_GLPI -Encoding UTF8
$ini = "[Startup]`r`n0CmdLine=powershell.exe`r`n0Parameters=-NoProfile -ExecutionPolicy Bypass -File `"$base\Startup\JCORP-AgentGLPI.ps1`"`r`n"
Set-Content "$base\scripts.ini" -Value $ini -Encoding Unicode
(Get-Item "$base\scripts.ini").Attributes = 'Hidden'
$dn = "CN={$($gpo.Id)},CN=Policies,CN=System,DC=ad,DC=jcorp"
Set-ADObject $dn -Replace @{gPCMachineExtensionNames='[{42B5FAAE-6536-11D2-AE5A-0000F87571E3}{40B6664F-4972-11D1-A7CA-0000F87571E3}]'; versionNumber=1}
Set-Content "\\ad.jcorp\SysVol\ad.jcorp\Policies\{$($gpo.Id)}\GPT.INI" -Value "[General]`r`nVersion=1`r`n" -Encoding ASCII
if (-not ((Get-GPInheritance 'OU=Postes,DC=ad,DC=jcorp').GpoLinks | ? DisplayName -eq $nom)) { New-GPLink -Name $nom -Target 'OU=Postes,DC=ad,DC=jcorp' | Out-Null }
(Get-GPInheritance 'OU=Postes,DC=ad,DC=jcorp').GpoLinks | % DisplayName
