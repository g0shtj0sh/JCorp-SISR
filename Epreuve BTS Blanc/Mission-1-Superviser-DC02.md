# Mission 1 - Superviser JCORP-DC02

**État : à faire.**

Objectif : que JCORP-DC02 (`10.2.101.151`) soit surveillé comme JCORP-DC01, pour qu'une panne du DNS sur DC02 ne passe plus inaperçue.

## Prévu
1. **Sur DC02** : installer Windows Exporter 0.31.3 (même version que DC01), avec les collecteurs `ad` et `dns` en plus des collecteurs de base (processeur, mémoire, disque, réseau, services).
2. **Pare-feu de DC02** : n'autoriser le port `9182` (celui de Windows Exporter) que depuis JCORP-SRV01 (`10.2.101.153`). L'installateur peut créer sa propre règle ouverte à tous : je la vérifie et je la restreins.
3. **Prometheus sur SRV01** : ajouter la cible `10.2.101.151:9182` (adresse de DC02 : port de Windows Exporter) dans le job `windows` de `/etc/prometheus/prometheus.yml`, avec le libellé `instance: JCORP-DC02`, contrôler le fichier avec `promtool`, puis redémarrer Prometheus.
4. **Grafana** : ajouter DC02 au tableau de bord *JCorp - Supervision de l'infrastructure*.

## Réalisé

*À compléter.*

## Vérifié
- [ ] Cible JCORP-DC02 « UP » dans Prometheus.
- [ ] Mesures de DC02 visibles dans Grafana.
- [ ] Port 9182 refusé depuis une autre machine que SRV01.

*Captures à ajouter.*
