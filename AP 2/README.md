# AP 2 — Hébergement d'un site avec Docker et Dokploy

**Statut au 5 décembre 2026 : AP 2 terminée, les 15 tests du [plan de validation](Plan-de-validation.md) sont réussis.** Le site Checkpoint est en ligne à `https://checkpoint.ad.jcorp` (autorité interne JCorp, cadenas vérifié sur les postes Windows et Debian), déployé automatiquement par Dokploy à chaque commit ; paiement simulé et pages légales conformes ; un achat crée un vrai serveur de jeu Docker, piloté depuis le panel de l'espace client, et un client Minecraft s'y connecte ; le site et les serveurs de jeu sont supervisés dans Grafana, avec une alerte Discord testée. **Les offres VPS et bots Discord sont encore en développement** (voir les limites).

## Objectif

JCorp est une entreprise fictive d'hébergement de serveurs de jeux. Sa marque grand public s'appelle **Checkpoint**. L'AP 2 déploie et exploite, sur une VM Linux dédiée et avec Dokploy :

- le **site Checkpoint** : catalogue de serveurs de jeux, de VPS et d'hébergement de bots, fiches avec configurateur, demande simulée, avec sa base de données ;
- un **serveur de jeu Minecraft** de démonstration, le produit vendu sur le site, auquel un joueur se connecte réellement.

La supervision créée en AP 1 a été étendue à cette plateforme le 3 décembre 2026.

Le site de [Nexus Games](https://nexus-games.com/) sert de référence fonctionnelle pour le catalogue et la présentation des offres. Le projet utilisera son propre nom, ses textes et ses visuels. Il s'agit d'une démonstration pédagogique : les commandes sont simulées.

La VM AP 2 fait partie d'une architecture de **deux VM**, créées le 12 novembre 2026 : la VM **706 `JCORP-APP01`**, `10.2.101.154/24`, **4 vCPU et 60 Gio disque**, 4 Gio RAM à la création puis **10 Gio depuis le 3 décembre 2026** pour faire tourner les serveurs de jeu. GLPI et la supervision partagent l'autre VM, la 705, côté AP 1. Le déroulé de création, les écarts et la recette figurent dans la [procédure dédiée](../Infrastructure/VM%20Linux/Creation-des-VM-Linux.md).

## Livrables

| Document | Contenu |
| --- | --- |
| [Feuille de route](../Infrastructure/Feuille-de-route.md) | Ordre, ressources proposées, décisions et prérequis |
| [Déploiement de Checkpoint](Deploiement-Checkpoint.md) | Projet, base, dépôt, application, nom DNS, liaison à la base, déploiement automatique et contenu de la v1.0 |
| [Dokploy](../Infrastructure/Dokploy/Dokploy.md) | Docker et Dokploy installés le 26 novembre 2026 |
| [Site d'hébergement de jeux](Site-hebergement-jeux.md) | Cahier des charges, offres retenues et décisions prises |
| [Plan de validation](Plan-de-validation.md) | Tests T01 à T15, preuves et résultats : tous réussis |
| [HTTPS interne](../Infrastructure/HTTPS/HTTPS-interne.md) | Autorité JCorp Root CA, certificats, confiance des postes Windows et Debian |
| [À savoir expliquer](A-savoir-expliquer.md) | Fiche courte pour l'oral |
| [Supervision](../Infrastructure/Supervision/Grafana-Prometheus.md) | Extension Grafana/Prometheus aux applications |

## Travaux réalisés

- [x] Préparer une VM Linux dédiée. *VM 706 `JCORP-APP01`, Debian 13, créée et contrôlée le 12 novembre 2026.*
- [x] Installer Docker et Dokploy sur cette VM. *Docker 29.10.1 depuis le dépôt officiel, Dokploy v0.31.4, compte administrateur créé le 26 novembre 2026.*
- [x] Arrêter le nom, les technologies et le périmètre. *Checkpoint, Next.js et PostgreSQL, Dokploy seul, serveur Minecraft de démonstration, le 19 novembre 2026.*
- [x] Créer le site et son dépôt source. *[g0shtj0sh/checkpoint](https://github.com/g0shtj0sh/checkpoint), Next.js 16.4.6.*
- [x] Déployer le site et la base avec stockage persistant. *PostgreSQL 18 sans port publié, site relié par `DATABASE_URL`, le 26 novembre 2026.*
- [x] Configurer DNS, accès HTTP/HTTPS et certificat adapté. *`https://checkpoint.ad.jcorp` avec l'autorité interne JCorp Root CA, le 4 décembre 2026 ([HTTPS interne](../Infrastructure/HTTPS/HTTPS-interne.md)).*
- [x] Tester le catalogue, les offres et le formulaire. *T04, T05 et T06 réussis le 27 novembre 2026.*
- [x] Ajouter le paiement simulé, les pages légales, l'espace client et son panel de serveur. *Le 27 novembre 2026.*
- [x] Créer de vrais serveurs de jeu depuis le site. *Provisionneur Docker, quatre jeux, serveur Minecraft en ligne le 3 décembre 2026.*
- [x] Alerter sur Discord quand le site tombe. *Test T12 le 4 décembre 2026.*
- [x] Se connecter au serveur depuis un client Minecraft. *Test T14 le 4 décembre 2026.*
- [x] Déployer une mise à jour depuis GitHub. *Automatique à chaque commit ; T07 et T08 réussis le 27 novembre 2026.*
- [x] Consulter les logs et revenir à une version applicative précédente. *T09 et T10 réussis le 27 novembre 2026.*
- [x] Superviser l'hôte, les conteneurs et la disponibilité HTTP dans Grafana. *VM, site et serveurs de jeu dans le tableau JCorp, le 3 décembre 2026.*
- [x] Compléter les captures, incidents et résultats réels. *58 captures réelles, numérotées de 01 à 69 ([liste](images/README.md)), incidents et corrections dans le [déploiement](Deploiement-Checkpoint.md).*

Pour l'oral : [ce que je dois savoir expliquer](A-savoir-expliquer.md) (Dokploy, provisionneur, questions du jury).

## Limites retenues

Le 27 novembre 2026, les noms de domaine et le VPS Pterodactyl ont été retirés de l'offre : le second faisait doublon avec les serveurs de jeux, les premiers sortaient du métier d'hébergeur de jeux.

Le site n'effectue aucun paiement réel. En revanche, chaque achat d'un serveur de jeu crée un vrai conteneur Docker, piloté par le panel de l'espace client ; le panel est développé dans le site, sans Pterodactyl.

Les offres **VPS (Linux et Windows) et hébergement de bots Discord** sont **en développement** : la commande et le paiement simulé fonctionnent, mais aucun serveur n'est créé automatiquement (livraison manuelle, affichée comme telle), et l'affichage de leurs factures dans l'espace client, corrigé le 4 décembre 2026, n'a pas encore été vérifié par une vraie commande. Elles sortent du périmètre de la recette T01 à T15, qui porte sur le site et les serveurs de jeu.

Le site reste interne au laboratoire : nom `checkpoint.ad.jcorp` dans le DNS de l'AD et certificat signé par l'autorité interne JCorp ; aucune publication sur Internet. Le chantier global de sauvegarde/restauration et la segmentation complète ne sont pas ajoutés au périmètre.

## Choix techniques du 19 novembre 2026

### Nom : Checkpoint

Le *checkpoint* est le point où un jeu sauvegarde la progression du joueur. Pour un hébergeur, le nom promet que les serveurs et les mondes de ses clients sont protégés. Il reste compréhensible par un public non joueur. Respawn Hosting et Spawnpoint ont été envisagés ; Respawn est aussi le nom d'un studio connu, ce qui pouvait prêter à confusion.

### Plateforme de déploiement : Dokploy

| Plateforme | Points forts | Limites | Décision |
| --- | --- | --- | --- |
| **Dokploy** | Interface moderne, déploiement depuis GitHub, Docker Compose, retour arrière, bases gérées, notifications Discord, métriques par conteneur | Version 0.x ; une partie du code est sous licence *source-available*, libre en test, soumise à licence commerciale en production | **Retenu** |
| Coolify | Fonctions les plus étendues, entièrement Apache 2.0 | Interface plus chargée, besoins équivalents (2 Go de RAM) | Alternative crédible |
| CapRover | Ancien (2017), stable, le plus léger (1 Go de RAM) | Interface datée, Docker Compose partiellement pris en charge | Écarté |
| Portainer | Gestion de conteneurs | Pas de déploiement depuis Git | Hors sujet |

Dokploy demande 2 Go de RAM et 30 Go de disque ; la VM 706 en dispose de 4 et 60. La limite de licence ne concerne pas une démonstration pédagogique, mais elle est notée : en production réelle, Coolify serait l'équivalent entièrement libre.

### Serveur de jeu : Dokploy plutôt que Pelican

Les hébergeurs de jeux utilisent généralement un panel dédié comme **Pelican**, successeur open source de Pterodactyl, qui sépare le panel des nœuds de jeu. Je ne le retiens pas : il ajoute une plateforme et une VM à exploiter, alors que Dokploy sait déjà déployer n'importe quel conteneur. Le serveur Minecraft devait être déployé dans Dokploy par un fichier Docker Compose basé sur l'image communautaire `itzg/minecraft-server`.

**Réalisé autrement (3 décembre 2026) :** chaque achat crée son propre serveur, ce qu'un Compose fixe ne permet pas. Un petit service, le **provisionneur**, lit les commandes dans la base et crée lui-même les conteneurs Docker (toujours avec `itzg/minecraft-server` pour Minecraft). Le site ne touche jamais Docker. Détail : [étape 14 du déploiement](Deploiement-Checkpoint.md).

Deux contraintes sont identifiées :

- **Port du jeu.** Le proxy Traefik de Dokploy route le trafic HTTP/HTTPS. Minecraft utilise un protocole propre sur TCP 25565, qui sera publié directement par le fichier Compose.
- **Mémoire.** Dokploy, le site, PostgreSQL et Minecraft sur 4 Go de RAM sera juste. Le passage à 6 Go prévu par la feuille de route sera décidé sur mesure, à partir des graphiques Grafana. *Le 3 décembre 2026, la VM est passée à 10 Gio pour faire tourner plusieurs serveurs de jeu.*

### Site : Next.js et PostgreSQL

Next.js produit un site moderne, rendu côté serveur, dans un seul conteneur ; c'est d'ailleurs la technologie du site de référence. PostgreSQL est proposé comme base gérée par Dokploy, avec sauvegarde planifiable.

[Projet JCorp](../README.md) · [AP 1](../AP%201/README.md)
