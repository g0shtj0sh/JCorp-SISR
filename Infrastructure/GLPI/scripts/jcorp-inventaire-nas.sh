#!/bin/bash
# Inventaire SNMP du NAS TrueNAS (JCORP-NAS01, 10.2.101.152) envoyé à GLPI.
# Le NAS est un système fermé : pas d'agent GLPI dessus, on l'interroge par SNMP v2c (lecture seule).
# La communauté SNMP est lue dans un fichier réservé à root, jamais écrite dans ce script.
set -euo pipefail
NAS=10.2.101.152
COMMU=$(cat /etc/glpi-agent/snmp-nas.secret)
FICHIER=/var/lib/glpi-agent/nas-inventaire.xml
glpi-netinventory --host "$NAS" --credentials "version:2c,community:$COMMU" --type NETWORKING > "$FICHIER"
# Le NAS n'est pas un switch : sa liste de voisins (table ARP) ferait croire à GLPI
# qu'un « Hub » est branché sur son port. On retire ce bloc avant l'envoi.
sed -i '/<CONNECTIONS>/,/<\/CONNECTIONS>/d' "$FICHIER"
glpi-injector -f "$FICHIER" -u http://10.2.101.153/front/inventory.php -x
echo "$(date '+%F %T') inventaire du NAS envoyé à GLPI"
