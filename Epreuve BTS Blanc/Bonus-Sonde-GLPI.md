# Bonus - Sonde Blackbox sur GLPI et alerte « GLPI injoignable »

**État : non fait (manque de temps).** Point de blocage : le temps, l'heure étant consacrée aux missions prioritaires. Piste de résolution : celle décrite ci-dessous (environ 7 minutes).

Blackbox Exporter teste un service **de l'extérieur**, comme un utilisateur : il ouvre l'adresse et vérifie la réponse. Il surveille déjà le site Checkpoint et les certificats LDAPS.

## Prévu
1. **Prometheus sur SRV01** : un job `glpi-site`, construit comme `checkpoint-site`, avec la cible `https://glpi.ad.jcorp/` (module HTTP), contrôle `promtool`, redémarrage de Prometheus.
2. **Grafana** : alerte « GLPI injoignable » quand `probe_success{job="glpi-site"}` vaut 0 pendant 1 minute, vers Discord.

## Réalisé

*À compléter.*

## Vérifié
- [ ] Sonde GLPI « UP » dans Prometheus.
- [ ] Règle « GLPI injoignable » visible dans Grafana.

*Captures à ajouter.*
