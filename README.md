# Serveur mail (docker-mailserver + Roundcube, derrière Traefik)

- **docker-mailserver** : envoi/réception (Postfix), IMAP (Dovecot), antispam + DKIM/DMARC/SPF (Rspamd), Fail2ban.
- **Roundcube** : webmail sur `https://<MAIL_HOSTNAME>`, exposé par Traefik.
- Plusieurs domaines possibles sur un seul serveur : tous utilisent `MAIL_HOSTNAME` comme serveur MX/IMAP/SMTP.

```
Internet ──25/465/587/993──────────────► mailserver ◄──IMAP/SMTP (réseau interne)──┐
Internet ──443──► Traefik ──────────────────────────────────────────────────► roundcube
                     └─ acme.json (certificat de mail.mon-domaine.fr) ──► lu par mailserver
```

Les ports mail sont publiés directement par le conteneur, sans passer par Traefik. Le SMTP en STARTTLS ne passe pas bien par un routeur Traefik, et Fail2ban et l'antispam ont besoin de l'IP réelle des clients. Traefik fournit quand même le certificat Let's Encrypt.

---

## 2. DNS

Pour **chaque domaine** qui aura des adresses mail (le principal compris) :

| Type | Nom | Valeur |
|------|-----|--------|
| MX | `mon-domaine.fr` | `10 mail.mon-domaine.fr.` |
| TXT | `mon-domaine.fr` | `v=spf1 mx -all` |
| TXT | `_dmarc.mon-domaine.fr` | `v=DMARC1; p=quarantine; rua=mailto:postmaster@mon-domaine.fr` |
| TXT | `mail._domainkey.mon-domaine.fr` | clé DKIM (étape 5) |

`./mail.sh dns mon-domaine.fr` affiche ces enregistrements déjà remplis.

> Un domaine secondaire (`autre-domaine.com`) utilise lui aussi `MX 10 mail.mon-domaine.fr.` Pas besoin de créer `mail.autre-domaine.com`.

Au premier démarrage, docker-mailserver attend qu'au moins une boîte existe. **Crée la première boîte dans les 2 minutes** :

```bash
./mail.sh email add contact@mon-domaine.fr
./mail.sh email add postmaster@mon-domaine.fr     # ou un alias : ./mail.sh alias add postmaster@mon-domaine.fr contact@mon-domaine.fr
```
Pour chaque domaine :

```bash
./mail.sh config dkim domain mon-domaine.fr
./mail.sh dns mon-domaine.fr        # copier la ligne mail._domainkey dans la zone DNS
docker compose restart mailserver
```

> ⚠️ Si le fichier `docker-data/dms/config/rspamd/override.d/dkim_signing.conf` existe déjà, `setup config dkim` génère la clé mais **n'ajoute pas le domaine** à ce fichier. Il faut alors ajouter un bloc à la main dans `domain { … }`, en reprenant le nom exact du fichier `.private` créé dans `rspamd/dkim/`, puis vérifier :
>
> ```bash
> docker compose exec mailserver rspamadm configtest
> docker compose exec mailserver rspamadm configdump dkim_signing | grep path
> ```

## 3. Gestion au quotidien

```bash
./mail.sh email add  jean@autre-domaine.com    # nouvelle boîte (nouveau domaine : penser aux DNS + DKIM)
./mail.sh email list
./mail.sh email update jean@autre-domaine.com  # changer le mot de passe
./mail.sh email del  jean@autre-domaine.com
./mail.sh alias add  hello@mon-domaine.fr contact@mon-domaine.fr
./mail.sh alias add  @mon-domaine.fr contact@mon-domaine.fr  # catch-all
./mail.sh quota set  contact@mon-domaine.fr 5G
./mail.sh help
```

## 4. Clients de messagerie (Thunderbird, Outlook, mobile…)

Pour **toutes** les adresses, quel que soit le domaine :

| | Serveur | Port | Sécurité | Identifiant |
|---|---|---|---|---|
| Réception IMAP | `mail.mon-domaine.fr` | 993 | SSL/TLS | adresse complète |
| Envoi SMTP | `mail.mon-domaine.fr` | 465 | SSL/TLS | adresse complète |
| *(ou)* | `mail.mon-domaine.fr` | 587 | STARTTLS | adresse complète |

Authentification : mot de passe normal.

Dans Thunderbird, renseigner l'adresse et le mot de passe, puis cliquer sur **Configuration manuelle** et saisir les valeurs ci-dessus. Pour un domaine secondaire, la détection automatique cherche `mail.autre-domaine.com`, qui n'existe pas.


## 5. Sauvegardes

Tout l'état est dans `docker-data/` : mails, comptes, clés DKIM, base Roundcube.

```bash
docker compose stop
tar czf /backup/mailserver-$(date +%F).tar.gz docker-data .env
docker compose start
```

## 6. Mises à jour

Épingler les versions dans `.env` (`DMS_VERSION`, `ROUNDCUBE_VERSION`) puis :

```bash
docker compose pull && docker compose up -d
```

Lire les notes de version de docker-mailserver avant de changer de version majeure : <https://github.com/docker-mailserver/docker-mailserver/releases>.
