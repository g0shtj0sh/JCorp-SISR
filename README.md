# JCorp — Infrastructure et hébergement

Je documente l'infrastructure JCorp réalisée sur Proxmox et son évolution au fil de deux ateliers professionnels. Le [dossier RedOne](https://docs.google.com/document/d/13dC98HuGbrRNXuTOotnaGaNbwyVlJhWZ/edit) sert de référence au contexte d'entreprise ; le périmètre technique retenu reste volontairement simple.

| Partie | Objectif | État au 5 décembre 2026 |
| --- | --- | --- |
| [Infrastructure commune](Infrastructure/README.md) | Réseau, AD, DNS, DHCP, GPO, postes, NAS et HTTPS interne | **Terminée** : deux contrôleurs de domaine (réplication et panne de DC01 testées), deux VM Linux de services, autorité de certification JCorp approuvée par les postes Windows et Debian |
| [AP 1](AP%201/README.md) | Administrer le parc, gérer le support avec GLPI et superviser avec Grafana/Prometheus | Socle réalisé, **GLPI et supervision terminés** (inventaire, ticket, tableau de bord et alerte testée) |
| [AP 2](AP%202/README.md) | Déployer avec Dokploy un site de présentation d'offres de serveurs de jeux et sa base | **Terminée** : site Checkpoint en ligne à `https://checkpoint.ad.jcorp`, déployé automatiquement par Dokploy ; un achat crée un vrai serveur de jeu Docker, piloté depuis le panel ; supervision et alerte Discord du site testées ; **les 15 tests du plan de validation sont réussis** ; offres VPS et bots Discord encore en développement |

## Accès pour la démonstration

**Mot de passe commun à toute l'AP : `JCorp-123`.**

Dans le cadre de l'atelier, un seul mot de passe est utilisé pour les comptes de connexion de l'infrastructure, afin que l'enseignant et le jury puissent naviguer d'un service à l'autre sans liste d'identifiants. Il est volontairement publié ici : l'infrastructure tourne sur le réseau de laboratoire `10.2.101.0/24` et n'est pas joignable depuis Internet. Les procédures continuent de ne montrer aucun mot de passe dans les commandes ni sur les captures.

**Écart assumé, à ne pas reproduire en entreprise.** Dans une vraie entreprise, ce choix serait une faute de sécurité : une seule fuite donnerait accès à tout, et le mot de passe serait connu de toute personne lisant ce dépôt public. On appliquerait au contraire :

- un mot de passe **différent pour chaque service et chaque compte**, jamais publié ;
- une **politique de complexité** : 12 caractères minimum (14 pour les comptes d'administration), avec majuscules, minuscules, chiffres et symboles, sans mot du dictionnaire ni nom de l'entreprise ;
- un **gestionnaire de mots de passe** d'équipe (par exemple Bitwarden ou KeePass) pour les stocker et les partager ;
- l'**authentification à plusieurs facteurs** sur les comptes d'administration et les accès distants ;
- le **renouvellement** des mots de passe après le départ d'un administrateur ou un incident, et le verrouillage du compte après plusieurs échecs ;
- des **comptes nominatifs** plutôt que partagés, pour savoir qui a fait quoi.

## État du socle

- [x] Domaine `ad.jcorp`, DNS, OU, comptes et groupes.
- [x] DHCP contrôlé et options corrigées.
- [x] Windows joint au domaine et lecteur Commun S: fonctionnel.
- [x] Second contrôleur `JCORP-DC02` réinstallé et promu le 4 décembre 2026 ; réplication testée dans les deux sens et panne de `JCORP-DC01` surmontée.
- [x] NAS TrueNAS joint au domaine, partage et permissions terminés.
- [x] Poste Debian joint au domaine ; identité AD contrôlée et connexion graphique validée.
- [x] HTTPS interne : autorité « JCorp Root CA », approuvée par les postes Windows (GPO) et Debian (système et Firefox).
- [x] VM 705 `JCORP-SRV01` et VM 706 `JCORP-APP01` créées sous Debian 13, adressées sur le VLAN 700 et contrôlées.

Les preuves et les limites des contrôles sont précisées dans chaque documentation technique.

## Programme retenu

L'AP 1 ajoute **GLPI** pour l'inventaire et le suivi d'un ticket — réalisé le 12 novembre 2026, avec une machine du parc inventoriée automatiquement et un incident traité de la création à la clôture — ainsi que **Grafana et Prometheus** pour les tableaux de bord et une alerte testée — réalisé le 19 novembre 2026, avec `JCORP-SRV01` et `JCORP-DC01` supervisés et une alerte déclenchée puis résolue lors d'une panne simulée. L'AP 2 ajoute **Dokploy**, un **site web avec une base de données**, un nom DNS et HTTPS, puis la supervision de ces nouveaux services par la plateforme de l'AP 1 — réalisé du 26 novembre au 5 décembre 2026, avec les 15 tests du [plan de validation](AP%202/Plan-de-validation.md) réussis.

Le site s'inspire du type de catalogue de [Nexus Games](https://nexus-games.com/) : offres de serveurs de jeux, caractéristiques et contact, avec une identité propre au projet. Le paiement est simulé. Un achat de serveur de jeu crée en revanche un vrai serveur Docker (Minecraft, Garry's Mod, Unturned, FiveM) ; les offres **VPS et bots Discord sont encore en développement** (livraison manuelle, vérification des factures à faire).

La segmentation complète et un chantier de sauvegarde/restauration de toute l'infrastructure restent exclus. Le retour à une version applicative précédente a en revanche été démontré en AP 2 (test T10).

Le déploiement retenu utilise **deux VM Linux** : une VM commune GLPI/MariaDB/Grafana/Prometheus (**2 vCPU, 4 Gio RAM, 40 Gio**) et une VM Dokploy/site/base (**4 vCPU, 60 Gio**, 4 Gio RAM à la création, **10 Gio depuis le 3 décembre 2026** pour les serveurs de jeu). Les contrôleurs AD conservent leurs rôles. Ces deux VM ont été créées le 12 novembre 2026 sous Debian 13 ; leur [procédure de création](Infrastructure/VM%20Linux/Creation-des-VM-Linux.md) détaille les commandes, les écarts avec le plan initial et la recette.

## Feuille de route et plages

La [feuille de route](Infrastructure/Feuille-de-route.md) donne l'ordre des étapes, les ressources, les décisions et les critères de validation. Ses huit étapes sont réalisées.

Mes plages attribuées sur Proxmox restent `10.2.101.0/24` à `10.2.120.0/24`, VLAN **700 à 799**, VMID **700 à 799**. Le réseau utilisé est actuellement `10.2.101.0/24`, VLAN **700**, pont `vmbr2`. Les informations techniques détaillées se trouvent dans l'[architecture](Infrastructure/Architecture-du-reseau.md).
