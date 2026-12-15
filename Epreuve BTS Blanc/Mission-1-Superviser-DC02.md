# Mission 1 - Superviser JCORP-DC02

**État : réalisé et vérifié le 15/12/2026 (14 h 20 - 14 h 50).**

Objectif : que JCORP-DC02 (`10.2.101.151`) soit surveillé comme JCORP-DC01, pour qu'une panne du DNS sur DC02 ne passe plus inaperçue.

## Prévu
1. **Sur DC02** : installer Windows Exporter 0.31.3 (même version que DC01), avec les collecteurs `ad` et `dns` en plus des collecteurs de base (processeur, mémoire, disque, réseau, services).
2. **Pare-feu de DC02** : n'autoriser le port `9182` (celui de Windows Exporter) que depuis JCORP-SRV01 (`10.2.101.153`). L'installateur peut créer sa propre règle ouverte à tous : je la vérifie et je la restreins.
3. **Prometheus sur SRV01** : ajouter la cible `10.2.101.151:9182` (adresse de DC02 : port de Windows Exporter) dans le job `windows` de `/etc/prometheus/prometheus.yml`, avec le libellé `instance: JCORP-DC02`, contrôler le fichier avec `promtool`, puis redémarrer Prometheus.
4. **Grafana** : ajouter DC02 au tableau de bord *JCorp - Supervision de l'infrastructure*.

## Réalisé

1. **Windows Exporter 0.31.3** téléchargé sur DC02 puis installé avec les collecteurs `ad,cpu,dns,logical_disk,memory,net,os,service,system`. L'assistant graphique ne permet pas de choisir les collecteurs : je lance donc le MSI depuis PowerShell avec `ENABLED_COLLECTORS`.

   **Incident :** la console Proxmox ne transmet pas la touche `\`, le chemin du fichier était donc faux et `msiexec` affichait son aide. **Correction :** je me place d'abord dans le dossier (`cd $env:USERPROFILE/Downloads`), puis je lance `msiexec /i windows_exporter-0.31.3-amd64.msi …` avec le nom seul.

   ![Installation de Windows Exporter terminée](images/04-dc02-installation-windows-exporter.png)

   Contrôle : service `windows_exporter` en cours d'exécution ; la page `/metrics` contient 111 mesures `windows_ad_*` et 56 mesures `windows_dns_*`.

2. **Pare-feu de DC02** (`wf.msc`) : l'installateur n'a créé aucune règle, le port était donc fermé à tous. Nouvelle règle entrante *Windows Exporter* : TCP 9182, autoriser, puis onglet **Étendue** → adresse distante **10.2.101.153** (SRV01) seulement.

   ![Règle sur le port 9182](images/05-dc02-pare-feu-port-9182.png)

   ![Étendue : SRV01 seul autorisé](images/06-dc02-pare-feu-etendue-srv01.png)

3. **Prometheus sur SRV01** : sauvegarde du fichier (`/root/prometheus.yml.avant-e6-blanc`), puis ajout de la cible dans le job `windows` de `/etc/prometheus/prometheus.yml` :

   ```yaml
         - targets: ['10.2.101.151:9182']
           labels:
             instance: JCORP-DC02
   ```

   `promtool check config` → `SUCCESS`, puis redémarrage de Prometheus.

4. **Grafana** : DC02 apparaît tout seul dans *Ressources des machines* (les panneaux lisent tout le job `windows`). J'ajoute une section **« DNS - JCORP-DC02 (second contrôleur) »** (trafic DNS, anomalies, mises à jour dynamiques, requêtes sur 24 h).

   **Problème évité :** les panneaux DNS/DHCP existants faisaient la **somme** de toutes les machines ; avec DC02, la section DC01 aurait additionné les deux serveurs. Je les filtre sur `instance="JCORP-DC01"`, et la nouvelle section sur `instance="JCORP-DC02"`.

## Vérifié
- [x] Cible JCORP-DC02 « UP » dans Prometheus (job `windows`, 2/2 up).

  ![Cible JCORP-DC02 UP](images/07-prometheus-cible-dc02-up.png)

- [x] Mesures de DC02 visibles dans Grafana (processeur 37,5 %, mémoire 50,1 %, disque C: 50,5 % au moment de la capture).

  ![DC02 dans Ressources des machines](images/08-grafana-ressources-dc02.png)

  ![Section DNS de JCORP-DC02](images/09-grafana-section-dns-dc02.png)

  ![Historique des versions du tableau](images/10-grafana-versions-tableau.png)

- [x] Port 9182 : seule l'adresse de SRV01 est autorisée par la règle (étendue ci-dessus) ; SRV01 lit bien les mesures (cible UP).
