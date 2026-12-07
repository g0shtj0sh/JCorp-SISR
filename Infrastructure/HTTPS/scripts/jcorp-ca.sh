#!/bin/bash
# jcorp-ca.sh - Autorité de certification interne de JCorp (sur JCORP-SRV01, en root).
#   ./jcorp-ca.sh init                      crée l'autorité racine « JCorp Root CA » (une seule fois, 10 ans)
#   ./jcorp-ca.sh cert NOM nom1 nom2 ...    crée NOM.key + NOM.crt valable pour les noms DNS donnés (825 jours)
#   ./jcorp-ca.sh signe NOM demande.csr     signe une demande faite ailleurs (clé restée sur la machine) -> NOM.crt
# La clé de l'autorité (jcorp-ca.key) ne quitte jamais ce dossier ; seul jcorp-ca.crt (public) est diffusé.
set -euo pipefail
cd /root/jcorp-ca 2>/dev/null || { mkdir -m 700 /root/jcorp-ca; cd /root/jcorp-ca; }
umask 077
case "${1:-}" in
init)
  [ -f jcorp-ca.key ] && { echo "L'autorité existe déjà"; exit 1; }
  openssl req -x509 -newkey rsa:4096 -sha256 -days 3650 -nodes \
    -keyout jcorp-ca.key -out jcorp-ca.crt -subj "/C=FR/O=JCorp/CN=JCorp Root CA" \
    -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign,cRLSign"
  chmod 644 jcorp-ca.crt
  openssl x509 -in jcorp-ca.crt -noout -subject -enddate -fingerprint -sha1 ;;
cert)
  nom=$2; shift 2; san=$(printf 'DNS:%s,' "$@"); san=${san%,}
  openssl req -newkey rsa:2048 -nodes -keyout "$nom.key" -out "$nom.csr" -subj "/O=JCorp/CN=$1"
  printf 'subjectAltName=%s\nbasicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature,keyEncipherment\nextendedKeyUsage=serverAuth\n' "$san" > "$nom.ext"
  openssl x509 -req -in "$nom.csr" -CA jcorp-ca.crt -CAkey jcorp-ca.key -CAcreateserial \
    -days 825 -sha256 -extfile "$nom.ext" -out "$nom.crt"
  rm -f "$nom.csr" "$nom.ext"
  openssl x509 -in "$nom.crt" -noout -subject -enddate -ext subjectAltName ;;
signe)
  # La demande (CSR) vient d'une autre machine, par exemple un contrôleur de domaine (certreq) :
  # sa clé privée n'arrive jamais ici. On reprend les noms DNS écrits dans la demande.
  nom=$2; csr=$3
  openssl req -in "$csr" -noout -verify
  san=$(openssl req -in "$csr" -noout -text | grep -A1 "Subject Alternative Name" | tail -n 1 | tr -d ' ')
  [ -n "$san" ] || { echo "La demande ne contient aucun nom DNS"; exit 1; }
  printf 'subjectAltName=%s\nbasicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature,keyEncipherment\nextendedKeyUsage=serverAuth\n' "$san" > "$nom.ext"
  openssl x509 -req -in "$csr" -CA jcorp-ca.crt -CAkey jcorp-ca.key -CAcreateserial \
    -days 825 -sha256 -extfile "$nom.ext" -out "$nom.crt"
  rm -f "$nom.ext"; chmod 644 "$nom.crt"
  openssl x509 -in "$nom.crt" -noout -subject -enddate -ext subjectAltName ;;
*) sed -n 2,6p "$0"; exit 1 ;;
esac
