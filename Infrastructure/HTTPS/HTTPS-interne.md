# HTTPS interne : autorité de certification JCorp

**Réalisé et vérifié le 4 décembre 2026 (test T03 de l'AP 2).** Les quatre sites internes de JCorp répondent en HTTPS avec un certificat reconnu par les machines du domaine, et `http://` redirige vers `https://` :

| Adresse | Service | Machine | Qui reçoit le HTTPS |
| --- | --- | --- | --- |
| `https://checkpoint.ad.jcorp` | site Checkpoint | `JCORP-APP01` (10.2.101.154) | Traefik (le proxy de Dokploy) |
| `https://dokploy.ad.jcorp` | interface de Dokploy | `JCORP-APP01` | Traefik |
| `https://glpi.ad.jcorp` | GLPI | `JCORP-SRV01` (10.2.101.153) | Apache |
| `https://grafana.ad.jcorp` | Grafana | `JCORP-SRV01` | Apache, qui transmet à Grafana (port 3000) |

## Pourquoi une autorité de certification à moi

Let's Encrypt ne délivre un certificat que pour un nom public qu'il peut vérifier sur Internet. `ad.jcorp` n'existe que dans mon labo : c'est impossible. Un certificat auto-signé par site déclencherait l'avertissement « connexion non sécurisée » sur chaque poste. J'ai donc fait comme une entreprise : **une autorité racine interne, « JCorp Root CA »**, qui signe les certificats des serveurs, et que tous les ordinateurs du domaine approuvent grâce à l'Active Directory.

```mermaid
flowchart LR
  CA["JCorp Root CA<br/>(SRV01, clé privée gardée)"] -- signe --> C1["certificat APP01<br/>checkpoint + dokploy"]
  CA -- signe --> C2["certificat SRV01<br/>glpi + grafana"]
  CA -- "certificat public publié<br/>dans l'AD (certutil)" --> AD["Active Directory"]
  AD -- "stratégie de groupe<br/>automatique" --> P["postes et serveurs<br/>du domaine"]
  P -- "https:// : certificat reconnu" --> C1
```

**Choix écarté : AD CS** (le rôle « Services de certificats » de Windows Server). C'est la solution Microsoft, mais l'installer sur un contrôleur de domaine est déconseillé, et une VM de plus prendrait de la mémoire au labo partagé. OpenSSL fait le même travail en quelques commandes que je peux expliquer ligne par ligne.

## Étape 1 — Créer l'autorité et les certificats (sur JCORP-SRV01)

Script : [`scripts/jcorp-ca.sh`](scripts/jcorp-ca.sh), copié dans `/usr/local/sbin/`. Tout est rangé dans `/root/jcorp-ca/` (droits 700 : seul root y entre).

```bash
jcorp-ca.sh init                                              # autorité racine, 10 ans
jcorp-ca.sh cert app01 checkpoint.ad.jcorp dokploy.ad.jcorp   # certificat de JCORP-APP01
jcorp-ca.sh cert srv01 glpi.ad.jcorp grafana.ad.jcorp         # certificat de JCORP-SRV01
jcorp-ca.sh signe dc01 dc01.csr                               # 7/12 : LDAPS de JCORP-DC01 (demande faite sur le DC)
jcorp-ca.sh signe dc02 dc02.csr                               # 7/12 : LDAPS de JCORP-DC02
```

Le mode `signe` a été ajouté le 7 décembre 2026 pour le LDAPS des contrôleurs de domaine ([GLPI, étape 11, 2 bis](../GLPI/GLPI.md)). La demande (CSR) est créée sur le DC par `certreq`, donc **la clé privée du DC ne passe jamais par SRV01**. Le script reprend les noms DNS écrits dans la demande.

Ce que font les commandes `openssl` du script :

| Commande | Rôle |
| --- | --- |
| `openssl req -x509 -newkey rsa:4096 … -addext basicConstraints=critical,CA:TRUE` | crée la clé de l'autorité (4096 bits) et son certificat **auto-signé**, marqué « autorité » (CA:TRUE), valable 10 ans |
| `openssl req -newkey rsa:2048 … -subj /CN=checkpoint.ad.jcorp` | crée la clé d'un serveur et une **demande de certificat** (CSR) |
| `openssl x509 -req -CA jcorp-ca.crt -CAkey jcorp-ca.key -extfile …` | l'autorité **signe** la demande ; l'extension `subjectAltName` liste les noms couverts (les navigateurs ne lisent que celle-ci), `extendedKeyUsage=serverAuth` limite le certificat aux serveurs web |

**Résultat observé :** `CN=JCorp Root CA`, valable jusqu'au 1er décembre 2036, empreinte SHA-1 `10:E6:27:F5:…:71:94` ; certificats serveurs valables jusqu'au 8 mars 2029 (825 jours).

**Sécurité :** la clé `jcorp-ca.key` ne quitte jamais SRV01. Quiconque la volerait pourrait fabriquer un faux certificat accepté par tout le domaine ; en entreprise, elle serait sur une machine éteinte hors réseau (autorité « hors ligne ») ou dans un HSM.

## Étape 2 — HTTPS sur JCORP-APP01 (Traefik)

Dokploy publie ses sites par **Traefik**, qui lit tout fichier `.yml` déposé dans `/etc/dokploy/traefik/dynamic/` et le recharge seul, sans redémarrage. J'y ai ajouté [`config/jcorp-https.yml`](config/jcorp-https.yml) :

- `tls.certificates` : le certificat et la clé de APP01, rangés dans `/etc/dokploy/traefik/dynamic/certificates/jcorp/` (clé en droits 600) ;
- un routeur `checkpoint-https` (port 443) et un routeur `dokploy-https` ;
- deux routeurs sur le port 80 qui renvoient vers `https://` (middleware `redirect-to-https` déjà fourni par Dokploy). La priorité 1000 passe devant la route HTTP créée par Dokploy.

`tls: options: default` est indispensable : sans lui, Traefik applique le réglage par défaut de Dokploy et demande un certificat à Let's Encrypt, qui échoue.

**Écart assumé :** ce fichier est écrit à la main, à côté de la configuration de Dokploy, qui ne le modifie ni ne l'efface. Dans l'interface de Dokploy, le domaine du site reste affiché « HTTPS désactivé ». Les déploiements automatiques ne sont pas touchés : le fichier vise le service Docker du site, dont le nom ne change pas.

## Étape 3 — HTTPS sur JCORP-SRV01 (Apache)

Fichiers : [`config/glpi.conf`](config/glpi.conf), [`config/glpi-commun.conf`](config/glpi-commun.conf), [`config/grafana.conf`](config/grafana.conf).

```bash
a2enmod ssl proxy proxy_http proxy_wstunnel   # HTTPS + relais vers Grafana (dont le websocket du direct)
a2ensite grafana
apache2ctl configtest && systemctl reload apache2
```

- GLPI : `http://glpi.ad.jcorp` redirige vers `https://`. **L'adresse `http://10.2.101.153` reste en HTTP**, car l'agent GLPI de DC01 y envoie son inventaire ; la casser aurait arrêté l'inventaire.
- Grafana : Apache reçoit le HTTPS et relaie vers `127.0.0.1:3000`. Dans `/etc/grafana/grafana.ini`, `root_url = https://grafana.ad.jcorp/` : les liens des alertes Discord pointent maintenant vers la bonne adresse.

## Étape 4 — DNS et confiance dans le domaine (sur JCORP-DC01)

```powershell
Add-DnsServerResourceRecordA -ZoneName ad.jcorp -Name glpi    -IPv4Address 10.2.101.153
Add-DnsServerResourceRecordA -ZoneName ad.jcorp -Name grafana -IPv4Address 10.2.101.153
Add-DnsServerResourceRecordA -ZoneName ad.jcorp -Name dokploy -IPv4Address 10.2.101.154
certutil -dspublish -f C:\JCorp\jcorp-ca.crt RootCA   # publie le certificat de l'autorité dans l'AD
certutil -pulse                                        # applique tout de suite (sinon : au prochain gpupdate)
```

`certutil -dspublish … RootCA` range le certificat **public** de l'autorité dans la configuration de l'Active Directory. Chaque machine du domaine le recopie ensuite d'elle-même dans son magasin « Autorités de certification racines de confiance ». C'est le mécanisme prévu par Windows, mais il ne m'a pas suffi pour le poste 701 (voir plus bas) : j'ai ajouté une GPO qui pose la racine directement.

Les serveurs Linux, eux, l'approuvent par `update-ca-certificates` (fichier `/usr/local/share/ca-certificates/jcorp-ca.crt`), ce qui sert à Prometheus pour sonder le site en HTTPS.

## Vérifications du 4 décembre 2026

| Test | Résultat |
| --- | --- |
| `curl` sur APP01 et SRV01 (`ssl_verify_result`) | 0 = certificat valide pour les 4 adresses ; `http://checkpoint.ad.jcorp` → 301 vers `https://` |
| `Invoke-WebRequest` depuis **JCORP-DC01** (magasin Windows) | 200 sur les 4 adresses, sans erreur de certificat |
| `Invoke-WebRequest` depuis **JCORP-DC02** | 200 sur `checkpoint` immédiatement ; 200 sur les 3 autres après la réplication DNS (quelques minutes) |
| Magasin racine de DC01 | `CN=JCorp Root CA, O=JCorp, C=FR` présent |
| Sonde Prometheus `https://checkpoint.ad.jcorp/` | `probe_success 1`, `probe_http_ssl 1` |

### Poste 701 : « Non sécurisé » puis corrigé (4 décembre 2026)

**Prévu :** le poste 701 reçoit la racine comme les DC, grâce à `certutil -dspublish`.

**Constaté :** Edge sur le poste 701 affichait « Non sécurisé » sur `https://checkpoint.ad.jcorp`, alors que le certificat servi était correct (vérifié avec `openssl s_client` et la racine). Le poste n'approuvait donc pas encore l'autorité : la copie depuis l'AD ne se fait qu'au rafraîchissement des stratégies, et elle n'avait pas eu lieu sur ce poste.

**Correction :** GPO **`JCORP-Racine-CA`**, liée à la racine du domaine (`DC=ad,DC=jcorp`). Elle écrit le certificat de l'autorité dans `HKLM\SOFTWARE\Policies\Microsoft\SystemCertificates\Root\Certificates\10E627F59FB44C2D9407495800D13DA9D7037194` (l'empreinte SHA-1 de « JCorp Root CA »), c'est-à-dire ce que fait la console GPO dans *Configuration ordinateur > Paramètres Windows > Paramètres de sécurité > Stratégies de clé publique > Autorités de certification racines de confiance*. Toute machine du domaine l'applique au démarrage.

**Vérifié :** après le redémarrage du poste 701, Edge affiche le cadenas sans avertissement.

![HTTPS sur le poste 701](../../AP%202/images/67-t03-site-https-poste701.png)

### Poste Debian 702 : « Non sécurisé » puis corrigé (5 décembre 2026)

**Prévu :** le poste Debian n'est pas concerné par les GPO ; il faut lui faire approuver l'autorité à la main, à deux endroits :
- le **magasin du système** (utilisé par `curl`, `apt`, `openssl`…) ;
- le **magasin de Firefox**, qui ne lit pas celui du système et garde sa propre liste d'autorités.

**Constaté avant :** dans Firefox ESR 153, `https://checkpoint.ad.jcorp` affiche « Non sécurisé » et la page « Faites preuve de prudence » ; `openssl s_client` renvoie `Verify return code: 20 (unable to get local issuer certificate)` : le poste ne connaît pas « JCorp Root CA ».

![Avant : avertissement de Firefox sur le poste 702](../../AP%202/images/68-t03-poste702-avant.png)

**Correction** (en root sur le poste, script [`poste-debian-racine.sh`](scripts/poste-debian-racine.sh)) :

```bash
# 1. Système : tout .crt de ce dossier est ajouté au magasin par update-ca-certificates
install -m 644 jcorp-ca.crt /usr/local/share/ca-certificates/jcorp-ca.crt
update-ca-certificates            # ajoute la racine et crée /etc/ssl/certs/jcorp-ca.pem

# 2. Firefox : une « règle d'entreprise » (policies.json) lui fait installer la racine
#    pour TOUS les comptes du poste, locaux comme AD, à chaque démarrage de Firefox
mkdir -p /etc/firefox/policies
cat > /etc/firefox/policies/policies.json <<'J'
{ "policies": { "Certificates": { "Install": ["/usr/local/share/ca-certificates/jcorp-ca.crt"] } } }
J
```

C'est l'équivalent, côté Linux, de la GPO `JCORP-Racine-CA` des postes Windows : un réglage posé par l'administrateur, que l'utilisateur ne peut pas retirer.

**Vérifié :**
- `openssl x509 -in /etc/ssl/certs/jcorp-ca.pem -noout -fingerprint -sha1` donne l'empreinte `10:E6:27:F5:…:71:94`, la même que sur les postes Windows ;
- `openssl s_client -connect checkpoint.ad.jcorp:443 … -verify_return_error` renvoie `Verify return code: 0 (ok)` ;
- après avoir fermé et rouvert Firefox, le site s'ouvre sans avertissement. Le panneau du cadenas indique « Votre connexion à ce site est sécurisée », « Vérifiée par : JCorp », et précise que cet émetteur a été ajouté par un administrateur.

![Après : connexion sécurisée, vérifiée par JCorp, sur le poste 702](../../AP%202/images/69-t03-poste702-apres.png)

## Surveillance de l'expiration

La sonde du site passe en HTTPS, et une règle Grafana « Certificat du site bientôt expiré » prévient sur Discord **30 jours avant l'expiration** (mesure `probe_ssl_earliest_cert_expiry`, 825 jours restants le 4/12). Pour renouveler : `jcorp-ca.sh cert app01 …`, puis recopier `app01.crt`/`app01.key` dans le dossier de Traefik, qui les recharge seul.

Depuis le 7 décembre 2026, la même règle, renommée « Certificat bientôt expiré », surveille aussi les certificats LDAPS de DC01 et DC02 (valables jusqu'au 11 mars 2029), par une sonde TLS sur le port 636 ([Supervision, étape 20](../Supervision/Grafana-Prometheus.md#étape-20--surveillance-des-certificats-ldaps-des-dc-ap-1)). Renouvellement : `certreq` sur le DC, puis `jcorp-ca.sh signe`.

## Limites

- Le poste Debian n'est pas géré par GPO : chaque nouveau poste Linux doit recevoir le script [`poste-debian-racine.sh`](scripts/poste-debian-racine.sh) à la main (ou par un outil de déploiement, non mis en place ici).
- Un PC **hors domaine** (le mien chez moi) affiche l'avertissement, sauf si j'importe `jcorp-ca.crt` à la main : *Installer le certificat > Ordinateur local > Autorités de certification racines de confiance*, puis fermer complètement le navigateur.
- Pas de liste de révocation (CRL) : si une clé de serveur fuyait, je ne pourrais pas annuler son certificat ; je referais l'autorité.
- Le HTTPS s'arrête à Traefik/Apache : entre eux et l'application (même machine ou réseau Docker interne), le trafic reste en HTTP, ce qui est l'usage courant.

[Retour Infrastructure](../README.md) · [Plan de validation AP 2](../../AP%202/Plan-de-validation.md)
