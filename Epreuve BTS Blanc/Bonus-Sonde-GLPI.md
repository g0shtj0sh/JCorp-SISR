# Bonus - Sonde Blackbox sur GLPI et alerte « GLPI injoignable »

**État : partiellement fait.** L'alerte « GLPI injoignable » est créée dans Grafana (dossier JCorp, envoi Discord, déclenchement si `probe_success{job="glpi-site"}` vaut 0 pendant 1 minute). La sonde n'est pas encore ajoutée dans Prometheus : la règle affiche donc **No data** (aucune mesure `glpi-site` pour l'instant), ce qui confirme qu'elle attend la sonde.

![Règle GLPI injoignable en attente de la sonde](images/19-grafana-alerte-glpi-injoignable.png)

**Point de blocage :** plus d'accès au système de JCORP-SRV01 en fin d'épreuve : l'agent QEMU de la VM ne répond plus et la connexion en console est refusée.

**Piste de résolution :** retrouver l'accès (mot de passe du compte local réinitialisé depuis le menu GRUB en mode de dépannage, ou relance du service `qemu-guest-agent`), puis dupliquer le job `checkpoint-site` de `/etc/prometheus/prometheus.yml` en `glpi-site` avec la cible `https://glpi.ad.jcorp/`, contrôler avec `promtool` et redémarrer Prometheus. L'alerte fonctionnera alors sans autre modification.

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
