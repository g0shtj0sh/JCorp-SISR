# WSUS : mises à jour Windows centralisées sur JCORP-DC01

**AP 1 — installé le 11 décembre 2026.** WSUS complète la partie « gestion du parc » de l'AP 1, à côté de GLPI (inventaire) et de Grafana/Prometheus (supervision). WSUS (*Windows Server Update Services*) est le rôle de Windows Server qui sert de point unique pour les mises à jour Windows : les machines du domaine lui demandent ce qu'elles doivent installer, et c'est moi qui choisis, depuis la console WSUS, quelles mises à jour sont autorisées.

> **Ajouté après le dépôt de mes fiches E6.** WSUS et la mise à jour du parc datent du 11 décembre 2026, après l'envoi des fiches de l'épreuve E6. Ils ne font donc **pas partie de la réalisation présentée au jury** et ne sont pas à prendre en compte pour l'évaluation : c'est un prolongement de l'AP 1, fait pour continuer à faire vivre l'infrastructure.

| Élément | Valeur |
| --- | --- |
| Serveur | `JCORP-DC01` (VM 700, `10.2.101.10`) |
| Adresse donnée aux clients | `http://jcorp-dc01.ad.jcorp:8530` |
| Base de données | WID (*Windows Internal Database*, fournie avec Windows Server) |
| Dossier WSUS | `C:\WSUS` |
| Source | Microsoft Update |
| Langue des mises à jour | français uniquement |
| Groupes d'ordinateurs | `Postes` et `Serveurs`, remplis par GPO |

```mermaid
flowchart LR
  MS["Microsoft Update<br/>(Internet)"] -- "catalogue<br/>synchronisé" --> W["WSUS sur JCORP-DC01<br/>:8530"]
  W -- "liste des mises à jour<br/>approuvées" --> P["Postes<br/>(GPO JCORP-Postes-WSUS)"]
  W -- "liste des mises à jour<br/>approuvées" --> S["Contrôleurs de domaine<br/>(GPO JCORP-Serveurs-WSUS)"]
  P -. "téléchargent les fichiers" .-> MS
  S -. "téléchargent les fichiers" .-> MS
```

## Choix

- **Sur le contrôleur de domaine, sans VM dédiée.** Microsoft conseille plutôt un serveur à part. J'ai choisi de l'installer sur `JCORP-DC01`, comme dans les autres infrastructures de ma classe, pour ne pas prendre une VM de plus (mémoire et disque) sur le Proxmox partagé. Une VM 707 `JCORP-WSUS01` avait été préparée pour WSUS : je l'ai supprimée le 11 décembre 2026, avec ses disques, avant qu'elle ne soit installée.
- **Les fichiers des mises à jour ne sont pas stockés sur DC01.** WSUS garde le catalogue et mes approbations ; chaque machine télécharge ensuite les fichiers approuvés directement chez Microsoft (option « Ne pas stocker les fichiers de mise à jour localement »). Le disque du contrôleur de domaine (60 Go, 46 Go libres) ne se remplit donc pas.
- **Ciblage par GPO** (*client-side targeting*) : c'est la GPO qui place chaque machine dans le groupe `Postes` ou `Serveurs`. Je n'ai rien à déplacer à la main dans la console.

## Étape 1 — Installer le rôle (prévu, réalisé, vérifié)

En PowerShell administrateur sur `JCORP-DC01` :

```powershell
# Rôle WSUS + base WID + console d'administration
Install-WindowsFeature UpdateServices -IncludeManagementTools

# Dossier de WSUS, puis configuration initiale (crée la base SUSDB)
New-Item C:\WSUS -ItemType Directory -Force
& "C:\Program Files\Update Services\Tools\wsusutil.exe" postinstall CONTENT_DIR=C:\WSUS
```

`Install-WindowsFeature` ajoute le rôle et IIS (le serveur web qui répond sur le port 8530). `wsusutil postinstall` crée la base `SUSDB` dans la WID et branche WSUS sur `C:\WSUS`.

**Incident et correction.** Ma première installation a été interrompue pendant `postinstall`. Les essais suivants échouaient avec « La version du schéma de la base de données provient d'une version de WSUS plus récente » : la base `SUSDB` était restée à moitié créée. Comme elle était neuve et vide, je l'ai supprimée puis j'ai relancé `postinstall`, qui s'est terminé correctement :

```powershell
Stop-Service WsusService
$cn = New-Object System.Data.SqlClient.SqlConnection "Server=\\.\pipe\MICROSOFT##WID\tsql\query;Database=master;Integrated Security=True"
$cn.Open(); $cm = $cn.CreateCommand()
$cm.CommandText = "ALTER DATABASE SUSDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE SUSDB"
$cm.ExecuteNonQuery(); $cn.Close()
& "C:\Program Files\Update Services\Tools\wsusutil.exe" postinstall CONTENT_DIR=C:\WSUS
```

**Vérifié :** « La post-installation s'est correctement terminée », service `WsusService` démarré, port 8530 joignable depuis le réseau du labo.

## Étape 2 — Configurer WSUS (réalisé)

```powershell
$w = Get-WsusServer
$c = $w.GetConfiguration()
$c.SyncFromMicrosoftUpdate = $true          # source : Microsoft Update
$c.AllUpdateLanguagesEnabled = $false
$c.SetEnabledUpdateLanguages([string[]]@("fr"))   # français seulement
$c.TargetingMode = "Client"                 # groupes choisis par GPO
$c.HostBinariesOnMicrosoftUpdate = $true    # fichiers téléchargés chez Microsoft
$c.OobeInitialized = $true                  # assistant de 1re configuration marqué comme fait
$c.Save()

$w.CreateComputerTargetGroup("Postes")
$w.CreateComputerTargetGroup("Serveurs")

# 1re synchronisation : seulement la liste des produits et des catégories
$w.GetSubscription().StartSynchronizationForCategoryOnly()
```

**Vérifié :** les groupes `Postes` et `Serveurs` existent à côté de « Tous les ordinateurs » et « Ordinateurs non attribués ». La première synchronisation (catalogue des produits, environ 40 minutes) s'est terminée le 11 décembre 2026 à 11 h 02. Pendant cette phase, la console affiche 0 % : c'est normal, le compteur ne bouge qu'à la phase suivante.

Ensuite, dans le catalogue reçu, je coche seulement ce qui existe dans mon parc, et j'active l'approbation automatique pour les postes :

```powershell
$p  = $w.GetUpdateCategories() | ? { $_.Title -in "Windows 11","Microsoft Server operating system-21H2" }   # 21H2 = Server 2022
$cl = $w.GetUpdateClassifications() | ? { $_.Id -in "e6cf1350-c01b-414d-a61f-263d14d133b4","0fa1201d-4330-4fa8-8ae9-b877473b6441" }  # critiques, sécurité
$s  = $w.GetSubscription()
$s.SetUpdateCategories($p); $s.SetUpdateClassifications($cl)
$s.SynchronizeAutomatically = $true; $s.SynchronizeAutomaticallyTimeOfDay = (New-TimeSpan -Hours 1); $s.Save()   # chaque nuit à 1 h
# Règle d'approbation automatique par défaut : critiques + sécurité -> groupe Postes
$s.StartSynchronization()
```

Dans la console, c'est la même chose avec *Options > Produits et classifications*, *Planification de la synchronisation* et *Approbations automatiques*.

**Vérifié :** la deuxième synchronisation s'est terminée avec succès à 12 h 22 : **560 mises à jour** (Windows 11 et Server 2022, critiques et sécurité), dont **555 approuvées automatiquement** pour le groupe `Postes`. Les serveurs restent en approbation manuelle.

## Étape 3 — GPO des clients (réalisé)

J'ai créé deux GPO avec `Set-GPRegistryValue` (clé `HKLM\Software\Policies\Microsoft\Windows\WindowsUpdate`) :

| GPO | Liée à | Groupe WSUS | Réglages |
| --- | --- | --- | --- |
| `JCORP-Postes-WSUS` | OU `Postes` | `Postes` | `WUServer` et `WUStatusServer` = `http://jcorp-dc01.ad.jcorp:8530`, `UseWUServer` = 1, `TargetGroup` = `Postes`, recherche toutes les 4 h |
| `JCORP-Serveurs-WSUS` | OU `Domain Controllers` | `Serveurs` | mêmes adresses, `TargetGroup` = `Serveurs`, `AUOptions` = 3 : téléchargement automatique, **installation lancée par moi** (pas de redémarrage surprise d'un contrôleur de domaine) |

**Conflit évité :** l'OU `Postes` avait déjà la GPO `JCORP-Postes-MisesAJour` (installation automatique tous les jours à 3 h, sans redémarrage si un utilisateur est connecté). J'ai retiré l'horaire de `JCORP-Postes-WSUS` : elle dit seulement *où* chercher les mises à jour, `JCORP-Postes-MisesAJour` garde *quand* les installer.

**Vérifié :** sur `JCORP-DC02`, après `gpupdate /force`, `WUServer` vaut bien `http://jcorp-dc01.ad.jcorp:8530` et le service Windows Update par défaut est « Windows Server Update Service ». **`JCORP-DC01` et `JCORP-DC02` sont inscrits dans la console WSUS, dans le groupe `Serveurs`**, rangés automatiquement par la GPO. Une recherche sur DC02 renvoie 0 mise à jour proposée : normal, rien n'est encore approuvé pour les serveurs.

**Vérifié ensuite :** le poste Windows 11 `user1.ad.jcorp` s'est inscrit seul, à sa recherche suivante, dans le groupe **`Postes`** (premier rapport le 11 décembre 2026 à 11 h 31). Je n'ai rien eu à faire sur le poste : c'est la GPO qui l'a envoyé vers WSUS et rangé dans le bon groupe.

## Étape 4 — Mise à jour de tout le parc le 11 décembre 2026 (réalisé, vérifié)

Une fois WSUS en place, j'ai vérifié machine par machine si tout était à jour. Constat : **les deux contrôleurs de domaine étaient encore sur l'image d'installation de 2022** (Windows Server 2022, build `20348.587`, dernière mise à jour `KB5010523` du 3 mars 2022). Les autres machines avaient aussi des mises à jour en attente.

**Précaution :** avant de toucher à quoi que ce soit, j'ai pris un instantané Proxmox (*snapshot*) de chaque VM 700 à 706, pour pouvoir revenir en arrière en cas de problème. Je les ai supprimés le soir même, une fois tout vérifié, pour libérer la place sur le Proxmox de la classe.

### Contrôleurs de domaine

Une installation de mises à jour lancée à distance par WinRM est refusée par Windows. J'ai donc déposé le script [`MAJ-Windows.ps1`](scripts/MAJ-Windows.ps1) dans `C:\JCorp` et je l'ai fait exécuter par une tâche planifiée `JCorp - MAJ Windows` sous le compte `SYSTEM`. Il cherche, télécharge et installe les mises à jour, **sans redémarrer**, et écrit tout dans `C:\JCorp\maj.log` :

```powershell
$a = New-ScheduledTaskAction -Execute powershell.exe -Argument "-NoProfile -ExecutionPolicy Bypass -File C:\JCorp\MAJ-Windows.ps1"
Register-ScheduledTask -TaskName "JCorp - MAJ Windows" -Action $a -User SYSTEM -RunLevel Highest -Force
Start-ScheduledTask -TaskName "JCorp - MAJ Windows"
Get-Content C:\JCorp\maj.log -Tail 5      # suivre l'avancement
```

Le script interroge directement Microsoft Update (`ServerSelection = 2`), car rien n'était encore approuvé pour le groupe `Serveurs` dans WSUS.

**Les redémarrages, je les ai faits à la main, un contrôleur après l'autre :** d'abord `JCORP-DC02`, puis `JCORP-DC01` seulement quand DC02 avait de nouveau ses services AD, DNS et Netlogon démarrés. Le domaine n'a donc jamais été sans contrôleur.

Il a fallu **deux passes** : la mise à jour cumulative de décembre 2026 n'est proposée qu'une fois celle de septembre installée et la machine redémarrée.

| Passe | Installé (résultat « réussi » sur DC01 et DC02) |
| --- | --- |
| 1 | Mise à jour cumulative 2026-09 (`KB5122882`), .NET Framework 2026-12 (`KB5139776`), outil de suppression de logiciels malveillants (`KB890830`), Defender |
| 2 | Mise à jour cumulative 2026-12 (`KB5143584`) |

**Vérifié :** DC01 et DC02 en build **`20348.6019`** ; une nouvelle recherche ne propose plus rien (à part un ancien paquet Defender, déjà dépassé par les signatures `1.465.48` installées par `Update-MpSignature`) ; `repadmin /replsummary` : **0 échec** de réplication dans les deux sens ; service WSUS redémarré sur DC01.

### Poste Windows 11

Dans la console WSUS, `USER1` déclare **3 mises à jour manquantes**, déjà approuvées pour `Postes` (dont 2 déjà téléchargées). Elles s'installent la nuit à 3 h avec la GPO `JCORP-Postes-MisesAJour`. **Pas encore vérifié** au moment où j'écris : le résultat de cette installation de nuit.

### Machines Linux, NAS et applications

| Machine | Avant | Après | Comment |
| --- | --- | --- | --- |
| Poste Debian (VM 702) | 148 paquets en retard, Debian 13.7 | Debian **13.8**, redémarré | `sudo apt update && sudo apt full-upgrade` |
| `JCORP-SRV01` (VM 705) | Grafana 13.3.1, GLPI 11.0.13 | Grafana **13.4.0**, GLPI **11.0.14**, redémarré | `apt full-upgrade` ; GLPI avec le script [`glpi-maj.sh`](../GLPI/scripts/glpi-maj.sh) |
| `JCORP-APP01` (VM 706) | Docker 29.10.1, Dokploy v0.31.7 | Docker **29.10.2**, Dokploy **v0.31.11**, redémarré | `apt full-upgrade` ; `docker service update --image dokploy/dokploy:v0.31.11 dokploy` |
| NAS TrueNAS (VM 704) | 25.10.1 | **25.10.8** | *Système > Mise à jour* (même branche « Goldeye », correctifs de sécurité), redémarrage automatique |

Pour GLPI, le script [`glpi-maj.sh`](../GLPI/scripts/glpi-maj.sh) sauvegarde d'abord la base (`mysqldump`) et le dossier, remplace le code par la nouvelle version en gardant `config`, `files`, `marketplace` et `plugins`, puis lance `php bin/console db:update` qui met la base à niveau. L'ancien dossier reste dans `/var/www/glpi-11.0.13` en cas de retour arrière.

**Choix :** je n'ai pas fait les changements de version **majeure** (GLPI 12, Prometheus 3) : ils risquent de casser l'agent GLPI, le lien avec l'AD et les tableaux Grafana. GLPI 11 et Prometheus 2.53 (paquet Debian) reçoivent encore les correctifs.

**Vérifié après les redémarrages :** pages GLPI et Grafana accessibles en HTTPS, site Checkpoint « ok » avec sa base de données, Dokploy accessible, Prometheus voit **9 cibles sur 9**, NAS : stockage `JCORP-DATA` sain, partage SMB et SNMP en service, connexion avec un compte AD toujours possible sur le poste Debian.

**Petit nettoyage :** le service `openipmi` (gestion des cartes de serveurs physiques, installé avec `ipmitool`) était en échec depuis novembre sur SRV01, APP01 et le poste Debian ; il ne sert à rien dans une VM, je l'ai désactivé.

## Pour l'oral

- **Pourquoi WSUS ?** Contrôler quelles mises à jour arrivent sur le parc, et voir quelles machines sont à jour depuis un seul endroit.
- **Comment un poste sait où aller ?** Par la GPO : elle écrit l'adresse du serveur WSUS dans le registre du poste.
- **Pourquoi redémarrer les DC un par un ?** Pour qu'il reste toujours un contrôleur qui répond (authentification et DNS) : c'est l'intérêt d'en avoir deux.
- **Port :** 8530 en HTTP (8531 en HTTPS).
- **Vérifier sur un poste :** `gpresult /r` (la GPO est appliquée), puis la clé `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate`.
