# Captures — AP 2

Ce dossier accompagne la [procédure de déploiement de Checkpoint](../Deploiement-Checkpoint.md). Les captures de la plateforme elle-même sont dans le [dossier Dokploy](../../Infrastructure/Dokploy/images/README.md).

| Fichier | Contenu | État |
| --- | --- | --- |
| `01-depot-github-checkpoint.png` | Dépôt g0shtj0sh/checkpoint créé, public, branche main | **Produite** |
| `02-clone-depot.png` | Clonage du dépôt sur le poste | **Produite** |
| `03-incident-politique-execution.png` | Incident : npx bloqué par la politique d'exécution PowerShell | **Produite** |
| `04-create-next-app.png` | Création du projet Next.js, choix recommandés | **Produite** |
| `05-create-next-app-succes.png` | Projet créé, aucune vulnérabilité | **Produite** |
| `06-npm-run-dev.png` | Serveur de développement Next.js 16.4.6 | **Produite** |
| `07-page-next-localhost.png` | Page par défaut sur localhost:3000 | **Produite** |
| `08-git-status.png` | État du dépôt avant le premier commit | **Produite** |
| `09-premier-commit-push.png` | Commit ad862ff envoyé (identité du poste masquée) | **Produite** |
| `10-dokploy-application-creee.png` | Application checkpoint-site créée dans Dokploy | **Produite** |
| `11-dokploy-provider-github.png` | Source GitHub, branche main, déclenchement On Push | **Produite** |
| `12-build-node18-avertissements.png` | Incident : build lancé avec Node 18 (EBADENGINE) | **Produite** |
| `13-build-echec-node18.png` | Incident : échec du build Nixpacks | **Produite** |
| `14-correctif-node22-push.png` | engines.node = 22.x vérifié, commit 4882a99 envoyé | **Produite** |
| `15-services-checkpoint-verts.png` | Site et base en service dans le projet | **Produite** |
| `16-dns-enregistrement-checkpoint.png` | Enregistrement A checkpoint.ad.jcorp créé sur le DC | **Produite** |
| `17-dns-resolution-checkpoint.png` | Résolution de checkpoint.ad.jcorp en 10.2.101.154 | **Produite** |
| `18-dokploy-domaine-formulaire.png` | Domaine checkpoint.ad.jcorp, port 3000, HTTPS désactivé | **Produite** |
| `19-dokploy-domaine-actif.png` | Domaine actif dans Dokploy | **Produite** |
| `20-site-vm701-checkpoint-ad-jcorp.png` | Site ouvert depuis la VM 701 par son nom DNS | **Produite** |
| `21-nrpt-poste-administration.png` | Règle NRPT `.ad.jcorp` vers le DNS de l'AD, nom résolu | **Produite** |
| `22-site-depuis-poste-administration.png` | Site ouvert depuis le poste d'administration | **Produite** |
| `23-variable-database-url-masquee.png` | Variable `DATABASE_URL` saisie et masquée dans Dokploy | **Produite** |
| `24-git-status-v020.png` | État du dépôt avant l'envoi du catalogue | **Produite** |
| `25-aucun-secret-dans-le-code.png` | `git grep "postgresql://"` ne trouve rien dans le code | **Produite** |
| `26-commit-push-v020.png` | Commit `42b16c1` : catalogue, fiches et formulaire envoyés | **Produite** |
| `27-t04-catalogue-depuis-la-base.png` | T04 : liste des jeux et prix lus en base | **Produite** |
| `28-t04-fiche-minecraft.png` | T04 : fiche Minecraft à 6,99 € | **Produite** |
| `29-t05-formulaire-rempli.png` | T05 : formulaire rempli avec des données fictives | **Produite** |
| `30-t05-confirmation.png` | T05 : confirmation, référence CP-B0E995A7 | **Produite** |
| `31-t06-erreurs-formulaire.png` | T06 : erreurs sous les champs, demande refusée | **Produite** |
| `32-t08-version-1-1-0-en-ligne.png` | T08 : version 1.1.0 en pied de page après le commit b501bd0 | **Produite** |
| `33-t10-retour-version-1-0-0.png` | T10 : version 1.0.0 rétablie par git revert | **Produite** |
| `34-commande-cases-et-bouton-legal.png` | Commande refusée sans les cases, puis cases cochées et bouton conforme | **Produite** |
| `35-paiement-simule.png` | Page de paiement simulé | **Produite** |
| `36-commande-confirmee.png` | Commande payée, numéro de facture | **Produite** |
| `37-espace-client-accueil.png` | Accueil de l'espace client | **Produite** |
| `38-panel-serveur-console.png` | Panel du serveur : console et ressources | **Produite** |
| `39-cgv.png` | Conditions générales de vente | **Produite** |
| `40-ticket-conversation.png` | Conversation d'un ticket de support | **Produite** |
| `41-serveur-creation-apres-achat.png` | Préparation d'un vrai serveur Minecraft juste après l'achat | **Produite** |
| `42-panel-console-reelle.png` | Console réelle : commande say affichée en jeu, réponse de list | **Produite** |
| `43-liste-serveurs-reels.png` | Liste des serveurs réels du compte de démonstration | **Produite** |
| `64-t12-discord-alerte.png` | T12 : alerte « Site Checkpoint injoignable » reçue dans le salon Discord | **Produite** |
| `65-t12-discord-resolue.png` | T12 : message de résolution reçu après la relance du site | **Produite** |
| `66-t14-client-minecraft.png` | T14 : mon client Minecraft connecté au serveur, joueur visible dans la console du panel | **Produite** |
| `67-t03-site-https-poste701.png` | T03 : `https://checkpoint.ad.jcorp` dans Edge sur le poste 701, cadenas sans avertissement | **Produite** |
| `68-t03-poste702-avant.png` | T03 : Firefox sur le poste Debian 702 avant correction, « Non sécurisé » | **Produite** |
| `69-t03-poste702-apres.png` | T03 : Firefox sur le poste 702 après correction, « Connexion sécurisée, vérifiée par JCorp » | **Produite** |

## Règles retenues

Format PNG, nom en minuscules avec des tirets, résultat visible sur la capture, légende décrivant ce qu'elle prouve. Mots de passe, jetons et données personnelles inutiles masqués avant publication. Une liste de captures prévues ne vaut pas validation.

[Retour à la procédure](../Deploiement-Checkpoint.md) · [Retour AP 2](../README.md)
