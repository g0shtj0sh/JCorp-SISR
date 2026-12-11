#!/bin/bash
# Mise a jour GLPI 11.0.13 -> 11.0.14 sur JCORP-SRV01 (sauvegarde base + fichiers avant)
set -e
V=11.0.14; G=/var/www/glpi; A=/var/www/glpi-11.0.13
DB=$(php -r 'include "/var/www/glpi/config/config_db.php"; $c=new DB(); echo $c->dbdefault;' 2>/dev/null || echo glpi)
mysqldump --single-transaction "$DB" | gzip > /root/glpi-avant-$V.sql.gz
tar -czf /root/glpi-11.0.13-fichiers.tgz -C /var/www glpi
cd /tmp && rm -rf glpi-maj && mkdir glpi-maj && cd glpi-maj
curl -sSLf -o glpi.tgz https://github.com/glpi-project/glpi/releases/download/$V/glpi-$V.tgz
tar -xzf glpi.tgz
systemctl stop apache2
mv $G $A && mv /tmp/glpi-maj/glpi $G
for d in config files marketplace plugins; do rm -rf $G/$d; cp -a $A/$d $G/$d; done
chown -R www-data:www-data $G
sudo -u www-data php $G/bin/console db:update --no-interaction
systemctl start apache2
rm -rf /tmp/glpi-maj
echo "GLPI_OK base=$DB"
