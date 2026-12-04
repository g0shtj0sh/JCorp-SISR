# Prolonger-Licence.ps1 - JCorp : prolonge l'évaluation Windows Server avant son expiration.
# Lancé chaque dimanche à 03:00 par la tâche planifiée « JCorp - Prolonger licence ».
param([int]$Seuil = 30, [switch]$Simulation)
$dossier = 'C:\JCorp'; $journal = "$dossier\licence.log"
New-Item -ItemType Directory -Force $dossier | Out-Null
# Licence de Windows (ID d'application Windows = 55c92734-...)
$lic = Get-CimInstance SoftwareLicensingProduct -Filter "ApplicationID='55c92734-d682-4d71-983e-d6ec3f16059f' AND PartialProductKey IS NOT NULL"
$jours = [math]::Floor($lic.GracePeriodRemaining / 1440)          # minutes -> jours
$reste = (Get-CimInstance SoftwareLicensingService).RemainingWindowsReArmCount
$ligne = "$(Get-Date -Format 'yyyy-MM-dd HH:mm') : $jours jours restants, $reste prolongations disponibles"
if ($jours -ge $Seuil) { Add-Content $journal "$ligne -> rien à faire"; return }
if ($reste -lt 1)      { Add-Content $journal "$ligne -> ALERTE : plus aucune prolongation"; return }
if ($Simulation)       { Add-Content $journal "$ligne -> (simulation) prolongation + redémarrage"; return }
Add-Content $journal "$ligne -> prolongation (slmgr /rearm) puis redémarrage"
cscript //nologo C:\Windows\System32\slmgr.vbs /rearm | Out-Null
Restart-Computer -Force
