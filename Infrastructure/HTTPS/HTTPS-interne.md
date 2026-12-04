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
```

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

`certutil -dspublish … RootCA` range le certificat **public** de l'autorité dans la configuration de l'Active Directory. Chaque machine du domaine le recopie ensuite d'elle-même dans son magasin « Autorités de certification racines de confiance ». Il n'y a pas de GPO à créer : c'est le mécanisme prévu par Windows.

Les serveurs Linux, eux, l'approuvent par `update-ca-certificates` (fichier `/usr/local/share/ca-certificates/jcorp-ca.crt`), ce qui sert à Prometheus pour sonder le site en HTTPS.

## Vérifications du 4 décembre 2026

| Test | Résultat |
| --- | --- |
| `curl` sur APP01 et SRV01 (`ssl_verify_result`) | 0 = certificat valide pour les 4 adresses ; `http://checkpoint.ad.jcorp` → 301 vers `https://` |
| `Invoke-WebRequest` depuis **JCORP-DC01** (magasin Windows) | 200 sur les 4 adresses, sans erreur de certificat |
| `Invoke-WebRequest` depuis **JCORP-DC02** | 200 sur `checkpoint` immédiatement ; 200 sur les 3 autres après la réplication DNS (quelques minutes) |
| Magasin racine de DC01 | `CN=JCorp Root CA, O=JCorp, C=FR` présent |
| Sonde Prometheus `https://checkpoint.ad.jcorp/` | `probe_success 1`, `probe_http_ssl 1` |

## Surveillance de l'expiration

La sonde du site passe en HTTPS, et une règle Grafana « Certificat du site bientôt expiré » prévient sur Discord **30 jours avant l'expiration** (mesure `probe_ssl_earliest_cert_expiry`, 825 jours restants le 4/12). Pour renouveler : `jcorp-ca.sh cert app01 …`, puis recopier `app01.crt`/`app01.key` dans le dossier de Traefik, qui les recharge seul.

## Limites

- **Non vérifié sur le poste Windows 11 (701) ni sur le poste Debian (702)** dans un navigateur. Le poste 701 est dans `OU=Postes` et reçoit le certificat comme les DC (même mécanisme), mais la capture du cadenas reste à faire. Le poste Debian n'approuve pas l'autorité : il faudrait y déposer le certificat (`update-ca-certificates`, et le magasin de Firefox).
- Un PC **hors domaine** (le mien chez moi) affiche l'avertissement, sauf si j'importe `jcorp-ca.crt` à la main.
- Pas de liste de révocation (CRL) : si une clé de serveur fuyait, je ne pourrais pas annuler son certificat ; je referais l'autorité.
- Le HTTPS s'arrête à Traefik/Apache : entre eux et l'application (même machine ou réseau Docker interne), le trafic reste en HTTP, ce qui est l'usage courant.

[Retour Infrastructure](../README.md) · [Plan de validation AP 2](../../AP%202/Plan-de-validation.md)
