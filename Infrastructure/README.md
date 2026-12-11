# Infrastructure JCorp

Je regroupe ici les configurations techniques de mon projet JCorp, communes aux AP 1 et AP 2. Cette infrastructure évolue au fil des ateliers : réseau, machines virtuelles, services de domaine et services ajoutés par la suite.

| Documentation | Contenu | État |
| --- | --- | --- |
| [Feuille de route](Feuille-de-route.md) | Ordre AP 1/AP 2, ressources et décisions | **Terminée** — étapes 1 à 8 réalisées |
| [Création des VM Linux](VM%20Linux/Creation-des-VM-Linux.md) | VM 705 `JCORP-SRV01` et 706 `JCORP-APP01`, image cloud, cloud-init et recette | Réalisée et vérifiée |
| [GLPI](GLPI/GLPI.md) | Inventaire et assistance, AP 1 | **Terminé** — GLPI 11.0.13 (11.0.14 depuis le 11 décembre 2026), inventaire et cycle de ticket démontrés |
| [Grafana et Prometheus](Supervision/Grafana-Prometheus.md) | Supervision commune aux deux AP | **Installés le 19 novembre 2026**, alerte testée ; étendus à l'AP 2 le 3 décembre 2026 (site, conteneurs, serveurs de jeu) |
| [Dokploy](Dokploy/Dokploy.md) | Déploiement du site et de sa base, AP 2 | **Installé le 26 novembre 2026** (v0.31.4, v0.31.11 depuis le 11 décembre 2026) ; site et base déployés, mise à jour automatique à chaque commit |
| [TrueNAS](TrueNAS/TrueNAS.md) | VM 704, stockage, jonction AD, partage Commun et lecteur S: par GPO | Opérationnel |
| [Postes utilisateurs](Postes%20utilisateurs/Postes-utilisateurs.md) | Windows 11 et Debian joints au domaine, connexions AD validées | Opérationnels |
| [Architecture du réseau](Architecture-du-reseau.md) | Plages IP, VLAN, pont Proxmox et machines virtuelles | À jour |
| [HTTPS interne](HTTPS/HTTPS-interne.md) | Autorité JCorp Root CA, certificats de APP01 et SRV01, confiance des postes Windows (GPO) et Debian | **Réalisé le 4 décembre 2026**, poste Debian le 5 décembre |
| [WSUS](WSUS/WSUS.md) | Mises à jour Windows centralisées sur `JCORP-DC01`, GPO `JCORP-Postes-WSUS` et `JCORP-Serveurs-WSUS`, AP 1 | **Installé le 11 décembre 2026**, tout le parc mis à jour le même jour ; ajouté après le dépôt des fiches E6, hors évaluation |
| [Active Directory, GPO, DHCP et contrôleurs de domaine](Active%20Directory/Active-Directory-GPO-DHCP-Controleurs-de-domaine.md) | Domaine, DNS, OU, comptes, DHCP, GPO et second contrôleur | Opérationnel |

## Périmètre et avancement retenus

Je conserve une infrastructure simple : Proxmox, réseau VLAN 700, deux contrôleurs de domaine, DNS, DHCP, comptes et groupes, GPO, un poste Windows, un poste Debian et un NAS TrueNAS.

- [x] Domaine `ad.jcorp`, DNS, OU, comptes et groupes opérationnels ; connexion du compte Joshua Fernandes validée.
- [x] DHCP contrôlé : bail Windows visible, passerelle et DNS AD corrigés dans les options de l'étendue.
- [x] GPO configurées ; pas de campagne supplémentaire de tests des GPO générales prévue pour cette étape.
- [x] Windows 11 joint au domaine et connexion d'un utilisateur AD validée.
- [x] Second contrôleur de domaine `JCORP-DC02` réinstallé et promu le 4 décembre 2026 : réplication testée dans les deux sens, panne de `JCORP-DC01` surmontée ([procédure](Active%20Directory/Second-controleur-JCORP-DC02-et-licences.md)).
- [x] NAS, partage Commun et permissions terminés ; Joshua confirme les contrôles complémentaires du NAS.
- [x] Lecteur Commun S: déployé par GPO et ouvert avec succès après reconnexion.
- [x] Debian VM 702 joint à `ad.jcorp` dans l'OU `Postes` ; SSSD, identité AD et connexion graphique validés.

- [x] VM 705 `JCORP-SRV01` et VM 706 `JCORP-APP01` créées le 12 novembre 2026 : Debian 13, IP fixes, résolution par le DNS AD, agent invité actif. GLPI et la supervision sont installés sur la 705, Dokploy et le site sur la 706.

Le programme est complété le 29 octobre 2026 :

- [x] AP 1 : GLPI pour l'inventaire et le cycle d'un ticket. *Réalisé le 12 novembre 2026 : GLPI 11.0.13 sur `JCORP-SRV01`, actions automatiques en service, comptes par défaut sécurisés, GLPI Agent 1.21 remontant l'inventaire de `JCORP-DC01`, ticket n° 1 créé, attribué, résolu et clos. Complété le 7 décembre 2026 : 42 salariés et 17 groupes importés de l'AD (lien chiffré en LDAPS, port 636), 7 machines inventoriées (6 par agent, dont le poste Windows 11 par la GPO `JCORP-Postes-AgentGLPI`, et le NAS par SNMP), synchronisation des salariés chaque nuit, certificats LDAPS des DC surveillés par Grafana, tableau de bord sur les vraies données.*
- [x] AP 1 : Grafana/Prometheus pour les métriques Windows/Linux et une alerte testée. *`JCORP-SRV01` et `JCORP-DC01` supervisés, alerte déclenchée puis résolue le 19 novembre 2026.*
- [x] AP 2 : Dokploy pour déployer un site d'offres de serveurs de jeux et sa base. *Site Checkpoint et PostgreSQL 18, le 26 novembre 2026.*
- [x] AP 2 : DNS/HTTPS, mise à jour depuis GitHub, logs, retour de version applicative et extension de la supervision. *Les 15 tests du [plan de validation](../AP%202/Plan-de-validation.md) réussis entre le 26 novembre et le 4 décembre 2026.*

La segmentation complète, le chantier global de sauvegarde/restauration et les autres applications métier restent exclus. Le paiement reste simulé ; les serveurs de jeu sont créés automatiquement, les offres VPS et bots Discord sont encore en développement (livraison manuelle, factures non vérifiées par une vraie commande).

## Scripts

| Script | Utilisation |
| --- | --- |
| [JCORP-Reset-AD.ps1](Active%20Directory/JCORP-Reset-AD.ps1) | Réinitialisation de la structure JCorp et création des comptes et groupes |
| [JCORP-GPO.ps1](GPO/JCORP-GPO.ps1) | Création des stratégies de groupe et des liens vers les OU |

Les captures de la documentation AD, DHCP et GPO sont conservées dans le sous-dossier `Active Directory/images`.

[Présentation du projet](../README.md) - [Suivi AP 1](../AP%201/README.md)
