# Checkpoint — Déploiement avec Dokploy

**AP 2 — Terminé, mis à jour le 5 décembre 2026 : site Checkpoint en ligne à `https://checkpoint.ad.jcorp`, redéployé automatiquement à chaque commit ; un achat crée un vrai serveur de jeu Docker, joignable et pilotable depuis le panel de l'espace client (fichiers, sauvegardes, tâches, réglages, console pour chaque jeu) ; paiement simulé, pages légales conformes ; supervision et alerte Discord du site ; les 15 tests du [plan de validation](Plan-de-validation.md) sont réussis.**

Cette procédure suit le déploiement de **Checkpoint**, le site de JCorp, sur la plateforme Dokploy installée sur `JCORP-APP01` ([procédure d'installation](../Infrastructure/Dokploy/Dokploy.md)). Le contenu attendu du site est décrit dans le [cahier des charges](Site-hebergement-jeux.md) et la recette dans le [plan de validation](Plan-de-validation.md).

## Paramètres relevés

| Élément | Valeur |
| --- | --- |
| Projet Dokploy | `Checkpoint`, environnement unique `production` |
| Base | service `checkpoint-db`, PostgreSQL **18**, base et utilisateur `checkpoint`, nom interne `checkpoint-checkpointdb-aowmfw`, aucun port publié |
| Dépôt du site | [g0shtj0sh/checkpoint](https://github.com/g0shtj0sh/checkpoint), public, branche `main` |
| Application | service `checkpoint-site`, construit par Nixpacks, **Next.js 16.4.6** sur **Node 22.14.0** |
| Version déployée | commit `4882a99` |
| Adresse | `http://checkpoint.ad.jcorp`, enregistrement A vers `10.2.101.154` dans la zone `ad.jcorp` |
| Poste de développement | Windows, Node.js 24.20.0, Git 2.55.0 |
| Date et opérateur | 26 novembre 2026, Joshua Fernandes |

## Étape 1 — Projet et environnement

Dans Dokploy, un **projet** regroupe tous les services d'une application. J'ai créé le projet `Checkpoint` ; Dokploy y crée automatiquement l'environnement `production`.

![Projet Checkpoint, environnement production vide](../Infrastructure/Dokploy/images/04-projet-checkpoint-production.png)

**Écart assumé : un seul environnement.** Une entreprise ajouterait un environnement `staging` pour valider une version avant la production. Ici, il doublerait la mémoire consommée par le site et la base sur une VM de 4 Go qui doit aussi accueillir le serveur de jeu. Les mises à jour et le retour arrière prévus au plan de validation sont testés directement en production, sur des modifications sans effet sur la base.

## Étape 2 — Base PostgreSQL

La base est créée avant le site, qui aura besoin de ses paramètres de connexion. *Create Service* → *Database* → *PostgreSQL* :

| Champ | Valeur | Raison |
| --- | --- | --- |
| Name | `checkpoint-db` | nom affiché |
| Database Name / User | `checkpoint` | compte dédié au site plutôt que le super-utilisateur `postgres` |
| Password | généré par Dokploy | long et aléatoire ; il n'apparaît ni ici ni sur les captures |
| Docker image | `postgres:18` | version proposée par défaut, la plus récente, maintenue jusqu'en 2030 |
| External Port | vide | base joignable uniquement depuis le réseau Docker, jamais depuis le VLAN |

J'avais d'abord proposé `postgres:16`, la version qu'utilise Dokploy pour ses propres données. La 18 est préférable pour une nouvelle base : elle sera maintenue deux ans de plus, et c'est pour elle que Dokploy a réglé le chemin du volume de données, modifié dans cette version. Les deux bases sont indépendantes.

![Formulaire de création de la base](../Infrastructure/Dokploy/images/05-base-postgresql-formulaire.png)

![Base déployée, état vert](../Infrastructure/Dokploy/images/06-base-postgresql-creee.png)

**Résultat observé :** sur la VM, le service `checkpoint-checkpointdb-aowmfw` tourne en `postgres:18`, 1/1, **sans port publié**. Dokploy ajoute un suffixe aléatoire au nom interne : c'est ce nom complet que le site utilisera pour joindre la base.

## Étape 3 — Dépôt GitHub du site

Le code du site a son propre dépôt, séparé de la documentation. Il est **public** : Dokploy peut le cloner sans identifiants, et le code ne contiendra aucun secret, les paramètres de la base restant dans Dokploy. Il est créé avec un README pour disposer immédiatement d'un premier commit et de la branche `main`.

![Dépôt checkpoint créé](images/01-depot-github-checkpoint.png)

```powershell
cd "C:\Users\joshua.melgar\Desktop\Cours Pro\SISR\New AP JCorp"
git clone https://github.com/g0shtj0sh/checkpoint.git
cd checkpoint
Remove-Item README.md
```

![Clonage du dépôt sur le poste](images/02-clone-depot.png)

Le README est supprimé parce que l'outil de création de Next.js refuse un dossier non vide ; il en génère un nouveau.

## Étape 4 — Projet Next.js

### Incident — Exécution des scripts bloquée

**Symptôme :** `npx create-next-app@latest .` échoue : *l'exécution de scripts est désactivée sur ce système*.

![npx bloqué par la politique d'exécution](images/03-incident-politique-execution.png)

**Cause :** sous PowerShell, `npx` passe par un script `npx.ps1`, et la politique d'exécution du poste interdit les scripts `.ps1`.

**Correction :** appeler la version `npx.cmd` installée avec Node, que cette politique ne concerne pas. Aucun réglage de sécurité du poste n'est modifié.

**Leçon :** contourner une restriction en la levant n'est pas la seule option ; ici une alternative prévue par l'outil suffit.

```powershell
npx.cmd create-next-app@latest .
```

![Création du projet avec les choix recommandés](images/04-create-next-app.png)

![Projet créé, aucune vulnérabilité signalée](images/05-create-next-app-succes.png)

**Résultat observé :** Next.js **16.4.6**, avec TypeScript, Tailwind CSS, ESLint et l'App Router, choix recommandés par l'outil ; 358 paquets installés, aucune vulnérabilité. Le code est dans `app/` à la racine plutôt que dans `src/app/` : sans conséquence pour la suite.

```powershell
npm.cmd run dev
```

![Serveur de développement démarré](images/06-npm-run-dev.png)

![Page par défaut sur le poste](images/07-page-next-localhost.png)

La ligne *Network* du serveur de développement affiche une adresse `100.97.x.x`, sans rapport avec le VLAN du projet : elle n'est pas utilisée.

## Étape 5 — Premier envoi

```powershell
git status
git add -A
git commit -m "Créer le projet Next.js du site Checkpoint"
git push
```

![État du dépôt avant le commit](images/08-git-status.png)

![Commit ad862ff envoyé sur GitHub](images/09-premier-commit-push.png)

**Résultat observé :** commit `ad862ff`, 17 fichiers. Le dossier `node_modules` n'apparaît pas : le `.gitignore` fourni par Next.js l'exclut. Les avertissements *LF will be replaced by CRLF* concernent seulement les fins de ligne sous Windows.

Git avait signé ce commit avec une identité déduite du compte Windows, au domaine interne du poste. L'identité Git est désormais définie globalement avec l'adresse `noreply` fournie par GitHub, qui ne publie aucune adresse personnelle dans l'historique.

## Étape 6 — Application dans Dokploy

*Create Service* → *Application*, nom `checkpoint-site`, puis source **GitHub** : dépôt `checkpoint`, branche `main`, chemin `/`.

![Application créée](images/10-dokploy-application-creee.png)

![Source GitHub configurée](images/11-dokploy-provider-github.png)

**Limite :** le déclenchement *On Push* repose sur un appel de GitHub vers Dokploy. `10.2.101.154` est une adresse privée, injoignable depuis Internet : après un `git push`, le déploiement est lancé à la main par le bouton *Deploy*. *Limite levée le 26 novembre 2026 par le déploiement automatique de l'[étape 9](#étape-9--déploiement-automatique-depuis-github).*

### Incident — Build en Node 18

**Symptôme :** pendant `npm ci`, une série d'avertissements `EBADENGINE`, dont `next@16.4.6 required: { node: '>=20.9.0' }` avec `current: { node: 'v18.20.5' }` ; le build s'arrête ensuite sur `npm run build` et Nixpacks échoue.

![Avertissements : Node 18 utilisé](images/12-build-node18-avertissements.png)

![Échec du build](images/13-build-echec-node18.png)

**Cause :** le projet ne précisait aucune version de Node ; Nixpacks a pris sa version par défaut, trop ancienne pour Next.js 16.

**Correction :** déclarer la version dans le code, où elle est versionnée et lue par Nixpacks, plutôt que dans un réglage de Dokploy. Node 22 est une version maintenue à long terme, compatible avec Next.js 16.

```json
  "engines": {
    "node": "22.x"
  },
```

```powershell
node -e "console.log(require('./package.json').engines)"
git add package.json
git commit -m "Fixer la version de Node à 22 pour le build"
git push
```

![Fichier vérifié, correctif 4882a99 envoyé](images/14-correctif-node22-push.png)

Après un nouveau *Deploy* :

![Site et base en service](images/15-services-checkpoint-verts.png)

**Résultat observé :** le service `checkpoint-checkpointsite-g57dks` tourne, 1/1 ; dans le conteneur, `node --version` renvoie **v22.14.0** et Next.js 16.4.6 est prêt en 468 ms.

**Leçon :** une version d'exécution non précisée dépend de l'outil qui construit, et change sans prévenir. Elle doit être écrite dans le projet.

## Étape 7 — Nom DNS et routage

Le site tourne mais n'a pas d'adresse : Traefik, le proxy de Dokploy, aiguille les requêtes selon le nom demandé. Je crée le nom dans le DNS de l'AD, sur `JCORP-DC01` :

```powershell
Add-DnsServerResourceRecordA -ZoneName "ad.jcorp" -Name "checkpoint" -IPv4Address "10.2.101.154"
Resolve-DnsName checkpoint.ad.jcorp
```

![Enregistrement A créé](images/16-dns-enregistrement-checkpoint.png)

![Nom résolu en 10.2.101.154](images/17-dns-resolution-checkpoint.png)

Puis, dans l'onglet *Domains* de l'application :

| Champ | Valeur | Raison |
| --- | --- | --- |
| Host | `checkpoint.ad.jcorp` | nom reconnu par Traefik |
| Path | `/` | tout le site |
| Container Port | `3000` | port d'écoute de Next.js dans le conteneur |
| HTTPS | désactivé | Let's Encrypt ne délivre pas de certificat pour un nom interne `.jcorp` ; le HTTPS fera l'objet d'une étape dédiée |

![Formulaire du domaine](images/18-dokploy-domaine-formulaire.png)

![Domaine actif](images/19-dokploy-domaine-actif.png)

L'indication *Validate DNS* reste orange : Dokploy vérifie le nom depuis Internet, où `ad.jcorp` n'existe pas. Le test réel se fait depuis un poste du domaine.

![Site ouvert depuis la VM 701](images/20-site-vm701-checkpoint-ad-jcorp.png)

**Résultat observé :** depuis la VM 701, jointe au domaine, `http://checkpoint.ad.jcorp/` affiche la page du site. La chaîne complète fonctionne : DNS de l'AD → Traefik sur le port 80 → conteneur sur le port 3000 → Next.js. Le navigateur signale *Non sécurisé* : la connexion est en HTTP.

### Accès depuis le poste d'administration

Le poste d'administration n'est pas membre du domaine : il utilise le DNS de l'établissement, qui ignore `ad.jcorp`. Depuis ce poste, le DNS de l'AD répondait bien quand on l'interrogeait directement (`Resolve-DnsName checkpoint.ad.jcorp -Server 10.2.101.10`), et le site répondait par son adresse IP ; seule la résolution normale échouait.

Plutôt que de remplacer le DNS de toute la carte réseau, ce qui couperait la résolution Internet dès que le contrôleur est éteint, j'ajoute une **règle NRPT** : les seuls noms en `.ad.jcorp` sont envoyés au DNS de l'AD, tout le reste continue de passer par le DNS habituel. Les futurs noms du domaine fonctionneront sans nouvelle manipulation.

```powershell
Add-DnsClientNrptRule -Namespace ".ad.jcorp" -NameServers "10.2.101.10" -Comment "JCorp : noms du domaine AD"
Clear-DnsClientCache; Resolve-DnsName checkpoint.ad.jcorp -DnsOnly
```

![Règle NRPT ajoutée sur le poste d'administration](images/21-nrpt-poste-administration.png)

![Site ouvert depuis le poste d'administration](images/22-site-depuis-poste-administration.png)

**Résultat observé :** le poste résout `checkpoint.ad.jcorp` en `10.2.101.154` et le navigateur affiche le site.

Deux essais ont échoué avant : la commande avait d'abord été lancée dans la console de `JCORP-DC01`, où elle est inutile puisque le contrôleur est lui-même le DNS de la zone (règle retirée ensuite), puis dans une fenêtre PowerShell non élevée du poste, qui a renvoyé *accès refusé*. La règle demande les droits d'administrateur.

Retrait de la règle :

```powershell
Get-DnsClientNrptRule | Where-Object Namespace -eq ".ad.jcorp" | Remove-DnsClientNrptRule -Force
```

## Étape 8 — Liaison du site à la base

Le site lit son catalogue dans PostgreSQL et y enregistre les demandes. L'adresse de connexion, mot de passe compris, est saisie uniquement dans l'onglet **Environment** de l'application Dokploy, sous la forme `DATABASE_URL=postgresql://…@checkpoint-checkpointdb-aowmfw:5432/…` : le site joint la base par son nom de service interne, sans port publié.

![Variable DATABASE_URL masquée dans Dokploy](images/23-variable-database-url-masquee.png)

*La variable est saisie dans Dokploy et masquée à l'écran ; sa valeur n'apparaît ni ici ni dans le dépôt.*

Avant l'envoi, je vérifie qu'aucune adresse de base n'est restée dans le code :

```powershell
git grep -n "postgresql://"
```

**Résultat observé :** aucune ligne trouvée.

![Aucune adresse de base dans le code](images/25-aucun-secret-dans-le-code.png)

Au démarrage, le site crée ses tables s'il ne les trouve pas (`produits`, `avis`, `demandes`), puis aligne le catalogue sur le fichier `lib/catalogue.ts` du dépôt : un produit ajouté ou modifié dans le code l'est en base au déploiement suivant, un produit retiré du code est supprimé de la base. Les demandes ne sont jamais supprimées.

![Commit 42b16c1 : catalogue, fiches et formulaire](images/26-commit-push-v020.png)

**Résultat observé le 27/11/2026 :** la base contient 19 jeux, 2 VPS, 1 offre de bot Discord et 10 avis de démonstration ; **0 demande**, aucune commande de test n'ayant encore été envoyée (test T05).

## Étape 9 — Déploiement automatique depuis GitHub

L'étape 6 avait laissé une limite : GitHub ne peut pas appeler Dokploy, dont l'adresse `10.2.101.154` est privée. J'ai inversé le sens : c'est **la VM qui interroge GitHub** chaque minute, et qui déclenche Dokploy en local quand un nouveau commit apparaît.

| Élément | Rôle |
| --- | --- |
| `checkpoint-autodeploy.timer` | Lance le service 2 minutes après le démarrage, puis chaque minute |
| `checkpoint-autodeploy.service` | Exécute le script une fois, après le réseau et Docker |
| `/usr/local/bin/checkpoint-autodeploy.sh` | Compare le dernier commit de `main` sur GitHub au dernier déployé ; s'il diffère, appelle le point d'entrée de déploiement de Dokploy |
| `/etc/checkpoint-autodeploy.env` | Jeton Dokploy, dépôt et branche ; propriétaire `root`, droits `600` |
| `/var/lib/checkpoint-autodeploy/dernier-commit` | Dernier commit déployé avec succès |

Les trois fichiers sont versionnés dans [Infrastructure/Dokploy/scripts](../Infrastructure/Dokploy/scripts/) ; le fichier `.env` qui contient le jeton ne l'est pas.

Le script lit la branche avec `git ls-remote`, sans cloner, puis envoie à `http://127.0.0.1:3000/api/deploy/<jeton>` la même requête qu'un webhook GitHub (`X-GitHub-Event: push`). Le commit n'est mémorisé que si Dokploy répond `200` : un échec est retenté à la minute suivante.

```bash
systemctl list-timers checkpoint-autodeploy.timer
journalctl -u checkpoint-autodeploy.service | grep "Nouveau commit"
```

**Résultat observé :** le minuteur est actif ; le journal compte **24 déploiements** déclenchés du 26 au 27 novembre 2026, chacun en ligne 1 à 3 minutes après le `git push`. Sans nouveau commit, le service se termine en une seconde sans rien déployer.

**Écart assumé :** une interrogation chaque minute plutôt qu'un webhook. Le délai d'une minute et une requête légère vers GitHub conviennent à une démonstration ; en production, la VM serait joignable depuis Internet par un proxy et le webhook natif de Dokploy suffirait.

## Étape 10 — Contenu et identité du site

Une fois le déploiement automatique en place, le site a été développé par petits commits, chacun visible en ligne quelques minutes plus tard. La version **1.0.0** comprend :

| Partie | Contenu |
| --- | --- |
| Offres | 17 jeux disponibles et 2 annoncés (GTA 6, SixM), 2 VPS (Linux, Windows), hébergement de bot Discord |
| Pages | Accueil, liste des jeux, fiche de chaque jeu avec configurateur et prix, VPS, bot Discord, commande et confirmation, statut, à propos, blog, lexique, outils, mentions légales, CGV, confidentialité, crédits |
| Statut | Page qui interroge Prometheus (`PROMETHEUS_URL`) à chaque chargement et affiche l'état réel des machines de l'infrastructure |
| Visuels | Images officielles des jeux (éditeurs), illustrations générées avec ChatGPT, logos réels des logiciels ; sources sur la page Crédits |
| Identité | Logo « drapeau-étape », palette noyer et beige, police Geist ; kit complet dans le dossier `brand/` du dépôt |
| Mise en page | Adaptée au téléphone, menus en fenêtres, animations désactivées si le système demande moins de mouvement |

Le prix d'une commande est recalculé côté serveur à partir du catalogue : un prix modifié dans le navigateur n'est pas pris en compte.

**Retrait du 27 novembre 2026 :** les noms de domaine et le VPS Pterodactyl ont été retirés. Le VPS Pterodactyl servait à héberger soi-même plusieurs serveurs de jeux, ce que l'offre de serveurs de jeux couvre déjà ; les noms de domaine sortaient du métier d'hébergeur de jeux. Le retrait du code a supprimé les deux produits de la base au déploiement suivant ; leurs pages renvoient désormais « introuvable ».

## Étape 11 — Paiement simulé et conformité légale

Une revue du site sous l'angle juridique, le 27 novembre 2026, a relevé cinq manques ; tous sont corrigés.

| Manque relevé | Règle | Correction |
| --- | --- | --- |
| La commande s'arrêtait à une « demande », sans paiement | Parcours de vente complet attendu | Étape de paiement ajoutée : carte, Apple Pay ou Google Pay, simulée |
| Bouton final « Envoyer la demande » | Code de la consommation, L221-14 : le bouton doit indiquer l'obligation de payer | Bouton « Commander avec obligation de paiement » |
| Aucune acceptation des CGV, aucune renonciation au délai de rétractation | L221-28 1° : un service exécuté avant la fin des 14 jours exige la demande expresse du client | Deux cases obligatoires, vérifiées par le serveur et horodatées en base |
| Mentions légales, CGV et confidentialité de quelques lignes | LCEN article 6 ; Code de la consommation ; RGPD articles 13 et 14 | Trois pages réécrites (détail ci-dessous) |
| Police chargée depuis Google Fonts | RGPD : l'adresse IP de chaque visiteur part vers les États-Unis sans consentement | Police Geist servie par le site lui-même (`next/font`), plus aucun appel à Google |

**Parcours de commande.** Après la configuration, le client saisit son nom et son adresse, coche les deux cases et valide ; la commande est enregistrée avec l'état `en_attente_paiement`, la date d'acceptation des CGV et la demande d'exécution immédiate. La page de paiement rappelle la configuration et le montant ; le paiement passe la commande à l'état `payee`, avec le moyen choisi et un numéro de facture. Aucun numéro de carte n'est demandé : la page indique qu'en production la saisie se ferait chez un prestataire certifié PCI DSS, avec 3-D Secure, sans que le site voie les données de carte.

![Formulaire refusé sans les cases, puis cases cochées](images/34-commande-cases-et-bouton-legal.png)

*Après un premier envoi sans les cases : un message d'erreur sous chacune ; une fois cochées, le bouton conforme permet de commander.*

![Page de paiement simulé](images/35-paiement-simule.png)

![Commande confirmée avec sa facture](images/36-commande-confirmee.png)

**Pages légales.** Les mentions légales indiquent l'éditeur, le directeur de la publication, le contact, l'hébergeur, la propriété intellectuelle et le droit applicable. Les CGV comptent quatorze articles : prix TTC, étapes de commande, paiement, livraison, rétractation, reconduction tacite, résiliation en ligne (L215-1-1), garantie légale de conformité, réclamations et médiation. La politique de confidentialité précise le responsable du traitement, les finalités et leurs bases légales, les durées de conservation (dont dix ans pour les factures), les droits, la réclamation auprès de la CNIL et l'absence de cookies soumis à consentement. La page Crédits cite désormais les images réellement utilisées.

![Conditions générales de vente](images/39-cgv.png)

**Écart assumé : une entreprise fictive.** JCorp n'est pas immatriculée : les pages l'écrivent plutôt que d'inventer un numéro SIREN ou RCS qui pourrait appartenir à une vraie société. De même, aucun médiateur de la consommation n'est nommé : la page explique qu'une entreprise réelle indiquerait celui auquel elle adhère.

## Étape 12 — Espace client et panel de serveur

Le bouton « Choisir un serveur » de la barre devient « Mon espace client ». Il ouvre le compte de démonstration d'un client fictif, Alex Martin, propriétaire d'un serveur Minecraft. L'espace client est une application web : la navigation à gauche, la page à droite, une barre de navigation en haut sur téléphone. Le logo Checkpoint, en haut de la navigation, ramène au site public, comme le lien « Retour au site » en bas.

Pour que l'espace client n'ait ni la barre ni le pied de page du site, les pages publiques sont regroupées dans le dossier `app/(site)/` avec leur propre gabarit ; ce groupe ne change aucune adresse.

| Page | Contenu |
| --- | --- |
| Accueil | Serveurs actifs, prochaine facture, tickets ouverts, carte du serveur, activité récente, dernières factures |
| Serveurs | Liste des serveurs, avec accès au panel |
| Factures | Historique, moyen de paiement, prochain prélèvement |
| Support | Tickets et conversations (étape 13) |
| Paramètres | Profil, double authentification, export des données, résiliation en quelques clics |

![Accueil de l'espace client](images/37-espace-client-accueil.png)

**Panel du serveur.** Comme décidé en début d'AP, Pterodactyl n'est pas utilisé : le panel est développé dans le site, sur le modèle de ce qu'il propose. Il offre les boutons Démarrer, Redémarrer et Arrêter avec leur journal, une console qui répond aux commandes du jeu (`help`, `list`, `say`, `time set`, `op`, `kick`, `save-all`, `stop`), des courbes processeur, mémoire et réseau mises à jour toutes les deux secondes, et les onglets Fichiers, Sauvegardes, Joueurs, Réseau et Paramètres.

![Panel du serveur, console et ressources](images/38-panel-serveur-console.png)

*Mise à jour du 3 décembre 2026 : le panel n'est plus simulé, il pilote les vrais serveurs créés par le provisionneur (étape 14).*

## Étape 13 — Support traçable

Les tickets sont enregistrés dans PostgreSQL : une table `tickets` pour le sujet et l'état, une table `ticket_messages` pour chaque message, avec son auteur (client, support ou système) et son heure. Rien n'est jamais supprimé.

Chaque ticket s'ouvre sur sa conversation complète. Le client peut répondre, marquer le ticket comme résolu ou le rouvrir ; répondre à un ticket résolu le rouvre automatiquement. Chaque changement d'état laisse une ligne datée dans la conversation : l'historique reste consultable par le client, ce qui garantit la traçabilité des échanges.

![Conversation d'un ticket](images/40-ticket-conversation.png)

**Résultat observé le 27/11/2026 :** le ticket de test T-1188 a été ouvert, complété, marqué comme résolu puis rouvert par une réponse ; la base contient ses trois messages et les trois lignes d'état dans l'ordre.

### Incident — Build refusé par Next.js

**Symptôme :** après l'envoi du support traçable, la page d'un ticket renvoyait 404. Dokploy indiquait *Application deployed successfully*, mais le journal de build se terminait par `Next.js build worker exited with code: 1`.

**Cause :** deux règles du rendu de Next.js 16. La liste des tickets lisait la base dans un `try` sans avoir d'abord déclaré la page dynamique par `await connection()` ; et la navigation de l'espace client lisait l'adresse courante (`usePathname`) hors d'un bloc `<Suspense>`, ce que Next.js refuse sur une page à paramètre.

**Correction :** `await connection()` placé avant le `try`, comme sur les autres pages du site, et la navigation enveloppée dans `<Suspense>`. Le build est cette fois lancé sur le poste avant l'envoi : il se termine sans erreur.

**Leçon :** un build qui échoue ne coupe pas le site, Dokploy gardant l'ancienne version en service ; mais le message « deployed successfully » du point d'entrée signifie seulement que le déploiement est lancé. La vérification se fait sur la page elle-même, et le build local avant l'envoi évite l'aller-retour.

## Étape 14 — Création réelle des serveurs de jeu

Jusqu'ici, le panel simulait un serveur dans la page. Le 3 décembre 2026, l'achat d'un serveur de jeu en crée un vrai : un conteneur Docker sur `JCORP-APP01`, joignable par les joueurs et piloté depuis l'espace client.

### Catalogue réduit

Seuls quatre jeux sont vendus : **Minecraft, FiveM, Unturned et Garry's Mod**. Satisfactory et Arma Reforger passent en « bientôt disponible » ; GTA 6, SixM, Palworld, Hytale, RedM, Farming Simulator 25, Terraria, ARK: Survival Ascended, ARK: Survival Evolved, 7 Days to Die, Valheim, DayZ et Rust sont retirés. Le retrait du code supprime leurs fiches en base au déploiement suivant.

### Architecture : le site n'accède jamais à Docker

Sur le modèle de Pterodactyl, qui sépare son panel de son service Wings exécuté sur les nœuds, le site et le moteur des serveurs sont séparés et ne communiquent que par la base PostgreSQL :

| Composant | Rôle |
| --- | --- |
| Site Checkpoint | Écrit une ligne dans `serveurs` au paiement, puis des ordres dans `serveur_commandes` (démarrer, arrêter, redémarrer, console, supprimer) ; lit l'état, la consommation et le journal |
| Provisionneur | Conteneur `checkpoint-provisionneur` sur `JCORP-APP01` : crée les conteneurs de jeu, attribue les ports, exécute les ordres, remonte les journaux et la consommation toutes les 5 secondes |
| Tables | `serveurs` (état, port, consommation), `serveur_commandes` (file d'ordres), `serveur_journal` (1 000 dernières lignes par serveur) |

Le site, exposé aux visiteurs, n'a ainsi aucun moyen de lancer un conteneur. Le provisionneur joint la base par le réseau `dokploy-network` sans qu'aucun port ne soit publié ; l'adresse de la base est dans `/etc/checkpoint-provisionneur.env`, propriétaire `root`, droits `600`. Son code est versionné dans le dossier [`provisionneur/`](https://github.com/g0shtj0sh/checkpoint/tree/main/provisionneur) du dépôt du site.

| Jeu | Image | Ports publiés sur `10.2.101.154` |
| --- | --- | --- |
| Minecraft | `itzg/minecraft-server` (Paper) | 25565 à 25599, TCP |
| FiveM | `spritsail/fivem` | 30120 à 30139, TCP et UDP |
| Unturned | `checkpoint-steam`, image maison (étape 16) | 27015 à 27034, TCP et UDP |
| Garry's Mod | `checkpoint-steam`, image maison (étape 16) | 27100 à 27119, TCP et UDP |

Chaque serveur est un conteneur `cp-<identifiant>` avec un dossier de données dans `/srv/checkpoint/<identifiant>`, redémarré automatiquement avec la VM. FiveM exige une clé de licence Cfx.re, gratuite sur keymaster.fivem.net : le formulaire de commande la demande, elle est transmise au provisionneur et n'est jamais renvoyée au navigateur.

### Mémoire de la VM

`JCORP-APP01` est passée de **4 à 10 Gio** de mémoire, comme le prévoyait la feuille de route si les mesures l'exigeaient : avec Dokploy, le site et la base, il restait 2,5 Gio, de quoi faire tourner un seul petit serveur. Après le changement, 8,7 Gio sont libres.

```bash
qm set 706 --memory 10240
qm shutdown 706 && qm start 706
```

### Test de bout en bout

Commande d'un serveur Minecraft de 8 Go sur le site, le 3 décembre 2026 : commande `CP-889ABE04`, paiement simulé, création du serveur `mc-f6898d`.

![Préparation du serveur juste après l'achat](images/41-serveur-creation-apres-achat.png)

| Contrôle | Résultat observé |
| --- | --- |
| Création | Conteneur créé, port 25565 attribué, téléchargement puis installation suivis dans le panel |
| Mise en ligne | État `en_ligne` environ 5 minutes après le paiement, premier téléchargement de l'image compris |
| Connexion | Port `10.2.101.154:25565` joignable depuis le poste d'administration |
| Console | `say Bonjour depuis le panel Checkpoint` affiché dans le jeu ; `list` → « There are 0 of a max of 20 players online » |
| Arrêt puis démarrage | Ordres traités, état `arrete` puis `en_ligne` ; les quatre ordres de la file sont à l'état `faite` |
| Consommation | Processeur, 1,9 Gio de mémoire et nombre de joueurs relevés réellement |

![Console réelle du serveur dans le panel](images/42-panel-console-reelle.png)

![Liste des serveurs du compte de démonstration](images/43-liste-serveurs-reels.png)

Le serveur `mc-f6898d` a servi à la démonstration jusqu'au second test, qui l'a supprimé. Le provisionneur a aussi été testé seul : un serveur Unturned s'est installé en 4 min 30 s puis a été supprimé, conteneur et données compris.

### Second test de bout en bout, de la suppression à Grafana

Le 3 décembre 2026 à 12:08, le parcours complet est rejoué comme un client, dans un navigateur Edge sans interface piloté par script : le navigateur intégré à l'outil de travail bloquait les fichiers CSS et JS du site.

| Étape | Résultat observé |
| --- | --- |
| Suppression de `mc-f6898d` depuis le panel (*Paramètres*, *Supprimer le serveur*, confirmation) | Conteneur et dossier `/srv/checkpoint/mc-f6898d` supprimés, le panel répond 404 |
| Fiche Minecraft, formulaire, cases CGV et exécution immédiate, paiement simulé | Commande `CP-4CAB48EE`, facture `F-2026-07D2A7`, page de confirmation |
| Création | Serveur `mc-582d39`, port 25566, **en ligne 64 s après le paiement** |
| Joignabilité | Requête d'état du protocole Minecraft depuis le poste d'administration : Paper 26.3, description « Test A-Z Checkpoint », 0/20 joueurs, réponse en 11 ms |
| Console | `say Test A-Z depuis le panel Checkpoint` affiché par le jeu ; `list` → « There are 0 of a max of 20 players online » |
| Arrêter, Démarrer, Redémarrer | État `arrete` en 4 s, `en_ligne` en 57 s puis en 55 s ; les cinq ordres de la file sont `faite` |
| Espace client | Accueil, liste des serveurs, factures et activité à jour |
| Supervision | `mc-582d39` apparu seul dans Prometheus et dans le tableau Grafana JCorp |

![Commande confirmée avec sa facture](images/46-test-az-commande-confirmee.png)

![Console du serveur : say et list exécutés depuis le panel](images/47-test-az-console.png)

![Espace client après correction : deux serveurs, 25,98 € par mois](images/48-test-az-espace-client.png)

### Incident — Port non libéré par la suppression d'un serveur

**Symptôme :** un serveur commandé pendant la suppression de `mc-f6898d` passe aussitôt en erreur : *duplicate key value violates unique constraint "serveurs_port_key"*, port 25565.

**Cause :** le provisionneur cherche un port libre parmi les serveurs non supprimés, mais la ligne du serveur supprimé gardait son port, et la colonne `port` est unique. Le port était donc jugé libre puis refusé par la base.

**Correction :** la suppression remet le port à vide (`port=None`). Les lignes déjà supprimées sont corrigées en base, puis le serveur en erreur, `mc-e9ae58`, est repassé à l'état `creation` : il est en ligne sur le port 25565.

**Leçon :** une règle d'unicité en base doit suivre la même logique que le code qui choisit les valeurs.

### Incident — Abonnement d'un serveur supprimé encore compté

**Symptôme :** l'accueil de l'espace client affichait 38,97 € par mois pour deux serveurs, et Grafana le même revenu.

**Cause :** le total additionnait toutes les factures payées, y compris celle du serveur supprimé.

**Correction :** une facture porte maintenant l'indication *actif* (serveur non supprimé) ; l'accueil et l'exporteur Prometheus ne comptent que les abonnements en cours, et une commande de jeu sans serveur, comme l'ancienne commande Valheim, n'est plus comptée. Les factures restent dans l'historique. Résultat : 25,98 € pour deux serveurs.

### Incident — Console encombrée par le comptage des joueurs

**Symptôme :** toutes les huit secondes, la console du panel affichait deux lignes « Thread RCON Client started » puis « shutting down ».

**Cause :** le provisionneur interroge le serveur Minecraft par RCON pour compter les joueurs ; chaque connexion laisse ces deux lignes dans le journal du jeu.

**Correction :** le provisionneur écarte ces lignes avant de les enregistrer ; le message de démarrage du module RCON reste visible.

**Leçon :** ce qui sert à superviser un service ne doit pas encombrer ce que voit le client.

### Incident — Site injoignable après une mise à jour de Dokploy

**Symptôme :** le 3 décembre 2026, le site répondait 404 depuis 08:45, alors que son conteneur tournait.

**Cause :** Dokploy s'est mis à jour seul en v0.31.7 et a réécrit son fichier de routage `/etc/dokploy/traefik/dynamic/dokploy.yml` avec une ligne `routers: {}`. Traefik refuse cette ligne (*routers cannot be a standalone element*) et, faute de pouvoir lire ce fichier, n'appliquait plus aucun routage, celui de Checkpoint compris.

**Correction :** copie de sauvegarde du fichier dans `/root/dokploy.yml.bak-20261203`, puis retrait de la seule ligne fautive. Traefik a rechargé sa configuration et le site répondait de nouveau quelques secondes plus tard.

```bash
sudo sed -i "/^  routers: {}$/d" /etc/dokploy/traefik/dynamic/dokploy.yml
```

**Leçon :** une mise à jour automatique de la plateforme peut casser la production sans qu'aucun déploiement n'ait eu lieu. La supervision HTTP du site, en place depuis l'étape 15, la signale maintenant en moins d'une minute.

### Limites

- **Mémoire :** chaque serveur est limité à 3 Gio, même pour une offre de 8 Go, pour que la VM de 10 Gio reste stable ; le panel affiche la mémoire de l'offre.
- **Sécurité :** le provisionneur accède au socket Docker, ce qui revient à un accès `root` sur la VM. C'est aussi le cas de Wings dans Pterodactyl ; il n'est joignable par aucun port et ne lit que la base.
- **Tests :** Minecraft est testé de bout en bout et Unturned par le provisionneur seul ; Garry's Mod, qui fonctionne comme Unturned, et FiveM, faute de clé de licence, ne sont pas testés.
- **Fichiers et sauvegardes :** disponibles depuis l'étape 16.

## Étape 15 — Supervision de Checkpoint dans Grafana

Le 3 décembre 2026, Checkpoint rejoint le tableau de bord **« JCorp — Supervision de l'infrastructure »** de l'AP 1, au lieu d'avoir un tableau séparé : une seule vue pour toute l'entreprise. Deux sections y sont ajoutées sous les sections existantes.

### Ce qui est collecté

| Source | Où | Ce qu'elle mesure |
| --- | --- | --- |
| Exporteur Checkpoint | `10.2.101.154:9105/metrics`, intégré au provisionneur | Commandes, revenu mensuel, clients, tickets, catalogue, et une série de mesures par serveur de jeu |
| Node Exporter | `10.2.101.154:9100`, installé sur `JCORP-APP01` | Processeur, mémoire, disque et réseau de la VM |
| Blackbox Exporter | `localhost:9115` sur `JCORP-SRV01` | Disponibilité et temps de réponse de `http://checkpoint.ad.jcorp/` |

L'exporteur Checkpoint relit la base à chaque collecte, toutes les 10 secondes. Il n'a besoin d'aucun nouvel accès : le provisionneur est déjà relié à PostgreSQL.

### Ajout automatique des serveurs commandés

Chaque serveur de jeu non supprimé produit ses propres séries `checkpoint_serveur_*` (statut, processeur, mémoire, joueurs), étiquetées par `serveur`, `nom`, `jeu` et `client`. Le tableau ne contient aucune liste écrite à la main :

- le tableau **Tous les serveurs** affiche une ligne par série trouvée ;
- la variable **Serveur** de Grafana liste les valeurs de l'étiquette `serveur`, et une section se répète pour chacune.

Quand un client paie un serveur, sa ligne et sa section apparaissent donc à la collecte suivante. Quand il le supprime, elles disparaissent.

### Mise en place

Sur `JCORP-APP01`, le conteneur du provisionneur est recréé avec le port de l'exporteur publié, et le Node Exporter est installé :

```bash
sudo docker run -d --name checkpoint-provisionneur --restart unless-stopped \
  --network dokploy-network --env-file /etc/checkpoint-provisionneur.env -p 9105:9105 \
  -v /var/run/docker.sock:/var/run/docker.sock -v /srv/checkpoint:/srv/checkpoint checkpoint-provisionneur
sudo apt-get install -y prometheus-node-exporter
```

Sur `JCORP-SRV01`, le Blackbox Exporter est installé, la configuration de Prometheus est sauvegardée dans `/etc/prometheus/prometheus.yml.bak-20261203`, puis trois tâches lui sont ajoutées : `app01`, `checkpoint` et `checkpoint-site`. Leur texte est dans le dépôt du site, `supervision/prometheus-jobs.yml`.

```bash
sudo apt-get install -y prometheus-blackbox-exporter
promtool check config /etc/prometheus/prometheus.yml
sudo systemctl reload prometheus
```

**Résultat observé :** les trois cibles sont **UP** dans Prometheus.

### Contenu du tableau

| Section | Panneaux |
| --- | --- |
| 🎮 Checkpoint — activité de l'entreprise (AP 2) | État du site et temps de réponse, revenu mensuel, commandes payées (total et 24 h), clients, tickets ouverts, serveurs en ligne, hébergés et en erreur, joueurs connectés, état de l'exporteur ; courbe du revenu, ventes par produit, serveurs par jeu |
| 🕹️ Checkpoint — serveurs de jeu des clients | Tableau de tous les serveurs : nom, jeu, statut en couleur, adresse IP:port, client, commande, processeur, mémoire, joueurs et places |
| 🕹️ une section par serveur | État, processeur, mémoire face à sa limite, joueurs face aux places |

`JCORP-APP01` n'a pas de section à part : ses jauges et courbes apparaissent dans la section **Ressources des machines**, dont les requêtes regroupent déjà les mesures par machine.

**Résultat observé le 3 décembre 2026 :** site EN LIGNE (134 ms), revenu mensuel 22,98 €, 2 commandes payées, 2 clients, 2 tickets ouverts, 1 serveur en ligne. Le serveur `mc-f6898d` occupe une ligne du tableau : Minecraft, en ligne, `10.2.101.154:25565`, client `CL-00412`, commande `CP-889ABE04`, 3,5 % de processeur, 2,3 Gio de mémoire, 0 joueur sur 20.

![Section activité de l'entreprise dans le tableau JCorp](images/44-grafana-checkpoint-entreprise.png)

![Tableau des serveurs et section du serveur mc-f6898d](images/45-grafana-checkpoint-serveurs.png)

### Incident — Accents illisibles dans le tableau

**Symptôme :** les titres du premier tableau affichaient « r�current » à la place de « récurrent ».

**Cause :** le fichier JSON du tableau a été produit sous Windows par une redirection de la sortie de Python, qui écrit dans l'encodage du système et non en UTF-8.

**Correction :** génération avec `PYTHONIOENCODING=utf-8`, puis rechargement du tableau.

### Incident — Un serveur réparti sur plusieurs lignes

**Symptôme :** le tableau des serveurs affichait `mc-f6898d` sur cinq lignes, une par mesure.

**Cause :** la transformation *Merge* de Grafana ne fusionne que des lignes aux étiquettes identiques, or la fiche du serveur porte plus d'étiquettes que ses mesures.

**Correction :** chaque mesure est ramenée à la seule étiquette `serveur` (`sum by (serveur)`), puis jointe par la transformation *Join by field* sur `serveur`.

### Limites

- Le revenu affiché est celui des abonnements en cours : serveurs non supprimés et offres sans serveur de jeu.
- Les conteneurs de Dokploy (site, base) ne sont pas suivis un par un ; seuls la VM, le site par HTTP et les serveurs de jeu le sont.
- Aucune alerte Discord n'est encore réglée sur ces mesures, voir le test T12.
- Le lien public du tableau n'affiche aucune donnée, sur les anciennes sections comme sur les nouvelles.

## Étape 16 — Panel complet et consoles par jeu

Le 3 décembre 2026, le panel passe d'une simple console à un vrai outil de gestion, sur le modèle de Pterodactyl, avec des fonctions propres à chaque jeu. Garry's Mod et Unturned changent aussi d'image Docker.

### Onglets du panel

| Onglet | Ce qu'il fait | Jeux |
| --- | --- | --- |
| Console | Journal en direct et envoi de commandes | Tous |
| Réseau | Adresse et port à donner aux joueurs | Tous |
| Réglages | Réglages du jeu dans un formulaire : `server.properties` (Minecraft), `checkpoint.cfg` (Garry's Mod), `Commands.dat` (Unturned) | Minecraft, Garry's Mod, Unturned |
| Extensions | Recherche et installation de plugins et de mods depuis Modrinth | Minecraft |
| Joueurs | Liste blanche, opérateurs et bannissements | Minecraft |
| Fichiers | Navigation, édition (Ctrl+S), création, renommage, suppression, archive, extraction, envoi jusqu'à 50 Mo, téléchargement | Tous |
| Sauvegardes | Archive `tar.gz` dans `/srv/checkpoint/.sauvegardes/<identifiant>`, 5 au maximum, restauration et téléchargement | Tous |
| Tâches | Tâches planifiées (redémarrage, commande, sauvegarde), vérifiées toutes les 20 s, heure de Paris | Tous |
| Paramètres | Renommage, changement de logiciel et de version (Paper, Purpur, Vanilla, Fabric pour Minecraft), suppression | Tous |

FiveM n'a pas encore d'onglet Réglages : son fichier `server.cfg` se modifie dans l'onglet Fichiers.

Le panel passe par une API interne du provisionneur (port 9106), joignable seulement sur le réseau `dokploy-network` et protégée par une clé stockée en base. Tous les chemins de fichiers sont enfermés dans le dossier du serveur : une demande qui en sort est refusée (403). Pour Minecraft, la sauvegarde suspend l'écriture du monde (`save-off`, `save-all`) pendant la copie.

**Résultat observé :** toutes ces fonctions ont été essayées sur `mc-582d39`, dont une sauvegarde nommée « Essai panel ».

### Image Steam maison pour Garry's Mod et Unturned

Les images LinuxGSM de l'étape 14 sont remplacées par une image construite sur `JCORP-APP01`, `checkpoint-steam`, sur le modèle des « eggs » de Pelican (le successeur de Pterodactyl) : à chaque démarrage, SteamCMD installe ou met à jour le jeu dans `/data`, puis le serveur est lancé au premier plan. Ses deux fichiers sont dans [`provisionneur/steam/`](https://github.com/g0shtj0sh/checkpoint/tree/main/provisionneur/steam).

| Jeu | Application Steam | Lancement |
| --- | --- | --- |
| Garry's Mod | 4020, branche 64 bits | `srcds_run_x64`, mode de jeu, carte, nombre de joueurs et collection Workshop lus dans `checkpoint.cfg` |
| Unturned | 1110390 | `Unturned_Headless.x86_64`, réglages dans `Servers/unturned/Server/Commands.dat` |

```bash
docker build -t checkpoint-steam /tmp/steam
```

Le fichier `checkpoint.cfg` est lu par le shell au démarrage : l'API n'accepte donc que des lettres, des chiffres, `_` et `-` dans ses valeurs. Un essai d'injection avec `$(id)` a bien été refusé.

### Console de Garry's Mod par RCON

Le provisionneur envoie les commandes de la console par **RCON Source**, le protocole d'administration à distance des jeux Valve. À sa création, chaque serveur reçoit un mot de passe RCON aléatoire, propre à lui, écrit dans `/data/.rcon` et dans `server.cfg` ; il n'est jamais montré au client ni au navigateur.

**Résultat observé** sur le serveur de test `gm-5208b2` (port 27100) : le serveur répond aux requêtes Steam avec son nom, la carte `gm_flatgrass` choisie depuis l'onglet Réglages et 24 places ; la commande `status` envoyée depuis le panel affiche sa réponse dans la console.

### Console d'Unturned par fichier

Unturned n'a pas de RCON sans module. Le provisionneur ajoute donc chaque commande à un fichier `/data/.console` ; dans le conteneur, `tail -F` lit ce fichier en continu et transmet les lignes au jeu, lancé avec l'option `-ThreadedConsole` dans un terminal virtuel créé par la commande `script`.

```bash
exec script -qfec "./Unturned_Headless.x86_64 -batchmode -nographics -ThreadedConsole -bind 0.0.0.0 +InternetServer/unturned" /dev/null \
  < <(tail -n0 -F .console)
```

Avant un arrêt ou un redémarrage, le provisionneur envoie aussi `save`.

**Résultat observé** sur le serveur de test `ut-7e5a01` (port 27015) : `players` répond « Failed to find any players. » ; l'arrêt depuis le panel affiche « Successfully saved the game. » avant la coupure.

### FiveM : configuration, console RCON, réglages et clé de licence

Le même jour, FiveM reçoit les mêmes outils que les autres jeux :

| Fonction | Fonctionnement |
| --- | --- |
| Configuration | Avant le premier démarrage, le provisionneur copie la configuration par défaut de l'image `spritsail/fivem` puis la personnalise : nom du serveur, places (48 au maximum), langue `fr-FR`, OneSync activé et mot de passe RCON aléatoire propre au serveur |
| Console | Protocole **RCON de FiveM** : un paquet UDP `rcon <mot de passe> <commande>` envoyé au port du jeu ; le mot de passe est relu dans `server.cfg` à chaque commande |
| Onglet Réglages | Nom affiché dans la liste des serveurs, nom et description du projet, mots-clés, langue, joueurs maximum, OneSync, version de GTA V imposée, menus ScriptHook, masquage de l'adresse IP des joueurs |
| Joueurs | Comptés toutes les 5 secondes par la page `/players.json` que FiveM sert sur son port |
| Clé de licence | Facultative à la commande, saisie ou remplacée dans l'onglet Paramètres ; le serveur est alors créé ou recréé avec ses fichiers et son port |

`server.cfg` est lu par FiveM comme une suite de commandes : l'API refuse les guillemets, points-virgules et barres obliques inverses dans les réglages.

**Résultat observé** sur le serveur de test `fm-7e5b01`, avec une clé volontairement fausse : `server.cfg` créé avec le nom, 32 places et OneSync ; l'onglet Réglages a écrit `sv_maxclients 24` et `sv_enforceGameBuild 3095` dans le fichier ; un nom contenant `"; quit` et 200 places ont été refusés (400) ; Cfx.re a refusé la clé et le serveur est passé en erreur avec le message attendu. La console RCON et la connexion d'un joueur restent à tester avec une vraie clé.

### FiveM commandé sans clé de licence

Beaucoup de clients n'ont pas encore de clé Cfx.re au moment de commander. Le 3 décembre 2026, la clé devient **facultative** à la commande :

| Situation | Comportement |
| --- | --- |
| Commande sans clé | Le serveur est créé : port attribué, fichiers préparés (`server.cfg` modifiable dans l'onglet Fichiers ou Réglages), mais aucun conteneur n'est lancé. État « Arrêté », bandeau rouge qui renvoie vers Paramètres |
| Clic sur Démarrer ou Redémarrer, ou commande de console | Refusés par le site (réponse 409) : une ligne `[checkpoint] Clé de licence FiveM manquante…` s'ajoute au terminal et une fenêtre propose d'ouvrir Paramètres. Le provisionneur refuse aussi ces ordres s'ils arrivent dans la file |
| Onglet Paramètres | Ligne « Clé de licence : Manquante » ou « Enregistrée (masquée) », et formulaire pour saisir la clé. L'enregistrer crée et démarre le conteneur, sans toucher aux fichiers |
| Clé saisie mais refusée par Cfx.re | Serveur arrêté et passé en erreur avec un message qui demande une clé valide (voir l'incident ci-dessous) |

La clé n'est jamais renvoyée au navigateur : le site n'envoie au panel qu'un indicateur « clé manquante » (vrai ou faux).

**Résultat observé** le 3 décembre 2026 à 18:03, parcours complet joué comme un client par un navigateur Chrome sans interface, lancé dans un conteneur sur `JCORP-APP01` : commande `CP-EC05412E` sans clé, paiement simulé, serveur `fm-656002` à l'état « Arrêté » avec le message attendu ; le clic sur *Démarrer* affiche la fenêtre et la ligne dans le terminal ; *Ouvrir Paramètres* mène au formulaire de clé. Le serveur a ensuite été supprimé.

![Commande FiveM : la clé de licence est facultative](images/60-fivem-commande-cle-facultative.png)

![Panel d'un serveur FiveM sans clé](images/61-fivem-panel-sans-cle.png)

![Clic sur Démarrer sans clé : ligne dans le terminal et fenêtre d'avertissement](images/62-fivem-popup-cle-manquante.png)

![Onglet Paramètres : saisie de la clé de licence](images/63-fivem-parametres-cle.png)

### Incident — Serveur FiveM redémarré en boucle avec une clé refusée

**Symptôme :** avec une clé inconnue de Cfx.re, le conteneur s'arrêtait puis redémarrait sans fin (9 redémarrages en un peu plus d'une minute) et le panel restait sur « installation ».

**Cause :** FXServer quitte quand la clé est refusée et Docker le relance (`--restart unless-stopped`).

**Correction :** le provisionneur repère le message *Could not authenticate server license key*, arrête le conteneur et passe le serveur en erreur avec un message qui explique comment saisir une nouvelle clé dans l'onglet Paramètres. Testé le 3 décembre 2026 : arrêt et message en moins d'une minute.

### Incident — Console de Garry's Mod bloquée

**Symptôme :** une commande envoyée depuis le panel ne revenait jamais et l'ordre restait en cours.

**Cause :** le provisionneur écrivait la commande sur l'entrée standard du conteneur avec `docker attach` ; `srcds`, le serveur de Garry's Mod, ne la lit pas de cette façon et la commande restait bloquée.

**Correction :** client RCON Source intégré au provisionneur, avec un mot de passe aléatoire par serveur.

### Incident — Nom du serveur Garry's Mod coupé

**Symptôme :** un nom de serveur contenant des espaces n'apparaissait qu'en partie.

**Cause :** le script `srcds_run` découpe ses arguments aux espaces.

**Correction :** le nom est écrit dans `server.cfg` (`hostname "…"`) au lieu d'être passé en argument.

### Incident — Commandes Unturned ignorées

**Symptôme :** avec `docker attach`, les commandes envoyées à Unturned n'arrivaient pas ou arrivaient mal.

**Cause :** Unturned ne lit sa console que dans un vrai terminal ; son wiki officiel conseille `screen` ou `tmux`.

**Correction :** terminal virtuel fourni par `script`, alimenté par le fichier `.console` (voir plus haut).

### Incident — Monde Unturned non sauvegardé à l'arrêt

**Symptôme :** après un arrêt depuis le panel, les dernières modifications du monde pouvaient être perdues.

**Cause :** Docker coupe le processus sans que le jeu sauvegarde.

**Correction :** le provisionneur envoie `save` puis attend avant d'arrêter ou de redémarrer le conteneur.

### Incident — Réglages Minecraft absents en version 26

**Symptôme :** des réglages comme le combat entre joueurs ou les monstres n'avaient plus d'effet.

**Cause :** depuis Minecraft 26, ces réglages sont des règles de jeu et ne sont plus dans `server.properties`.

**Correction :** l'onglet Réglages ne propose plus que les clés réellement présentes dans le fichier du serveur.

### Limites

- FiveM : console RCON et connexion d'un joueur non testées, faute de clé de licence réelle (choix assumé : le parcours sans clé est, lui, testé) ; pas de txAdmin.
- Les serveurs de test `gm-5208b2`, `ut-7e5a01` et `fm-7e5b01` ont été créés directement en base, sans passer par une commande du site ; eux, `fm-656002` (commandé par le site) et `mc-582d39` ont été supprimés le 3 décembre 2026 pour repartir d'un compte propre.

## Étape 17 — HTTPS, alerte du site et corrections (4 décembre 2026)

- **HTTPS :** `https://checkpoint.ad.jcorp` et `https://dokploy.ad.jcorp`, certificat signé par l'autorité interne « JCorp Root CA » et porté par Traefik ; `http://` redirige vers `https://`. Les postes du domaine approuvent l'autorité grâce à la GPO `JCORP-Racine-CA` (cadenas vérifié sur le poste 701) ; le poste Debian 702 l'approuve grâce au script `poste-debian-racine.sh` (système + Firefox, vérifié le 5 décembre). Procédure complète : [HTTPS interne](../Infrastructure/HTTPS/HTTPS-interne.md).
- **Alerte :** règle Grafana « Site Checkpoint injoignable » envoyée sur Discord, testée (T12 du [plan de validation](Plan-de-validation.md#test-t12-du-4-décembre-2026)).
- **Corrections du site** (dépôt `checkpoint`) :
  - CGV : la phrase « payable d'avance » contredisait le code, qui ne facture qu'une mensualité à la commande ; le texte décrit maintenant le paiement mensuel réel.
  - « Modifier ma configuration » renvoie à la page du produit **avec les choix déjà faits** (mémoire, options, durée, gamme ou formule), repris par le configurateur. La clé de licence FiveM n'est jamais mise dans l'adresse.
  - Factures des VPS et bots Discord : elles n'apparaissaient pas dans l'espace client, car une facture n'y était rattachée qu'au serveur de jeu créé. Une colonne `client` est ajoutée à la table `demandes` (créée automatiquement au démarrage), et la liste des factures lit les deux liens. Ces produits restent à livraison manuelle, affichée comme telle. **Non vérifié** : aucune vraie commande de VPS ou de bot n'a encore été passée pour contrôler l'affichage de la facture ; ces offres restent en développement.
  - Page Statut : la sonde suivie est désormais `https://checkpoint.ad.jcorp/`.

### Incident — Serveur Minecraft qui plante en boucle après un changement de logiciel

**Symptôme (4 décembre 2026, pendant T14) :** le serveur `mc-a07e0a` restait affiché « Installation » dans le panel. En réalité, il avait planté et redémarré 16 fois de suite. Dans la console : `IllegalStateException: Overworld settings missing`.

**Cause :** le monde avait été créé par **Paper**, puis le serveur est passé en **Vanilla** depuis l'onglet Réglages. Paper range le Nether et l'End dans des dossiers à part et n'écrit pas `world_gen_settings.dat`, alors que Vanilla 26.3 en a besoin : Vanilla ne pouvait pas lire ce monde. Docker relançait le conteneur à chaque plantage (`--restart unless-stopped`), sans fin, et le site ne le voyait pas.

**Correction immédiate :** j'ai déplacé l'ancien monde dans `anciens-mondes/world-paper` (rien supprimé) ; Vanilla a créé un monde neuf et le serveur a démarré en 5,6 s.

**Correction durable** (dépôt `checkpoint`, commit `4906aa6`) :
- **Minecraft :** quand le logiciel change de famille (Paper/Purpur ↔ Vanilla/Fabric) ou qu'on revient à une version plus ancienne, le provisionneur arrête le serveur et range l'ancien monde dans `anciens-mondes/<logiciel>-<version>-<date>/` avant de recréer le conteneur. Le client est prévenu dans la fenêtre de confirmation, et le message est écrit dans la console. Entre Paper et Purpur, ou entre Vanilla et Fabric, le monde est gardé.
- **Tous les jeux :** le provisionneur lit le nombre de redémarrages de chaque conteneur. À **3 plantages en 10 minutes**, il arrête le serveur, le passe en **Erreur** et affiche la dernière erreur de la console, au lieu de laisser « Installation » tourner en boucle.

## Étapes prévues

- [x] Créer le projet et son environnement. *`Checkpoint`, environnement unique `production`.*
- [x] Créer la base avec son stockage persistant. *PostgreSQL 18, aucun port publié.*
- [x] Créer le dépôt et le projet Next.js. *[g0shtj0sh/checkpoint](https://github.com/g0shtj0sh/checkpoint), Next.js 16.4.6, Node 22.*
- [x] Déployer une première version depuis GitHub. *Commit `4882a99`, après correction de la version de Node.*
- [x] Publier le site sous un nom DNS interne. *`checkpoint.ad.jcorp`, testé depuis la VM 701 et depuis le poste d'administration.*
- [x] Relier le site à la base et charger les offres. *Variable `DATABASE_URL` dans Dokploy, catalogue aligné à chaque démarrage.*
- [x] Développer les pages du site. *Version 1.0.0, voir l'étape 10.*
- [x] Déployer automatiquement à chaque commit. *Minuteur systemd sur `JCORP-APP01`, 24 déploiements au 27/11.*
- [x] Ajouter le paiement simulé et mettre les pages légales en conformité. *Étape 11, le 27 novembre 2026.*
- [x] Créer l'espace client, le panel de serveur et le support traçable. *Étapes 12 et 13, le 27 novembre 2026.*
- [x] Mettre en place le HTTPS avec un certificat adapté au domaine interne. *Le 4 décembre 2026, autorité interne JCorp Root CA, voir l'étape 17.*
- [x] Dérouler la recette : commande de test, journaux, retour à une version précédente. *T04 à T10 réussis le 27 novembre 2026, voir le [plan de validation](Plan-de-validation.md#recette-du-27-novembre-2026-t04-à-t10).*
- [x] Créer de vrais serveurs de jeu depuis le site. *Provisionneur Docker, serveur Minecraft `mc-f6898d` en ligne le 3 décembre 2026 (étape 14).*
- [x] Ajouter `JCORP-APP01`, le site et les serveurs de jeu à la supervision. *Tableau JCorp, le 3 décembre 2026 (étape 15).*
- [x] Se connecter au serveur de jeu depuis un client Minecraft. *Test T14 le 4 décembre 2026.*
- [x] Compléter le panel et donner une console à chaque jeu. *Minecraft, Garry's Mod, Unturned et FiveM le 3 décembre 2026 (étape 16) ; console FiveM non testée avec une vraie clé Cfx.re, choix assumé (étape 16).*

## Limites

- Un seul environnement, sans préproduction : chaque commit sur `main` part directement en ligne.
- Le déploiement automatique dépend de l'accès de la VM à GitHub ; s'il est coupé, le site reste sur la dernière version déployée.
- Paiements simulés : rien n'est débité ; les serveurs de jeu, eux, sont réellement créés (étape 14).
- Offres VPS et bots Discord **en développement** : la commande et le paiement simulé fonctionnent, mais aucun serveur n'est créé automatiquement (livraison manuelle, affichée comme telle), et l'affichage de leurs factures dans l'espace client, corrigé le 4 décembre 2026, n'a pas encore été vérifié par une vraie commande.
- Espace client de démonstration, sans authentification : un seul compte fictif, accessible à tout visiteur du réseau de laboratoire.

[Retour AP 2](README.md) · [Dokploy](../Infrastructure/Dokploy/Dokploy.md) · [Plan de validation](Plan-de-validation.md)
