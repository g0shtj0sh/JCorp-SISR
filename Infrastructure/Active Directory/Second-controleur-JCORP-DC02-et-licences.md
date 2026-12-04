# Second contrôleur JCORP-DC02 et licences d'évaluation - JCorp

Je décris ici la reconstruction du second contrôleur de domaine `JCORP-DC02` (VM 703) le 4 décembre 2026, et la façon dont je garde les deux contrôleurs sous licence d'évaluation Windows Server jusqu'à la fin du BTS. Cette page complète la [documentation Active Directory](Active-Directory-GPO-DHCP-Controleurs-de-domaine.md). Les fichiers utilisés sont dans le dossier [`JCORP-DC02`](JCORP-DC02/).

## 1. Point de départ : ce que j'ai constaté

| Constat du 4 décembre 2026 | Conséquence |
| --- | --- |
| `JCORP-DC01` (VM 700) : Windows Server 2022 Standard **Evaluation**, licence proche de l'expiration | Le domaine entier dépend de ce serveur |
| VM 703 `DC2-JCorp` : licence d'évaluation **déjà expirée** | Deux `slmgr /rearm` ne lui ont donné que **10 jours** chacun |
| VM 703 : Gestionnaire de serveur avec **Rôles : 0**, serveur absent de l'annuaire | Ce serveur n'avait **jamais été promu** contrôleur de domaine |

**Correction de la documentation précédente :** j'avais noté le second contrôleur comme « fonctionnel selon ma validation ». Le contrôle du 4 décembre montre que ce n'était pas le cas : la VM existait, mais elle n'était ni contrôleur ni membre de l'AD. J'ai donc réinstallé la VM 703 proprement plutôt que de la réparer.

## 2. Licences d'évaluation : comment elles marchent

Une version d'évaluation de Windows Server fonctionne **180 jours**. La commande `slmgr /rearm` remet ce compteur à 180 jours, au maximum **6 fois** par installation, et demande un redémarrage. Une fois la licence expirée, un rearm ne donne plus que 10 jours : il faut donc prolonger **avant** l'expiration.

```powershell
slmgr /dlv      # affiche la licence, les jours restants et le nombre de rearm disponibles
slmgr /rearm    # remet le compteur à 180 jours (redémarrage obligatoire)
```

> Astuce : par la console Proxmox en clavier AZERTY, le caractère `/` ne passe pas ; `slmgr -dlv` fonctionne aussi.

### Ce que j'ai fait

- **Réalisé sur DC01 :** `slmgr /rearm` puis redémarrage. **Vérifié :** 180 jours restants (fin vers le 2 juin 2027), 5 prolongations encore disponibles.
- **Automatisé :** la tâche planifiée **« JCorp - Prolonger licence »** (compte `SYSTEM`) lance le script [`Prolonger-Licence.ps1`](JCORP-DC02/Prolonger-Licence.ps1), copié dans `C:\JCorp\`. Chaque semaine, il lit les jours restants. S'il en reste moins de 30, il fait le rearm puis redémarre le serveur. Chaque passage est écrit dans `C:\JCorp\licence.log`. Sans plus aucun rearm disponible, il écrit une alerte au lieu d'agir.
  - DC01 : le dimanche à **03:00** ; DC02 : le dimanche à **03:30**. Les deux contrôleurs ne redémarrent donc jamais en même temps.
- **Vérifié sur DC01 :** un passage en mode simulation (option `-Simulation`, qui écrit dans le journal sans rien faire), puis un vrai passage de la tâche ; les deux lignes sont dans `C:\JCorp\licence.log`.

Création de la tâche (sur chaque contrôleur, en changeant l'heure) :

```powershell
$action  = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -ExecutionPolicy Bypass -File C:\JCorp\Prolonger-Licence.ps1'
$declenc = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Sunday -At 03:00
Register-ScheduledTask -TaskName 'JCorp - Prolonger licence' -Action $action -Trigger $declenc -User 'SYSTEM' -RunLevel Highest
```

Capture du 4 décembre 2026 sur `JCORP-DC02` (`slmgr /dlv`) : édition `ServerStandardEval`, **180 jours** restants, **6** réinitialisations disponibles.

![Licence d'évaluation de JCORP-DC02 : 180 jours et 6 réinitialisations restantes](images/dc02-licence-slmgr.png)

**Calcul de la durée couverte :** 180 jours par rearm × 6 rearm ≈ 3 ans par serveur. Les deux contrôleurs restent sous licence jusqu'à fin 2029 environ, donc bien après mon examen (2027).

### Pourquoi je n'utilise pas d'activation « à vie »

On trouve en ligne des clés « KMS » et des listes de serveurs KMS publics qui activeraient Windows sans limite. Je ne les ai pas utilisés :
- ces serveurs ne sont pas ceux de Microsoft : activer par ce moyen contourne la licence, ce qui n'a pas sa place dans un projet présenté au jury ;
- ces serveurs sont inconnus : faire contacter par mon contrôleur de domaine une machine dont je ne connais pas l'exploitant est un risque de sécurité ;
- une édition d'évaluation ne se convertit pas en édition complète (`DISM /Set-Edition`) une fois le serveur promu contrôleur de domaine.

La solution légale consiste à prolonger l'évaluation, comme je le fais ici, ou à utiliser une clé fournie par l'école (programme Azure Dev Tools for Teaching, si l'école y a accès).

## 3. Réinstallation automatique de la VM 703

| Paramètre | Valeur |
| --- | --- |
| VM Proxmox | **703**, renommée `JCORP-DC02` |
| Système | Windows Server 2022 Standard Évaluation (expérience de bureau) |
| Disque | nouveau disque de 50 Gio ; l'ancien disque a été détaché puis supprimé |
| Réseau | pont `vmbr2`, **VLAN 700** (l'ancienne carte était sur le pont `ArtAP1LAN`) |
| Adresse | **`10.2.101.151/24`** fixe, hors du pool DHCP (.11 à .150), passerelle `10.2.101.1` |

Pour ne pas cliquer dans tout l'assistant d'installation, j'ai utilisé un fichier de réponses [`autounattend.modele.xml`](JCORP-DC02/autounattend.modele.xml), placé sur un petit ISO monté en second lecteur CD. L'installation de Windows le lit toute seule : langue et clavier français, partitionnement du disque, image Standard avec bureau, nom `JCORP-DC02`, fuseau horaire de Paris, mot de passe administrateur. Dans le dépôt, le mot de passe est remplacé par `__MDP__` ; je le remets seulement au moment de fabriquer l'ISO.

Au premier démarrage, le script [`jcorp-premier-demarrage.ps1`](JCORP-DC02/jcorp-premier-demarrage.ps1) fixe l'adresse IP, met `JCORP-DC01` comme DNS et ouvre WinRM (administration PowerShell à distance, port 5985). Il garde un journal dans `C:\JCorp\premier-demarrage.log`.

## 4. Promotion en second contrôleur de domaine

```powershell
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
$cred = Get-Credential 'administrateur@ad.jcorp'      # forme UPN : voir le piège ci-dessous
Install-ADDSDomainController -DomainName 'ad.jcorp' -InstallDns -Credential $cred `
    -SafeModeAdministratorPassword (Read-Host -AsSecureString 'Mot de passe DSRM')
```

Le serveur redémarre tout seul. Il devient contrôleur, serveur DNS et catalogue global de `ad.jcorp`.

Le Gestionnaire de serveur de `JCORP-DC02` affiche ensuite **3 rôles** : AD DS, DNS, et Services de fichiers et de stockage, tous avec une facilité de gestion au vert. La case rouge « Services : 1 » signale un service automatique arrêté : `edgeupdate`, la mise à jour de Microsoft Edge. Ce service sans rapport avec l'annuaire ne tourne que de temps en temps, c'est normal.

![Gestionnaire de serveur de JCORP-DC02 avec les rôles AD DS, DNS et fichiers](images/dc02-gestionnaire-roles.png)

### Le piège rencontré : erreurs 1908 et 1825

**Incident :** mes premières promotions avec l'identifiant `AD\Administrateur` ont échoué avec l'erreur **1908** (« Impossible de trouver un contrôleur de domaine pour ce domaine »), suivie de l'erreur **1825**. Pourtant, DC01 répondait bien au ping et au DNS.

**Cause :** pendant la promotion, le service Netlogon du futur contrôleur est arrêté. Le nom court du domaine (forme `DOMAINE\compte`) ne peut alors plus être résolu, et l'assistant ne retrouve plus DC01.

**Correction :** j'ai donné l'identifiant sous la forme **`administrateur@ad.jcorp`**, qui passe par le DNS. Avec cet identifiant, la promotion a réussi.

**Nettoyage après un échec, à faire avant de recommencer :**
- supprimer l'objet serveur orphelin laissé dans les sites AD (`Sites et services Active Directory` > `Default-First-Site-Name` > `Servers` > `JCORP-DC02`) ;
- ne **pas** effacer toute la clé registre `HKLM\SYSTEM\CurrentControlSet\Services\NTDS`. Je l'ai fait une fois : la promotion suivante a échoué avec « Failed to configure extension point keys: 2 », et j'ai dû désinstaller puis réinstaller le rôle AD DS. J'ai aussi rencontré l'erreur **2542** (base remplacée, valeur « DSA Database Epoch ») pendant ces essais.

## 5. Réplication : tests réalisés

Après la promotion, j'ai lancé `repadmin /kcc` sur les deux contrôleurs pour créer tout de suite les liaisons de réplication, sans attendre le calcul automatique.

| Test du 4 décembre 2026 | Résultat vérifié |
| --- | --- |
| Création d'un objet `test-replication` sur DC01 | visible sur DC02 |
| Suppression de cet objet sur DC02 | marqué `isDeleted = True` sur DC01 |
| `repadmin /replsummary` | **0 échec** dans les deux sens |

WinRM ne permet pas de lancer depuis un serveur une commande qui interroge à son tour un autre serveur (problème du « double saut »). J'ai donc lancé les contrôles **en local sur chaque contrôleur**.

```powershell
repadmin /replsummary
repadmin /showrepl
dcdiag /test:Replications /test:Advertising
```

Capture du 4 décembre 2026 sur `JCORP-DC02` : les deux contrôleurs sont catalogues globaux du même site, et `repadmin /replsummary` compte **0 échec sur 5** dans chaque sens.

![Les deux contrôleurs et le résumé de réplication sans échec](images/dc02-replication.png)

## 6. DNS de secours pour les postes

Pour que les postes trouvent encore le domaine si DC01 s'arrête, j'ai ajouté DC02 comme second DNS :

| Réglage | Avant | Après |
| --- | --- | --- |
| DHCP, option **006 Serveurs DNS** | `10.2.101.10` | `10.2.101.10, 10.2.101.151` |
| Carte réseau de DC01, DNS | `10.2.101.10` | `10.2.101.10, 10.2.101.151` |

**Correction après le test de panne (section 7) :** ce réglage DHCP ne suffit pas. Sur le poste Windows 11 (`User1`), `ipconfig /all` montre que l'adresse `10.2.101.12` vient du **serveur DHCP `10.2.101.1`**, c'est-à-dire de la passerelle du labo de l'école, et non de `JCORP-DC01`. La passerelle distribue un seul DNS, `10.2.101.10`, et le suffixe `home.arpa`. Le DHCP de `JCORP-DC01` est bien actif et autorisé, mais il n'avait **aucun bail** en cours le 4 décembre : la passerelle répond avant lui. Mon option 006 à deux DNS n'atteint donc aucun poste.

## 7. Test de panne de JCORP-DC01 — 4 décembre 2026

**Prévu :** éteindre DC01 et vérifier que le poste Windows 11 trouve encore le domaine grâce à DC02.

**Préparation :** le compte de test `jfernandes` avait un mot de passe **expiré**. La stratégie de domaine par défaut impose un changement tous les 42 jours, et les comptes ont été créés le 1er octobre. Pour ne pas changer le mot de passe commun du labo, j'ai seulement remis à zéro la date du mot de passe de ce compte (`pwdLastSet` à 0 puis à -1) : même mot de passe, 42 jours de plus. Le même jour, **42 des 43 comptes actifs** étaient dans ce cas ; seul `Administrateur` ne l'était pas.

**Réalisé :** arrêt propre de DC01 (`Stop-Computer`), puis tests sur le poste `User1`, session de Joshua Fernandes ouverte :

| Test sur le poste, DC01 éteint | Résultat |
| --- | --- |
| `ping 10.2.101.10` | hôte injoignable (DC01 bien éteint) |
| `nltest /dsgetdc:ad.jcorp /force` (chercher un contrôleur) | **échec** : `1355 ERROR_NO_SUCH_DOMAIN` |
| `Resolve-DnsName ad.jcorp` (DNS du poste) | **échec** : délai dépassé |
| `Resolve-DnsName ad.jcorp -Server 10.2.101.151` (DC02 interrogé directement) | **réussi** : `10.2.101.10` et `10.2.101.151` |

![Poste User1 avec DC01 éteint : domaine introuvable, mais DC02 répond quand on l'interroge directement](images/panne-dc01-poste-sans-domaine.png)

**Résultat vérifié :** DC02 fonctionne (DNS et annuaire), mais **le poste ne le trouve pas**, car son seul DNS est DC01. Le second contrôleur n'assure donc pas encore la continuité pour les postes. J'ai rallumé DC01 : ses services sont repartis, la réplication avec DC02 est revenue à 0 échec, et le poste a retrouvé `\\JCORP-DC01.ad.jcorp` avec `nltest`.

**Corrections possibles, à choisir :**
1. une GPO « Serveurs DNS » (`Configuration ordinateur > Modèles d'administration > Réseau > Client DNS`) avec `10.2.101.10 10.2.101.151`, liée aux postes : elle marche quel que soit le serveur DHCP ;
2. demander à l'enseignant de mettre les deux DNS dans le DHCP de la passerelle du labo, ou de couper ce DHCP sur le VLAN 700 pour que celui de JCorp serve ;
3. des DNS fixes sur chaque poste (peu adapté à un parc).

## 8. Ce qui reste à faire

- [ ] Choisir et appliquer une correction DNS, puis refaire le test de panne.
- [ ] Mots de passe expirés des comptes de test : décider (allonger la durée dans la stratégie du domaine pour le labo, ou rafraîchir les comptes avant l'oral).
