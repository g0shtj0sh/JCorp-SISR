# Épreuve BTS blanc - E6 (15 décembre 2026)

Épreuve E6 *Administration des systèmes et des réseaux* (BTS blanc, Nexa Digital School), support : **réalisation n° 1**, gestion de parc GLPI et supervision Prometheus/Grafana de l'infrastructure JCorp. Durée de réalisation : 1 heure.

## Sujet (recopié)

**Contexte.** JCorp a deux contrôleurs de domaine, mais seul JCORP-DC01 est supervisé. Si le DNS tombe sur JCORP-DC02, personne n'est prévenu. Côté support, les tickets concernant les serveurs arrivent sans attribution et attendent qu'un technicien les prenne.

**Travail demandé**
1. Superviser JCORP-DC02 : installer Windows Exporter avec les collecteurs AD et DNS, n'autoriser le port 9182 que depuis JCORP-SRV01, ajouter la cible dans Prometheus, puis ajouter DC02 au tableau de bord JCorp.
2. Créer une règle d'alerte unique « Service Windows arrêté », valable pour tous les serveurs Windows supervisés, dont le message Discord indique le serveur et le service touchés. Ajouter le spouleur d'impression (Spooler) aux services surveillés sur DC01 et s'en servir pour tester la règle.
3. Dans GLPI, créer la catégorie de ticket « Serveurs » et une règle métier : tout ticket de cette catégorie est attribué automatiquement au groupe des techniciens, avec une priorité haute.

**Bonus :** ajouter une sonde Blackbox sur https://glpi.ad.jcorp et une alerte « GLPI injoignable ».

**Contraintes :** faire un snapshot de JCORP-DC02 et de JCORP-SRV01 avant de commencer. Aucun service AD ou DNS ne doit être arrêté pour les tests.

**À présenter :** la cible DC02 à l'état UP dans Prometheus et ses mesures dans Grafana ; l'arrêt du spouleur sur DC01, l'alerte Discord qui nomme le serveur et le service, puis le message de résolution ; un ticket créé par un salarié dans la catégorie « Serveurs », attribué et priorisé sans intervention.

## Ordre de traitement retenu

Règle : d'abord ce qui bloque l'entreprise (urgent), puis la sécurité, puis les demandes, puis les améliorations.

| Rang | Tâche | Priorité | Pourquoi | Durée prévue | État |
|---|---|---|---|---|---|
| 1 | [Contrainte : snapshots](Contrainte-Snapshots.md) | Sécurité | imposé avant toute modification, permet de revenir en arrière | ~3 min | Fait |
| 2 | [Mission 1 : superviser JCORP-DC02](Mission-1-Superviser-DC02.md) | Urgent | une panne DNS sur DC02 passerait inaperçue ; les missions 2 et bonus s'appuient dessus | ~20 min | Fait |
| 3 | [Mission 2 : alerte « Service Windows arrêté »](Mission-2-Alerte-Service-Windows.md) | Urgent | être prévenu d'une panne de service, sur tous les serveurs Windows | ~15 min | Fait (1 écart) |
| 4 | [Mission 3 : GLPI, catégorie « Serveurs »](Mission-3-GLPI-Categorie-Serveurs.md) | Demande | les tickets attendent mais rien n'est en panne | ~10 min | Fait |
| 5 | [Bonus : sonde GLPI](Bonus-Sonde-GLPI.md) | Amélioration | facultatif, seulement s'il reste du temps | ~7 min | Partiel (alerte prête, sonde bloquée) |

Chaque tâche est documentée avec ce qui était **prévu**, ce que j'ai **réalisé**, et ce que j'ai **vérifié** (capture à l'appui). Une tâche non terminée est présentée avec son point de blocage et la piste de résolution envisagée.
