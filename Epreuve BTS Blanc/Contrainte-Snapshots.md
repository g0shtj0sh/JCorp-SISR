# Contrainte - Snapshots de JCORP-DC02 et JCORP-SRV01

**État : réalisé et vérifié le 15/12/2026 (14 h 14 - 14 h 16).**

Un snapshot est une « photo » de la VM à un instant donné : si une modification casse quelque chose, je reviens à l'état d'avant en une minute.

## Prévu
1. Proxmox (`https://100.66.20.118:8006`), VM **703 JCORP-DC02** → *Snapshots* → *Take Snapshot*, nom `avant_E6_blanc`, sans la mémoire vive (plus rapide, la VM continue de tourner).
2. Même chose pour la VM **705 JCORP-SRV01**.
3. Vérifier que les deux snapshots apparaissent dans la liste.

> DC02 est un contrôleur de domaine : revenir à un snapshot d'un DC est sensible (réplication AD). Windows Server 2022 le détecte grâce à l'identifiant de génération de la VM ; je ne l'utiliserais qu'en dernier recours.

## Réalisé

Snapshot `avant_E6_blanc` (sans RAM, description « Avant épreuve E6 BTS blanc ») pris depuis l'interface Proxmox sur la VM 703, puis sur la VM 705.

![Création du snapshot de JCORP-DC02](images/01-snapshot-dc02-creation.png)

## Vérifié

Les deux tâches se terminent par **TASK OK** : un volume `snap_…_avant_E6_blanc` est créé pour chaque disque de la VM (3 disques pour DC02 : système, EFI et TPM ; 1 pour SRV01).

![Snapshot de JCORP-DC02 : TASK OK](images/02-snapshot-dc02-task-ok.png)

![Snapshot de JCORP-SRV01 : TASK OK](images/03-snapshot-srv01-task-ok.png)

Les avertissements `thin pool` concernent le stockage partagé de la classe (la somme des disques déclarés dépasse la taille réelle, ce qui est normal en allocation dynamique) : ils n'empêchent pas le snapshot.
