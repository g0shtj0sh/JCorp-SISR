# Contrainte - Snapshots de JCORP-DC02 et JCORP-SRV01

**État : à faire.**

Un snapshot est une « photo » de la VM à un instant donné : si une modification casse quelque chose, je reviens à l'état d'avant en une minute.

## Prévu
1. Proxmox (`https://100.66.20.118:8006`), VM **703 JCORP-DC02** → *Snapshots* → *Take Snapshot*, nom `avant_E6_blanc`, sans la mémoire vive (plus rapide, la VM continue de tourner).
2. Même chose pour la VM **705 JCORP-SRV01**.
3. Vérifier que les deux snapshots apparaissent dans la liste.

> DC02 est un contrôleur de domaine : revenir à un snapshot d'un DC est sensible (réplication AD). Windows Server 2022 le détecte grâce à l'identifiant de génération de la VM ; je ne l'utiliserais qu'en dernier recours.

## Réalisé

*À compléter.*

## Vérifié

*À compléter (captures des deux listes de snapshots).*
