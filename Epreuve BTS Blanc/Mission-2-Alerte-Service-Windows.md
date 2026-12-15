# Mission 2 - Alerte « Service Windows arrêté »

**État : réalisé et vérifié le 15/12/2026 (14 h 55 - 15 h 05).**

Objectif : une **seule** règle d'alerte pour tous les serveurs Windows supervisés (DC01 et DC02), dont le message Discord nomme le serveur et le service touchés. Le spouleur d'impression (Spooler) sert de test, car on peut l'arrêter sans risque (le sujet interdit d'arrêter un service AD ou DNS).

## Prévu
1. **Services surveillés** : ajouter `Spooler` à la liste des services surveillés sur DC01 (en plus de NTDS, DNS, DHCPServer, Netlogon, Kdc, W32Time).
2. **Grafana** → *Alerting* → *Alert rules* → *New alert rule* « Service Windows arrêté », dossier `JCorp` : la requête lit l'état des services (`windows_service_state`) de **tous** les serveurs du job `windows` et se déclenche quand un service surveillé n'est plus « running ».
3. **Message Discord** : il reprend les étiquettes de la mesure, `instance` (le serveur) et `name` (le service).
4. **Test** : arrêter le Spooler sur DC01 → l'alerte arrive sur Discord → redémarrer le Spooler → message de résolution.

## Réalisé

Règle **« Service Windows arrêté »** dans Grafana (dossier `JCorp`, groupe `services-windows`, évaluée toutes les 30 s, en attente 1 min, point de contact *Discord JCorp*) :

```
windows_service_state{job="windows",state="running",name=~"NTDS|DNS|DHCPServer|Netlogon|Kdc|W32Time"}
or windows_service_state{job="windows",instance="JCORP-DC01",state="running",name="Spooler"}
```

- La 1re partie surveille les services essentiels sur **tous** les serveurs du job `windows` (DC01 et DC02) : une seule règle, une instance d'alerte par serveur et par service (12 instances).
- La 2e partie ajoute le **Spooler sur DC01** aux services surveillés.
- Condition : valeur **inférieure à 1** (un service arrêté vaut 0).
- Message : `Service {{ $labels.name }} arrêté sur {{ $labels.instance }}` : les étiquettes de la mesure donnent le service et le serveur.

![Règle Service Windows arrêté](images/11-regle-service-windows-arrete.png)

**Écart au plan :** l'ancienne règle « Service AD arrêté » (fichier de provisioning `/etc/grafana/provisioning/alerting/jcorp-alertes.yaml` sur SRV01) surveille encore NTDS, DNS, DHCPServer, Netlogon, Kdc et W32Time. Pour qu'il ne reste qu'**une seule** règle, il faut la retirer de ce fichier puis redémarrer Grafana : non fait pendant l'épreuve, faute de temps.

## Vérifié
- [x] Arrêt du Spooler sur DC01 (`services.msc`). Aucun service AD ou DNS arrêté.

  ![Arrêt du Spooler](images/12-dc01-arret-spooler.png)

- [x] Alerte Discord **FIRING** à 14 h 59 : `instance = JCORP-DC01`, `name = Spooler`, « Service Spooler arrêté sur JCORP-DC01 ».

  ![Alerte Discord](images/13-discord-alerte-spooler.png)

- [x] Message **RESOLVED** après le redémarrage du Spooler.

  ![Résolution Discord](images/14-discord-resolution-spooler.png)
