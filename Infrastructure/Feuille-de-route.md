# Feuille de route JCorp

**Statut : terminée, mise à jour le 5 décembre 2026.** Cette feuille de route décrit les travaux acceptés pour les AP 1 et AP 2. Les huit étapes sont réalisées : socle, GLPI et supervision (AP 1), puis Dokploy, site Checkpoint, DNS/HTTPS, supervision étendue et démonstration (AP 2, 15 tests réussis).

## 1. Ordre de réalisation

| Étape | Travail | Critère pour passer à la suite |
| --- | --- | --- |
| 1 — terminé | Jonction du poste Debian existant | Membre du domaine dans l'OU Postes, résolution AD/Internet, identité et test de jonction validés ; connexion graphique confirmée |
| 2 — partiellement couvert | Vérifier les ressources Proxmox et les paramètres disponibles | VMID/IP libres, RAM/CPU/disque disponibles, sortie réseau et résolution DNS confirmées. **VMID et IP contrôlés libres, ressources relevées sans audit formel** (hôte manifestement surdimensionné), réseau et résolution confirmés dans les VM créées |
| 3 — terminé | Installer GLPI et son agent sur un poste pilote | **GLPI 11.0.13 installé, GLPI Agent 1.21 remontant l'inventaire de `JCORP-DC01`, ticket n° 1 créé, attribué, résolu et clos**. Complété le 7 décembre 2026 : 42 salariés et 17 groupes importés de l'AD (lien chiffré en LDAPS, port 636), 7 machines inventoriées (6 par agent, dont le poste Windows 11 par la GPO `JCORP-Postes-AgentGLPI`, et le NAS par SNMP), synchronisation des salariés chaque nuit, certificats LDAPS des DC surveillés par Grafana, tableau de bord sur les vraies données. ([procédure](GLPI/GLPI.md)) |
| 4 — terminé | Installer Prometheus, Grafana et les collecteurs nécessaires | **Prometheus 2.53.3, Grafana 13.3.1, Node Exporter sur `JCORP-SRV01` et Windows Exporter sur `JCORP-DC01` ; tableau de bord en valeurs réelles, alerte déclenchée puis résolue le 19 novembre 2026** ([procédure](Supervision/Grafana-Prometheus.md)) |
| 5 — terminé | Préparer les VM Linux et installer Dokploy | **Les deux VM sont créées ; Docker 29.10.1 et Dokploy v0.31.4 sont installés et sains sur `JCORP-APP01` depuis le 26 novembre 2026** ([procédure](Dokploy/Dokploy.md)) ; premier déploiement sain le 26 novembre |
| 6 — terminé | Créer puis déployer le site et sa base | Catalogue et formulaire fonctionnels, données persistantes après redéploiement. **Site Checkpoint et PostgreSQL 18 déployés le 26 novembre 2026 ; T04 à T06 réussis** ([déploiement](../AP%202/Deploiement-Checkpoint.md)) |
| 7 — terminé | Configurer DNS/HTTPS et intégrer la supervision | URL fonctionnelle depuis un client, certificat valide dans le contexte retenu et disponibilité surveillée. **`https://checkpoint.ad.jcorp` avec l'autorité interne JCorp (T01 à T03), supervision et alerte Discord du site (T11, T12)** ([HTTPS](HTTPS/HTTPS-interne.md)) |
| 8 — terminé | Réaliser la démonstration et terminer les preuves | Mise à jour depuis GitHub, consultation des logs et retour applicatif à une version connue. **T07 à T10 réussis le 27 novembre 2026 ; les 15 tests du [plan de validation](../AP%202/Plan-de-validation.md) réussis** |

## 2. Deux VM supplémentaires retenues

**Décision validée le 29 octobre 2026 : créer deux VM Linux sans interface graphique.** GLPI, sa base MariaDB, Grafana et Prometheus partagent la VM de services AP 1. Docker/Dokploy, le site et sa base applicative utilisent une seconde VM, dédiée à l'AP 2. Cette décision remplace la proposition initiale de trois VM.

| VM prévue | Services | VMID proposé | Nom proposé | IP proposée | Ressources de départ retenues |
| --- | --- | --- | --- | --- | --- |
| Services AP 1 | GLPI, MariaDB, Grafana, Prometheus | 705 | JCORP-SRV01 | 10.2.101.153/24 | 2 vCPU, 4 Gio RAM (4096 Mio), disque 40 Gio |
| Hébergement AP 2 | Docker, Dokploy, site et base du site, serveurs de jeu | 706 | JCORP-APP01 | 10.2.101.154/24 | 4 vCPU, 10 Gio RAM depuis le 3 décembre 2026 (4 Gio à la création), disque 60 Gio |

**Ces deux VM ont été créées le 12 novembre 2026**, conformément à ce tableau. Les tailles retenues étaient des budgets de départ pour un petit laboratoire, pas des exigences officielles ni une capacité mesurée ; elles sont à réévaluer après les premières mesures de charge.

Les VMID, noms et IP sont désormais **affectés et contrôlés**. Les deux VMID ont été vérifiés libres avant création, et les deux adresses, hors du pool DHCP `10.2.101.11–10.2.101.150`, répondent depuis le VLAN 700. L'ancien projet de VM 707 n'est plus nécessaire à cette architecture.

Paramètres réseau effectivement appliqués : pont `vmbr2`, VLAN 700, passerelle `10.2.101.1`, DNS AD `10.2.101.10`, suffixe `ad.jcorp`, masque `/24`. Distribution retenue : **Debian 13 trixie**, déployée depuis l'image cloud officielle et configurée par cloud-init. Stockage retenu : **`Raid5-VMs`**, celui des VM JCorp existantes. Le détail des options matérielles, les écarts avec le plan initial et la recette figurent dans la [procédure de création](VM%20Linux/Creation-des-VM-Linux.md).

### Compromis et optimisation

- Les contrôleurs de domaine gardent leurs rôles AD/DNS/DHCP ; GLPI sera installé sur la VM Linux de services.
- La supervision reste séparée de Dokploy : l'arrêt de la VM AP 2 peut être observé depuis la VM AP 1.
- L'arrêt de la VM AP 1 coupe simultanément GLPI et la supervision ; ce compromis est accepté pour le laboratoire.
- La VM Debian 702 reste un poste utilisateur. Les postes clients Windows et Debian peuvent être arrêtés hors des tests et démonstrations.
- Dimensionner la rétention Prometheus selon l'espace réellement disponible et observer CPU, RAM et disque avant d'augmenter ou de réduire les allocations.
- TrueNAS conserve son rôle de stockage. Aucune modification des VM existantes n'est réalisée par cette décision documentaire.

## 3. Décisions à prendre avant installation

- [x] Vérifier la mémoire, les CPU et le stockage réellement disponibles. *Relevés le 12 novembre 2026 : 64 cœurs, 503 Gio de RAM dont 303 disponibles, 3,9 Tio libres sur `Raid5-VMs`. Relevé et non audit : l'hôte est partagé avec la promotion et sa mémoire allouée dépasse déjà sa mémoire physique, ce qui n'est pas de mon ressort.*
- [x] Vérifier puis affecter les deux VMID, noms et IP. *705 `JCORP-SRV01` `10.2.101.153`, 706 `JCORP-APP01` `10.2.101.154`.*
- [x] Choisir les versions Linux et applicatives compatibles ; les consigner. *Debian 13 trixie sur les deux VM. Côté applicatif, GLPI 11 exige PHP 8.2 minimum et MariaDB 10.6 minimum : Debian 13 livre PHP 8.4 et MariaDB 11, la pile est donc compatible. Grafana 13.3.1 et Prometheus 2.53.3 relevés le 19 novembre 2026 ; Docker 29.10.1 et Dokploy v0.31.4 relevés le 26 novembre 2026.*
- [x] Définir les URL internes : `glpi.ad.jcorp`, `grafana.ad.jcorp`, `dokploy.ad.jcorp` et `checkpoint.ad.jcorp`. *`checkpoint.ad.jcorp` créée le 26 novembre 2026, les trois autres le 4 décembre 2026, toutes en HTTPS.*
- [x] Définir le contexte du site : démonstration interne ou publication Internet autorisée. *Démonstration interne au laboratoire, aucune publication sur Internet.*
- [x] Choisir le certificat : autorité de laboratoire approuvée par les clients pour les noms internes, ou domaine public maîtrisé et méthode de validation adaptée. Un nom `.jcorp` interne ne recevra pas un certificat public classique. *Autorité de laboratoire « JCorp Root CA », le 4 décembre 2026 ([HTTPS interne](HTTPS/HTTPS-interne.md)).*
- [x] Choisir le nom du site et la technologie du site et de sa base. *Checkpoint, Next.js et PostgreSQL, déployés par Dokploy avec un serveur Minecraft de démonstration ; Pelican écarté (voir [AP 2](../AP%202/README.md#choix-techniques-du-19-novembre-2026)).*

## 4. Supervision entre les deux AP

En AP 1, Prometheus collecte les métriques des machines pilotes ; Grafana les affiche et porte les alertes retenues. En AP 2, la même supervision est étendue au serveur Dokploy et à ses conteneurs, avec un contrôle HTTP du site.

Le tableau Dokploy reste utile à l'exploitation des applications et peut aussi proposer des notifications. Grafana apporte ici une vue commune à l'infrastructure et aux applications. Réalisé le 3 décembre 2026 : la VM `JCORP-APP01`, ses conteneurs, le site (sonde HTTPS) et les serveurs de jeu sont dans le tableau JCorp de Grafana ([étape 15](../AP%202/Deploiement-Checkpoint.md)).

## 5. Méthode documentaire

Chaque procédure distingue **prévu**, **réalisé** et **vérifié**. Elle conserve les versions, paramètres effectivement appliqués, étapes, résultat attendu, résultat observé, incidents et corrections.

Les captures sont ajoutées après les actions, avec une légende décrivant ce qu'elles prouvent. Les dossiers images contiennent uniquement des captures réelles, avec leur guide. Les secrets et jetons ne sont pas conservés dans les procédures ou captures.

Les critères de recette de l'AP 2 figurent dans son [plan de validation](../AP%202/Plan-de-validation.md).
