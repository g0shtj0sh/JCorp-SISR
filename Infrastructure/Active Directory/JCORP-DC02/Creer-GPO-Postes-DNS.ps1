# Crée la GPO JCORP-Postes-DNS : script de démarrage qui donne aux postes les 2 DNS du domaine.
# À lancer sur JCORP-DC01, en Windows PowerShell 5.1, avec un compte administrateur du domaine.
# Le fichier JCORP-DNS.ps1 doit être dans le même dossier que ce script.
Import-Module GroupPolicy, ActiveDirectory

$nom = 'JCORP-Postes-DNS'
$ou  = 'OU=Postes,DC=ad,DC=jcorp'

# 1. La GPO, liée à l'OU Postes (sans doublon si je relance le script)
$gpo = Get-GPO -Name $nom -ErrorAction SilentlyContinue
if (-not $gpo) {
    $gpo = New-GPO -Name $nom -Comment 'Donne aux postes les 2 DNS du domaine (DC01 puis DC02)'
}
if (-not ((Get-GPInheritance -Target $ou).GpoLinks | Where-Object DisplayName -eq $nom)) {
    New-GPLink -Name $nom -Target $ou | Out-Null
}

# 2. Le script de démarrage dans SYSVOL, et sa déclaration dans scripts.ini (UTF-16)
$base = "\\ad.jcorp\SysVol\ad.jcorp\Policies\{$($gpo.Id)}\Machine\Scripts"
New-Item -ItemType Directory -Force "$base\Startup" | Out-Null
Copy-Item "$PSScriptRoot\JCORP-DNS.ps1" "$base\Startup\JCORP-DNS.ps1" -Force
$ini = "[Startup]`r`n0CmdLine=powershell.exe`r`n0Parameters=-NoProfile -ExecutionPolicy Bypass -File `"$base\Startup\JCORP-DNS.ps1`"`r`n"
Set-Content "$base\scripts.ini" -Value $ini -Encoding Unicode

# 3. Dire aux postes que la GPO contient des scripts (extension « Scripts » côté ordinateur)
$dn = "CN={$($gpo.Id)},CN=Policies,CN=System,DC=ad,DC=jcorp"
Set-ADObject $dn -Replace @{ gPCMachineExtensionNames = '[{42B5FAAE-6536-11D2-AE5A-0000F87571E3}{40B6664F-4972-11D1-A7CA-0000F87571E3}]' }

# 4. Augmenter le numéro de version (partie ordinateur) dans l'annuaire et dans GPT.INI,
#    sinon les postes ne voient pas qu'elle a changé
$v = [int](Get-ADObject $dn -Properties versionNumber).versionNumber + 1
Set-ADObject $dn -Replace @{ versionNumber = $v }
$gpt = "\\ad.jcorp\SysVol\ad.jcorp\Policies\{$($gpo.Id)}\GPT.INI"
Set-Content $gpt -Value "[General]`r`nVersion=$v`r`n" -Encoding ASCII

Get-GPOReport -Name $nom -ReportType Xml | Select-String 'JCORP-DNS.ps1' -Quiet
