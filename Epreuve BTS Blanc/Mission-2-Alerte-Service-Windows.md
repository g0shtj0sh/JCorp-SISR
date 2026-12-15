# Mission 2 - Alerte « Service Windows arrêté »

**État : à faire.**

Objectif : une **seule** règle d'alerte pour tous les serveurs Windows supervisés (DC01 et DC02), dont le message Discord nomme le serveur et le service touchés. Le spouleur d'impression (Spooler) sert de test, car on peut l'arrêter sans risque (le sujet interdit d'arrêter un service AD ou DNS).

## Prévu
1. **Services surveillés** : ajouter `Spooler` à la liste des services surveillés sur DC01 (en plus de NTDS, DNS, DHCPServer, Netlogon, Kdc, W32Time).
2. **Grafana** → *Alerting* → *Alert rules* → *New alert rule* « Service Windows arrêté », dossier `JCorp` : la requête lit l'état des services (`windows_service_state`) de **tous** les serveurs du job `windows` et se déclenche quand un service surveillé n'est plus « running ».
3. **Message Discord** : il reprend les étiquettes de la mesure, `instance` (le serveur) et `name` (le service).
4. **Test** : arrêter le Spooler sur DC01 → l'alerte arrive sur Discord → redémarrer le Spooler → message de résolution.

## Réalisé

*À compléter.*

## Vérifié
- [ ] Arrêt du Spooler sur DC01.
- [ ] Alerte Discord qui nomme le serveur (JCORP-DC01) et le service (Spooler).
- [ ] Message de résolution après le redémarrage.

*Captures à ajouter.*
