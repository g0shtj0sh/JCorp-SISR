# AP 2 — Plan de validation et preuves

**T01 et T02 réussis le 26 novembre 2026 ; T04 à T10 réussis le 27 novembre 2026 (détail ci-dessous) ; T11, T13 et T15 réussis le 3 décembre 2026 ; T03, T12 et T14 réussis le 4 décembre 2026 : les 15 tests sont réussis.**

Avant la recette, consigner les versions Linux, Docker, Dokploy, application et base, le commit testé, l'URL, la date et l'opérateur.

| ID | Contrôle | Résultat attendu | État |
| --- | --- | --- | --- |
| T01 | Déployer depuis le dépôt source | Déploiement réussi, services sains | **Réussi le 26/11/2026** : commit `4882a99`, après l'incident Node 18 ([procédure](Deploiement-Checkpoint.md#étape-6--application-dans-dokploy)) |
| T02 | Ouvrir le site depuis le client | Nom DNS résolu et page accessible | **Réussi le 26/11/2026** : `http://checkpoint.ad.jcorp` depuis la VM 701 |
| T03 | Vérifier HTTPS | Certificat valide et approuvé dans le contexte retenu | **Réussi le 04/12/2026** sur les serveurs et les deux DC : autorité interne « JCorp Root CA » publiée dans l'AD, `https://checkpoint.ad.jcorp` (et dokploy, glpi, grafana) accepté sans erreur par `Invoke-WebRequest` sur DC01 et DC02, `http://` redirigé ; sur le **poste 701** (Edge), cadenas affiché sans avertissement après l'ajout de la GPO `JCORP-Racine-CA` et un redémarrage, capture `images/67-t03-site-https-poste701.png` ; sur le **poste Debian 702** (Firefox), cadenas sans avertissement le 05/12/2026 après installation de la racine dans le système et dans Firefox, captures 68 (avant) et 69 (après) ([procédure](../Infrastructure/HTTPS/HTTPS-interne.md)) |
| T04 | Consulter le catalogue et une offre | Contenu issu de la base, données cohérentes | **Réussi le 27/11/2026** : 19 jeux, 2 VPS, 1 bot en base ; prix identiques sur le site |
| T05 | Envoyer une demande simulée valide | Confirmation et enregistrement en base | **Réussi le 27/11/2026** : référence `CP-B0E995A7`, ligne présente en base |
| T06 | Envoyer un formulaire incomplet | Erreurs compréhensibles, absence d'enregistrement invalide | **Réussi le 27/11/2026** : deux erreurs sous leurs champs, aucune ligne ajoutée |
| T07 | Redéployer l'application | Offres et demande précédente conservées | **Réussi le 27/11/2026** : demande et catalogue intacts après redéploiement |
| T08 | Déployer une modification visuelle depuis GitHub | Nouveau commit identifié et modification visible | **Réussi le 27/11/2026** : commit `b501bd0`, version 1.1.0 en ligne en 2 min 42 s |
| T09 | Consulter les journaux | Requête ou démarrage identifiable, aucun secret visible | **Réussi le 27/11/2026** : démarrage de la 1.1.0 lisible, 0 ligne sensible sur 48 h |
| T10 | Rétablir la version précédente | Ancien rendu retrouvé, site et base toujours fonctionnels | **Réussi le 27/11/2026** : `git revert`, version 1.0.0 en ligne, données intactes |
| T11 | Consulter Grafana | Mesures hôte/conteneurs et contrôle HTTP présents | **Réussi le 03/12/2026** : VM `JCORP-APP01`, contrôle HTTP du site et une section par serveur de jeu dans le tableau JCorp ; conteneurs de Dokploy non suivis un par un |
| T12 | Simuler l'arrêt du site | Alerte après la durée configurée puis résolution après relance | **Réussi le 04/12/2026** ([détail](#test-t12-du-4-décembre-2026)) : site arrêté à 18:50:00, alerte envoyée par Grafana à 18:51:39, site relancé à 18:52:27, résolution envoyée à 18:52:39 ; les deux messages sont bien arrivés dans le salon Discord ([alerte](images/64-t12-discord-alerte.png), [résolution](images/65-t12-discord-resolue.png)) → **Réussi** |
| T13 | Déployer le serveur Minecraft dans Dokploy | Conteneur sain, port 25565 joignable | **Réussi le 03/12/2026**, par le provisionneur plutôt que Dokploy : conteneur `cp-mc-f6898d` sain, port 25565 joignable depuis le poste ; rejoué de bout en bout le même jour avec `mc-582d39` (en ligne en 64 s, protocole Minecraft vérifié) |
| T14 | Se connecter au serveur depuis un client Minecraft | Connexion réussie au monde de démonstration | **Réussi le 04/12/2026** : mon client Minecraft 26.3 (compte `_j0shID_`) rejoint le serveur `mc-a07e0a` sur `checkpoint.ad.jcorp:25565` ; la console du panel affiche `_j0shID_ joined the game` et le compteur passe à 1/20 ([capture](images/66-t14-client-minecraft.png)). Juste avant, un plantage en boucle a été trouvé et corrigé ([incident](Deploiement-Checkpoint.md#incident--serveur-minecraft-qui-plante-en-boucle-après-un-changement-de-logiciel)) |
| T15 | Observer la mémoire de la VM avec le jeu actif | Marge suffisante ou passage à 6 Go justifié par les mesures | **Fait le 03/12/2026** : 2,5 Gio libres seulement avant tout serveur, VM passée à 10 Gio ; un serveur Minecraft utilise 1,9 Gio |

T12 porte sur le site de démonstration, pas sur les services AD/DNS/DHCP. T10 utilise une modification compatible avec la base et ne prétend pas tester une restauration de données.


## Hors recette : offres en développement

Les tests T01 à T15 portent sur le site et les serveurs de jeu. Les offres **VPS et bots Discord** ne sont pas couvertes : elles sont **en développement** : la commande et le paiement simulé fonctionnent, mais aucun serveur n'est créé automatiquement (livraison manuelle, affichée comme telle), et l'affichage de leurs factures dans l'espace client, corrigé le 4 décembre 2026, n'a pas encore été vérifié par une vraie commande.

| Vérification restante | Résultat attendu | Statut |
| --- | --- | --- |
| Commander un VPS depuis le site | Commande enregistrée, facture visible dans l'espace client | À faire |
| Commander un hébergement de bot Discord | Commande enregistrée, facture visible dans l'espace client | À faire |
| Livraison automatique d'un VPS ou d'un bot | Machine ou conteneur créé sans intervention | Non développé |

## Test T12 du 4 décembre 2026

**But :** prouver que si le site tombe, l'exploitant est prévenu sans avoir à regarder Grafana.

**Règle ajoutée** dans [`jcorp-alertes.yaml`](../Infrastructure/Supervision/alerting/jcorp-alertes.yaml) (groupe `checkpoint`) : « Site Checkpoint injoignable », déclenchée quand `probe_success{job="checkpoint-site"}` vaut 0 pendant 1 minute (la sonde HTTP du Blackbox Exporter ne reçoit plus de réponse correcte). Elle part sur le point de contact `Discord JCorp`, comme les alertes de l'AP 1. Sans donnée (sonde elle-même en panne), elle se déclenche aussi.

**Déroulé :**

```bash
# sur JCORP-APP01 : 0 copie du site = site arrêté, comme une panne
docker service scale checkpoint-checkpointsite-g57dks=0
# ... attente de l'alerte ...
docker service scale checkpoint-checkpointsite-g57dks=1
```

| Heure | Événement | Preuve |
| --- | --- | --- |
| 18:50:00 | site arrêté ; Traefik répond 502 | sortie de `curl` |
| 18:51:39 | alerte envoyée (1 min d'attente + cycle d'évaluation d'1 min) | journal Grafana : `rule_uid=jcorp-site-checkpoint … Sending alerts` |
| 18:52:27 | site relancé ; 200 huit secondes plus tard | sortie de `curl` |
| 18:52:39 | résolution envoyée | même ligne de journal, 2e envoi |

Aucune erreur d'envoi vers Discord dans le journal de Grafana, et j'ai vérifié la réception dans le salon : message `Firing` reçu à 18:52 (heure de Discord) puis `Resolved` juste après.

![Alerte « Site Checkpoint injoignable » reçue sur Discord](images/64-t12-discord-alerte.png)

![Résolution de l'alerte reçue sur Discord](images/65-t12-discord-resolue.png)

**Résultat : T12 réussi.**

## Recette du 27 novembre 2026 (T04 à T10)

| Contexte | Valeur |
| --- | --- |
| Date et opérateur | 27 novembre 2026, de 14 h 08 à 14 h 28, Joshua Fernandes, avec Claude Code |
| Système et plateforme | Debian 13.8, Docker 29.10.1, Dokploy v0.31.4 |
| Application et base | Next.js 16.4.6 sur Node 22, PostgreSQL 18.7 |
| Commit au départ | `df01f26`, version 1.0.0 |
| URL | `http://checkpoint.ad.jcorp` |

Les pages sont ouvertes par un navigateur Edge sans interface piloté par script depuis le poste d'administration, qui résout `checkpoint.ad.jcorp` par la règle NRPT ; les requêtes en base passent par `psql` dans le conteneur PostgreSQL, en SSH sur `JCORP-APP01`.

### T04 — Catalogue issu de la base

```sql
SELECT categorie, count(*) FROM produits GROUP BY categorie;
SELECT slug, nom, prix_appel, bientot FROM produits WHERE slug IN ('minecraft','rust','gta-6','vps-linux');
```

**Résultat observé :** `bot 1`, `jeu 19`, `vps 2` ; Minecraft `699`, Rust `1599`, VPS Linux `599` (prix en centimes), GTA 6 sans prix et `bientot = t`. Le site affiche les mêmes valeurs : Minecraft à 6,99 €, Rust à 15,99 €, VPS à partir de 5,99 €, 19 cartes de jeux.

![Catalogue lu en base](images/27-t04-catalogue-depuis-la-base.png)

![Fiche Minecraft](images/28-t04-fiche-minecraft.png)

### T05 — Demande simulée valide

Depuis la fiche Minecraft, le bouton de commande ouvre `/commander` avec la configuration choisie (8 Go, 40 Go, Paris, sans sauvegarde, au mois). Je remplis un nom et une adresse fictifs, `recette.t05@checkpoint.example`, puis j'envoie.

![Formulaire rempli](images/29-t05-formulaire-rempli.png)

**Résultat observé :** la page de confirmation affiche la référence **`CP-B0E995A7`** et rappelle qu'aucun serveur n'est créé ni facturé. En base :

```text
reference     | CP-B0E995A7
produit       | jeu-minecraft
configuration | {"duree": "mensuel", "palier": "8", "stockage": "40 Go", "sauvegarde": "Sans", "emplacement": "Europe (Paris)"}
total_mensuel | 1299
```

Le total, 12,99 €, est recalculé par le serveur à partir du catalogue : il ne vient pas de la page.

![Confirmation de la demande](images/30-t05-confirmation.png)

### T06 — Formulaire incomplet

J'envoie un nom d'une lettre et une adresse sans `@`.

**Résultat observé :** la page reste sur le formulaire ; chaque champ est marqué invalide (`aria-invalid="true"`) avec son message dessous : *Écrivez le nom sous lequel enregistrer la demande, de 2 à 80 caractères.* et *Écrivez une adresse e-mail avec un @, comme nom@exemple.fr.* La base compte toujours **1** demande. La validation est faite sur le serveur : un navigateur modifié ne la contourne pas.

![Erreurs du formulaire](images/31-t06-erreurs-formulaire.png)

### T08 — Modification visible déployée depuis GitHub

Je passe la version de 1.0.0 à 1.1.0 ; elle s'affiche en pied de page.

```powershell
npm version 1.1.0 --no-git-tag-version
git commit -am "Version 1.1.0"
git push
```

**Résultat observé :** commit `b501bd0` poussé à 14 h 10 min 34 s ; le journal du déploiement automatique indique *Nouveau commit b501bd0… déploiement demandé* à 14 h 10 min 58 s, puis *Réponse de Dokploy : HTTP 200* ; la version 1.1.0 est en ligne à **14 h 13 min 16 s**, soit 2 min 42 s après l'envoi.

![Version 1.1.0 en ligne](images/32-t08-version-1-1-0-en-ligne.png)

### T07 — Données conservées après redéploiement

Le déploiement de T08 a remplacé le conteneur du site. Juste après :

```text
 reference   | produit       | total_mensuel
 CP-B0E995A7 | jeu-minecraft |          1299
 bot 1 · jeu 19 · vps 2
```

**Résultat observé :** la demande de T05 et le catalogue sont intacts : la base vit dans son propre service avec un volume persistant, indépendant du conteneur du site.

### T09 — Journaux

```bash
sudo docker service logs --timestamps --since 10m checkpoint-checkpointsite-g57dks
sudo docker service logs --since 48h checkpoint-checkpointsite-g57dks | grep -ciE "postgres(ql)?://|password|DATABASE_URL="
```

**Résultat observé :** le démarrage est identifiable : `> checkpoint@1.1.0 start`, `▲ Next.js 16.4.6`, `✓ Ready in 379ms`. La recherche de secrets renvoie **0** ligne sur 48 heures. Deux lignes inquiétantes en apparence sont normales : `npm error signal SIGTERM` est l'arrêt de l'ancien conteneur une fois le nouveau prêt, et une tâche marquée *Failed* avec *No such container* est un nettoyage de Docker Swarm après un déploiement, sans effet sur le service. Next.js ne journalise pas chaque requête en production ; le démarrage suffit à identifier la version en service.

### T10 — Retour à la version précédente

```powershell
git revert --no-commit b501bd0
git commit -m "Revenir à la version 1.0.0 (test T10 de retour arrière)"
git push
```

**Résultat observé :** commit `da9aa70` poussé à 14 h 21 min 14 s, version **1.0.0** de nouveau en ligne à 14 h 24 min 02 s ; la fiche Rust répond, la demande `CP-B0E995A7` et les 22 produits sont toujours en base. La version 1.1.0 a ensuite été réappliquée par le commit `c47f73e`, en ligne à 14 h 27 min 59 s.

![Retour à la version 1.0.0](images/33-t10-retour-version-1-0-0.png)

**Écart assumé :** le retour arrière passe par Git plutôt que par le bouton *Rollback* de Dokploy. Il est tracé dans l'historique du dépôt et suit le même chemin que toute mise en ligne ; le déploiement automatique republierait d'ailleurs le dernier commit de `main` après un retour fait seulement dans Dokploy.

### Incident — Retour arrière mal saisi

**Symptôme :** la première tentative de T10 n'a rien annulé et `git push` a été refusé (*non-fast-forward*).

**Cause :** `git revert` n'accepte pas l'option `-q` ; la commande a échoué, et la commande suivante, `git commit --amend`, a renommé localement le commit de la version 1.1.0 au lieu d'en créer un nouveau. Le dépôt GitHub et le site n'ont pas été touchés.

**Correction :** vérification que le contenu local était identique à celui de GitHub (même arbre `27cda2d`), retour de la branche locale sur `origin/main`, puis `git revert --no-commit` suivi d'un commit normal.

**Leçon :** enchaîner des commandes Git sans contrôler le résultat de chacune peut transformer une erreur sans gravité en réécriture d'historique ; `--amend` ne se lance qu'en connaissant le commit qu'il modifie.

## Contrôles complémentaires du 27 novembre 2026

| Contrôle | Résultat observé |
| --- | --- |
| Parcours de toutes les pages par leurs liens | 70 pages, toutes en `200`, espace client compris |
| Liens « Commander » des 19 offres et des formules | 29 liens, chacun ouvre un récapitulatif avec son prix |
| Commande sans les deux cases | Refusée, un message sous chaque case |
| Commande complète et paiement | Commande `CP-CECDBD76` à l'état `payee`, Google Pay, facture `F-2026-29F8A1`, CGV et exécution immédiate horodatées |
| Retour sur le paiement d'une commande payée | « Commande déjà payée » |
| Référence de commande inventée | « Commande introuvable » |
| Appels à des services tiers | Plus aucun appel à Google Fonts |
| Ticket de support | T-1188 ouvert, complété, résolu puis rouvert ; trois messages et trois lignes d'état en base |

## Résultat à renseigner pour chaque test

- Date, opérateur et versions/commit.
- Étapes exactes et résultat observé.
- Réussite, échec ou blocage, avec référence de capture.
- Incident éventuel, correction puis nouveau résultat.

## Captures à conserver

| Nom proposé | Preuve |
| --- | --- |
| 01-dokploy-projet.png | Projet et services |
| 02-deploiement-reussi.png | Statut du déploiement et version |
| 03-site-https.png | Page et URL HTTPS |
| 04-catalogue-offre.png | Offre fonctionnelle : produite sous `27` et `28` |
| 05-demande-simulee.png | Confirmation du formulaire |
| 06-donnees-persistantes.png | Données de test après redéploiement |
| 07-mise-a-jour.png | Nouvelle version visible |
| 08-logs.png | Journaux utiles |
| 09-retour-version.png | Version rétablie |
| 10-supervision.png | Métriques et disponibilité |
| 11-alerte.png | Alerte déclenchée |
| 12-alerte-resolue.png | Retour à la normale |

Les preuves applicatives sont dans [images](images/README.md). Les paramètres Dokploy et de supervision restent documentés dans leurs dossiers techniques respectifs. Ne joindre des liens d'images dans les procédures qu'une fois les fichiers réellement présents.

[Retour AP 2](README.md)
