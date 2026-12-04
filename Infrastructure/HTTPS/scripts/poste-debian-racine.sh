#!/bin/bash
# Fait approuver l'autorité interne « JCorp Root CA » par un poste Debian (système + Firefox).
# Usage (en root, sur le poste) : bash poste-debian-racine.sh /chemin/vers/jcorp-ca.crt
# Le fichier jcorp-ca.crt est le certificat PUBLIC de l'autorité (jamais sa clé privée).
set -e
SRC=${1:?usage: $0 jcorp-ca.crt}

# 1. Magasin du système (curl, wget, apt, openssl...) : un .crt dans ce dossier, puis update-ca-certificates
install -m 644 "$SRC" /usr/local/share/ca-certificates/jcorp-ca.crt
update-ca-certificates

# 2. Firefox ne lit pas ce magasin : il a le sien. Une règle d'entreprise lui fait installer la racine
#    pour tous les comptes du poste (locaux et AD), au démarrage de Firefox.
mkdir -p /etc/firefox/policies
cat > /etc/firefox/policies/policies.json <<'J'
{
  "policies": {
    "Certificates": {
      "Install": ["/usr/local/share/ca-certificates/jcorp-ca.crt"]
    }
  }
}
J
chmod 644 /etc/firefox/policies/policies.json

# 3. Contrôle : doit afficher « Verify return code: 0 (ok) »
echo | openssl s_client -connect checkpoint.ad.jcorp:443 -servername checkpoint.ad.jcorp -verify_return_error 2>&1 | grep 'Verify return'
echo "Fermer puis rouvrir Firefox pour qu'il lise la règle."
