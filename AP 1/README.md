# AP 1 - Suivi du premier atelier JCorp

## Contexte et périmètre

Le dossier [RedOne](https://docs.google.com/document/d/13dC98HuGbrRNXuTOotnaGaNbwyVlJhWZ/edit) sert de référence métier. Pour JCorp, je retiens une infrastructure simple sur Proxmox : un réseau VLAN 700, deux contrôleurs de domaine, DNS, DHCP, les comptes et groupes, les GPO, un poste Windows, un poste Debian et un NAS.

Le périmètre est complété par GLPI pour l'inventaire et le support, Grafana/Prometheus pour la supervision, puis, après le dépôt des fiches E6, WSUS pour les mises à jour Windows (hors évaluation). La segmentation complète, le chantier global de sauvegarde/restauration et les autres applications métier restent exclus.

## Documentation

| Sujet | Contenu | État |
| --- | --- | --- |
| [Infrastructure](../Infrastructure/README.md) | Vue globale, avancement, scripts et captures | À jour |
| [Architecture du réseau](../Infrastructure/Architecture-du-reseau.md) | Réseau VLAN 700 et machines virtuelles | À jour |
| [Active Directory, GPO, DHCP et contrôleurs](../Infrastructure/Active%20Directory/Active-Directory-GPO-DHCP-Controleurs-de-domaine.md) | Domaine, DNS, DHCP, OU, comptes et GPO | Opérationnel |
| [TrueNAS](../Infrastructure/TrueNAS/TrueNAS.md) | Stockage, jonction AD, partage Commun, permissions et lecteur S: | Terminé |
| [GLPI](../Infrastructure/GLPI/GLPI.md) | Inventaire du poste pilote et cycle de ticket | **Terminé** — serveur, inventaire et ticket démontrés ; données réelles de l'AD et parc complet (6 machines) depuis le 7 décembre 2026 |
| [Grafana et Prometheus](../Infrastructure/Supervision/Grafana-Prometheus.md) | Tableaux de bord et alerte testée | **Réalisé le 19 novembre 2026** |
| [WSUS et mises à jour du parc](../Infrastructure/WSUS/WSUS.md) | Mises à jour Windows centralisées sur `JCORP-DC01`, GPO des postes et des serveurs, mise à jour de toutes les machines | **Réalisé le 11 décembre 2026**, après le dépôt des fiches E6 (hors évaluation) |
| [Feuille de route](../Infrastructure/Feuille-de-route.md) | Ordre des étapes, ressources et décisions | Terminée |
| [Création des VM Linux](../Infrastructure/VM%20Linux/Creation-des-VM-Linux.md) | VM 705 `JCORP-SRV01` et 706 `JCORP-APP01` | Réalisée et vérifiée |
| [Postes utilisateurs](../Infrastructure/Postes%20utilisateurs/Postes-utilisateurs.md) | Installation et configuration des clients | Windows et Debian opérationnels |

## Avancement au 29 octobre 2026

- [x] Premier contrôleur `JCORP-DC01`, VM 700 : domaine `ad.jcorp`, NetBIOS `JCORP`, DNS `10.2.101.10/24`, passerelle `10.2.101.1`.
- [x] OU, groupes et comptes en place ; connexion de Joshua Fernandes validée. Cette validation fonctionnelle ne constitue pas un inventaire individuel de tous les comptes.
- [x] DHCP contrôlé dans la console : bail de `User1.ad.jcorp` en `10.2.101.12`. Options corrigées : routeur `10.2.101.1`, DNS AD `10.2.101.10` seul, suffixe `ad.jcorp` (le 4 décembre 2026, `10.2.101.151` de `JCORP-DC02` a été ajouté en second DNS). Captures et limites du contrôle dans la documentation AD/DHCP.
- [x] GPO configurées ; aucune campagne supplémentaire de contrôle des GPO générales demandée pour cette étape.
- [x] Windows 11, VM 701, joint au domaine avec une connexion utilisateur AD fonctionnelle.
- [x] Second contrôleur, VM 703 `JCORP-DC02` (`10.2.101.151`) : l'ancienne VM `DC2-JCorp` n'avait en réalité jamais été promue. Je l'ai réinstallée et promue le 4 décembre 2026 ; réplication testée dans les deux sens. Test de panne de DC01 (4 décembre) : un premier essai échouait, car le DHCP de la passerelle du labo ne donnait que DC01 comme DNS aux postes ; corrigé par la GPO `JCORP-Postes-DNS` (script de démarrage qui donne les deux DNS), puis test refait avec succès : DC01 éteint, le poste trouve le domaine par DC02. Licences d'évaluation des deux contrôleurs prolongées automatiquement ; voir la [procédure DC02](../Infrastructure/Active%20Directory/Second-controleur-JCORP-DC02-et-licences.md).
- [x] NAS TrueNAS, VM 704 `JCORP-NAS01`, joint au domaine ; partage Commun et permissions terminés. Joshua confirme les contrôles complémentaires du NAS.
- [x] Lecteur S: déployé par la GPO `JCORP-Utilisateurs-LecteursReseau`, visible et accessible après reconnexion de Joshua.
- [x] Debian, VM 702, joint au domaine dans l'OU `Postes` ; SSSD actif, compte Joshua reconnu et connexion graphique validée.

GLPI/MariaDB et Grafana/Prometheus sont regroupés dans une seule VM Linux de services (**2 vCPU, 4 Gio RAM, 40 Gio disque**), la VM **705 `JCORP-SRV01`**, créée le 12 novembre 2026. La seconde VM, **706 `JCORP-APP01`**, est dédiée à l'hébergement AP 2. Le déroulé de leur création figure dans la [procédure dédiée](../Infrastructure/VM%20Linux/Creation-des-VM-Linux.md).

## Avancement au 12 novembre 2026

- [x] VM **705 `JCORP-SRV01`** (`10.2.101.153/24`) et VM **706 `JCORP-APP01`** (`10.2.101.154/24`) créées, démarrées et contrôlées : Debian 13, IP fixes, résolution interne et externe par le DNS AD, horloge synchronisée, agent invité actif. Aucun service applicatif n'y est installé.

## Compléments AP 1 retenus le 29 octobre 2026

- [x] Installer GLPI. *GLPI **11.0.13** sur `JCORP-SRV01`, Apache 2.4.71, PHP 8.4.27, MariaDB 11.8.6. Intégrité du code validée, actions automatiques déclenchées chaque minute par un timer systemd, page d'authentification joignable depuis le VLAN 700.*
- [x] Changer les mots de passe des quatre comptes livrés par défaut.
- [x] Inventorier au moins un poste Windows avec GLPI Agent. *GLPI Agent **1.21**. Machine inventoriée : `JCORP-DC01` (VM 700) et non la VM 701 prévue — écart assumé et documenté. Windows Server 2022 21H2, 45 logiciels, MAC recoupée avec la configuration Proxmox. Le 7 décembre 2026, la VM 701 a été ajoutée par GPO, avec `JCORP-DC02`, `JCORP-SRV01`, `JCORP-APP01` et le poste Debian : 6 machines inventoriées ; le NAS s'y ajoute par SNMP (7 machines). Salariés synchronisés depuis l'AD chaque nuit, certificats LDAPS des DC surveillés.*
- [x] Créer, attribuer, traiter et résoudre un ticket de démonstration. *Ticket n° 1 sur la disparition du lecteur `S:`, créé par `post-only`, attribué à `tech`, solution enregistrée et approuvée, clos le 12 novembre 2026 à 17:04:41.*
- [x] Installer Grafana, Prometheus et les collecteurs d'une cible Windows et d'une cible Linux. *Prometheus 2.53.3 et Grafana 13.3.1 sur `JCORP-SRV01`, Node Exporter 1.9.0 (Linux) et Windows Exporter 0.31.3 sur `JCORP-DC01`, les deux cibles UP.*
- [x] Afficher CPU, RAM, disque et disponibilité. *Tableau Node Exporter Full importé, valeurs réelles affichées.*
- [x] Déclencher puis résoudre une alerte de test ; documenter les résultats. *Règle `JCORP-DC01 injoignable` passée en Firing après arrêt du seul `windows_exporter`, revenue à Normal au rétablissement. Alertes et résolutions envoyées sur Discord.*

Le socle est terminé, les deux VM sont en place, et **l'AP 1 est bouclée** : inventaire GLPI et cycle de ticket démontrés le 12 novembre 2026, supervision Prometheus/Grafana installée et validée par une panne simulée le 19 novembre 2026 ([procédure](../Infrastructure/Supervision/Grafana-Prometheus.md)). La suite se joue en AP 2 avec Dokploy.

## WSUS et mises à jour du parc (11 décembre 2026)

> **Ajouté après le dépôt de mes fiches E6.** WSUS et la mise à jour du parc datent du 11 décembre 2026, après l'envoi des fiches de l'épreuve E6. Ils ne font donc **pas partie de la réalisation présentée au jury** et ne sont pas à prendre en compte pour l'évaluation : c'est un prolongement de l'AP 1, fait pour continuer à faire vivre l'infrastructure.

- [x] Installer WSUS sur `JCORP-DC01` (sans VM dédiée, comme dans les autres infrastructures de ma classe) : catalogue Windows 11 et Server 2022, mises à jour critiques et de sécurité, synchronisation chaque nuit à 1 h. *560 mises à jour synchronisées, 555 approuvées automatiquement pour les postes.*
- [x] Ranger les machines par GPO : `JCORP-Postes-WSUS` (groupe `Postes`, installation automatique) et `JCORP-Serveurs-WSUS` (groupe `Serveurs`, installation lancée par moi). *DC01, DC02 et le poste Windows 11 inscrits dans le bon groupe.*
- [x] Mettre à jour tout le parc, après un instantané Proxmox de chaque VM. *Les deux DC passés de l'image de 2022 (build 20348.587) à la mise à jour de décembre 2026 (build 20348.6019), redémarrés l'un après l'autre, réplication sans échec ; poste Debian, `JCORP-SRV01`, `JCORP-APP01` et NAS (TrueNAS 25.10.8) à jour ; GLPI 11.0.14, Grafana 13.4.0, Dokploy v0.31.11.*
- [ ] Contrôler l'installation de nuit des 3 dernières mises à jour du poste Windows 11 (approuvées, prévues à 3 h).

Détail, commandes et vérifications : [procédure WSUS](../Infrastructure/WSUS/WSUS.md).

## Lien avec l'AP 2

L'[AP 2](../AP%202/README.md) a ajouté Dokploy et le site d'offres de serveurs de jeux Checkpoint, avec sa base de données. La plateforme Grafana de l'AP 1 supervise depuis le 3 décembre 2026 ce serveur, ses conteneurs, les serveurs de jeu et la disponibilité du site, avec une alerte Discord testée (T11 et T12).
