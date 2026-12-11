# Architecture du réseau - JCorp

Cette architecture fait partie de mon [infrastructure commune](README.md). La configuration AD, DNS, DHCP et GPO est présentée dans la [documentation des services de domaine](Active%20Directory/Active-Directory-GPO-DHCP-Controleurs-de-domaine.md).

## Référence métier et adaptation

Dans le [scénario RedOne](https://docs.google.com/document/d/13dC98HuGbrRNXuTOotnaGaNbwyVlJhWZ/edit), les services sont séparés par VLAN. Un commutateur de niveau 3 contrôle les échanges entre réseaux, tandis qu'un pare-feu/proxy encadre la sortie vers Internet. Pour cette réalisation simplifiée, j'utilise le VLAN 700 et le réseau `10.2.101.0/24`. Les autres plages restent attribuées mais leur segmentation complète est hors périmètre.

| Élément | JCorp |
| --- | --- |
| Mes réseaux IP | `10.2.101.0/24` à `10.2.120.0/24` |
| Mes VLAN | 700 à 799 |
| Mes VMID | 700 à 799 |
| Réseau du premier serveur | `10.2.101.0/24` |
| VLAN du premier serveur | 700 |
| Pont Proxmox observé | `vmbr2`, compatible VLAN |
| Contrôleur de domaine | VM 700, `JCORP-DC01`, `10.2.101.10/24` |
| Poste Windows 11 | VM 701, `User1-JCorp-Windows`, joint au domaine, bail DHCP `10.2.101.12`, lecteur S: Commun fonctionnel |
| Poste Debian | VM 702, `User2-JCorp-Debian`, `User2-JCorp.ad.jcorp`, IP `10.2.101.11/24` observée, joint au domaine dans l'OU `Postes`, connexion AD validée, pont `vmbr2` et VLAN 700 |
| Second contrôleur de domaine | VM 703, `JCORP-DC02`, `10.2.101.151`, DNS et catalogue global, réinstallé et promu le 4 décembre 2026 ([procédure](Active%20Directory/Second-controleur-JCORP-DC02-et-licences.md)) |
| NAS TrueNAS | VM 704, `NAS-JCorp`, TrueNAS CE 25.10.1 joint au domaine, partage Commun et GPO du lecteur S: opérationnels, IP fixe `10.2.101.152/24` renseignée, pont `vmbr2` et VLAN 700 |
| Serveur de services AP 1 | VM 705, `JCORP-SRV01`, Debian 13, IP fixe `10.2.101.153/24`, pont `vmbr2` et VLAN 700, créée et contrôlée le 12 novembre 2026, non jointe au domaine ; GLPI, Prometheus, Grafana, HTTPS par Apache (`glpi.ad.jcorp`, `grafana.ad.jcorp`) |
| Serveur d'hébergement AP 2 | VM 706, `JCORP-APP01`, Debian 13, IP fixe `10.2.101.154/24`, pont `vmbr2` et VLAN 700, créée et contrôlée le 12 novembre 2026, non jointe au domaine ; Docker, Dokploy, site Checkpoint (`checkpoint.ad.jcorp`) et serveurs de jeu |
| DHCP | Rôle installé sur `JCORP-DC01`, pool `10.2.101.11` à `10.2.101.150` |
| WSUS | Rôle installé sur `JCORP-DC01` le 11 décembre 2026, `http://jcorp-dc01.ad.jcorp:8530` ([procédure](WSUS/WSUS.md)) |
| Passerelle du premier serveur | `10.2.101.1` |

J'ai relié la carte réseau de la VM au pont `vmbr2`, lui-même relié à l'interface physique `eno3`. Au départ, la carte n'avait pas de tag VLAN et la VM ne joignait pas sa passerelle. J'ai ajouté le tag **700** à la carte réseau ; le ping vers **`10.2.101.1`** répond maintenant sans perte. La segmentation complète entre les autres réseaux n'est pas retenue pour cette réalisation.

## Fonctionnement retenu

1. Le DHCP de `JCORP-DC01` est configuré pour distribuer les adresses du pool `10.2.101.11–10.2.101.150`, la passerelle `10.2.101.1`, les DNS AD `10.2.101.10` et `10.2.101.151` (second DNS ajouté le 4 décembre 2026) et le suffixe `ad.jcorp`. Les options ont été contrôlées et corrigées le 29 octobre 2026. Le poste Windows peut aussi recevoir son bail du DHCP de la passerelle du labo : la GPO `JCORP-Postes-DNS` lui impose alors les deux DNS AD.
2. Windows et Debian sont joints au domaine pour l'authentification. Le client Debian utilise SSSD ; les réglages Windows des GPO ne deviennent pas automatiquement des réglages Linux.
3. Le NAS fixe `10.2.101.152` expose le partage Commun ; la GPO monte `\\JCORP-NAS01.ad.jcorp\Commun` en S: pour les utilisateurs de l'OU Utilisateurs.

Le DNS AD conserve la résolution interne et transmet les demandes externes à `10.2.101.1`, après correction des redirecteurs le 29 octobre 2026. La résolution Internet a été vérifiée depuis Debian avant l'installation des outils AD.

## Extensions des AP

Les deux VM supplémentaires retenues le 29 octobre 2026 ont été **créées le 12 novembre 2026** : services AP 1 (GLPI, MariaDB, Grafana et Prometheus, 2 vCPU, 4 Gio RAM, 40 Gio disque) et hébergement AP 2 (Docker/Dokploy, site et sa base, serveurs de jeu, 4 vCPU, 4 Gio RAM à la création puis 10 Gio depuis le 3 décembre 2026, 60 Gio disque). Les VMID 705 et 706, les noms JCORP-SRV01 et JCORP-APP01 et les IP 10.2.101.153 et 10.2.101.154 sont désormais affectés et contrôlés, et non plus seulement proposés. Cette décision remplaçait la proposition de trois VM ; la VM 707 n'est plus prévue. Le déroulé, les écarts et la recette figurent dans la [procédure de création](VM%20Linux/Creation-des-VM-Linux.md).

Les deux adresses sont prises hors du pool DHCP `10.2.101.11–10.2.101.150`, comme celle du NAS.

L'AP 1 ajoute l'inventaire/support et la supervision. L'AP 2 a ajouté un site avec sa base, des serveurs de jeu créés à la demande, le HTTPS interne, et a étendu cette supervision aux conteneurs et à la disponibilité HTTP. La VM 702 reste un poste utilisateur Debian.

Le chantier global de sauvegarde/restauration, la segmentation complète et les autres applications métier restent exclus du périmètre. Le retour de version applicative du site a été démontré en AP 2 (T10).

Les visiteurs médicaux du scénario sont des salariés nomades. Le VLAN « Visiteurs » du dossier RedOne concerne les invités Wi-Fi : ces deux notions ne doivent pas être confondues.

