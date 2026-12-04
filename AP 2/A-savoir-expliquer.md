# AP 2 — Ce que je dois savoir expliquer à l'oral

Fiche courte, pour répondre simplement au jury. Le détail technique est dans [Déploiement de Checkpoint](Deploiement-Checkpoint.md).

## 1. Comment le site est mis en ligne (Dokploy)

**En une phrase :** je pousse mon code sur GitHub, ma VM le voit en moins d'une minute, et Dokploy reconstruit et relance le site tout seul.

```mermaid
flowchart LR
  A["Je pousse sur GitHub"] --> B["Minuteur sur APP01<br/>(vérifie chaque minute)"]
  B --> C["Dokploy"]
  C --> D["Nixpacks construit<br/>l'image du site"]
  D --> E["Conteneur du site"]
  F["Navigateur du poste"] -- "https://checkpoint.ad.jcorp" --> G["Traefik"]
  G --> E
  E --> H[("PostgreSQL")]
```

| Pièce | Son rôle, simplement |
| --- | --- |
| **Docker** | fait tourner chaque programme dans une « boîte » isolée (un conteneur) |
| **Dokploy** | l'interface qui gère ces boîtes : il récupère le code, le construit, le lance, garde les journaux et permet de revenir à la version d'avant |
| **Nixpacks** | devine que c'est un projet Node.js et fabrique l'image du site sans que j'écrive de Dockerfile |
| **Traefik** | le « portier » : il reçoit toutes les connexions web sur les ports 80/443 et les envoie au bon conteneur selon le nom demandé ; il porte aussi le certificat HTTPS |
| **PostgreSQL** | la base de données (offres, commandes, serveurs), dans son propre conteneur, avec un stockage qui survit aux redéploiements |
| **Minuteur `checkpoint-autodeploy`** | GitHub ne peut pas joindre mon labo (adresse privée), donc c'est la VM qui demande à GitHub chaque minute « y a-t-il un nouveau commit ? » et prévient Dokploy |

## 2. Comment un achat crée un vrai serveur de jeu (le provisionneur)

**En une phrase :** le site écrit la commande dans la base, et un petit programme à part, le provisionneur, lit la base et crée le conteneur du jeu.

```mermaid
flowchart LR
  A["Client paie<br/>(simulé)"] --> B["Site : ligne dans<br/>la table serveurs<br/>statut « création »"]
  B --> C[("Base")]
  D["Provisionneur<br/>regarde la base<br/>toutes les 2 s"] --> C
  D --> E["docker run<br/>port libre, 3 Go max"]
  E --> F["Statut « installation »<br/>puis « en ligne »"]
  G["Panel du client :<br/>console, fichiers…"] --> C
```

1. Le client paie : le site ajoute une ligne dans la table `serveurs` avec le statut `creation`.
2. Le **provisionneur** (un conteneur à part, sur la même VM) lit la base toutes les 2 secondes, voit la nouvelle ligne, choisit un port libre et lance le conteneur du jeu (`docker run`, 3 Go de mémoire au maximum, dossier `/srv/checkpoint/<id>`, redémarrage automatique).
3. Le statut passe à `installation`, puis `en_ligne`. Le client voit l'adresse IP:port dans son espace client.
4. Les boutons du panel (démarrer, arrêter, console) écrivent une demande dans `serveur_commandes` ; le provisionneur l'exécute et écrit les journaux et les mesures dans `serveur_journal`.

## 3. Questions probables du jury

| Question | Ma réponse |
| --- | --- |
| Pourquoi le site ne lance-t-il pas Docker lui-même ? | **Sécurité.** Celui qui contrôle Docker contrôle toute la VM. Si le site était piraté, l'attaquant n'aurait que la base, pas Docker. Seul le provisionneur, qui n'est pas exposé sur le web, a ce droit. |
| Et si le provisionneur plante ? | Les commandes restent en attente dans la base ; il les traite à son redémarrage. Rien n'est perdu. |
| Combien de serveurs peut-on héberger ? | La VM a 10 Go de mémoire et chaque serveur 3 Go au maximum : environ 2 serveurs actifs en même temps. Il n'y a pas de contrôle de capacité, c'est une limite connue. |
| Pourquoi pas un serveur de jeu par Dokploy ? | Dokploy est fait pour déployer **mes** applications, pas pour créer un conteneur par client à la demande. C'est le rôle d'un panel comme Pterodactyl, que mon provisionneur imite en simple. |
| Comment savez-vous que le site est en panne ? | Prometheus le teste toutes les 15 secondes ; s'il ne répond plus pendant 1 minute, Grafana envoie une alerte sur Discord (test T12). |
| Le site est-il en HTTPS ? | Oui, avec un certificat signé par l'autorité interne « JCorp Root CA », que les postes du domaine approuvent grâce à l'AD ([HTTPS interne](../Infrastructure/HTTPS/HTTPS-interne.md)). |
| Comment revenir en arrière après une mauvaise mise à jour ? | `git revert` du commit fautif : le minuteur redéploie l'ancienne version (test T10), la base est conservée. |

[Retour AP 2](README.md)
