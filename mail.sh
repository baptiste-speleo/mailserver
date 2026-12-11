#!/usr/bin/env bash
# Raccourci vers l'outil d'administration de docker-mailserver.
#
#   ./mail.sh email add contact@mon-domaine.fr        # créer une boîte (demande le mot de passe)
#   ./mail.sh email list                              # lister les boîtes
#   ./mail.sh email update contact@mon-domaine.fr     # changer le mot de passe
#   ./mail.sh email del contact@mon-domaine.fr        # supprimer une boîte
#   ./mail.sh alias add hello@mon-domaine.fr contact@mon-domaine.fr
#   ./mail.sh quota set contact@mon-domaine.fr 5G
#   ./mail.sh config dkim domain mon-domaine.fr       # générer la clé DKIM d'un domaine
#   ./mail.sh dns mon-domaine.fr                      # afficher les enregistrements DNS à créer
#   ./mail.sh help                                    # aide complète
set -euo pipefail
cd "$(dirname "$0")"

if [[ "${1:-}" == "dns" ]]; then
  domain="${2:?Usage : ./mail.sh dns mon-domaine.fr}"
  # shellcheck disable=SC1091
  source .env
  ip="$(curl -4 -fsS https://ifconfig.me || echo '<IP_DU_VPS>')"
  dkim_file="docker-data/dms/config/rspamd/dkim/rsa-2048-mail-${domain}.public.dns.txt"

  echo "Enregistrements DNS pour ${domain}"
  echo "-----------------------------------------------------------------"
  if [[ "${MAIL_HOSTNAME}" == *".${domain}" ]]; then
    echo "${MAIL_HOSTNAME}.  A    ${ip}"
  fi
  echo "${domain}.  MX   10 ${MAIL_HOSTNAME}."
  echo "${domain}.  TXT  \"v=spf1 mx -all\""
  echo "_dmarc.${domain}.  TXT  \"v=DMARC1; p=quarantine; rua=mailto:${POSTMASTER_ADDRESS}\""
  if [[ -f "${dkim_file}" ]]; then
    echo "mail._domainkey.${domain}.  TXT  \"$(tr -d '\n"' < "${dkim_file}")\""
  else
    echo "DKIM : clé absente. Lancer d'abord : ./mail.sh config dkim domain ${domain}"
  fi
  echo
  echo "Reverse DNS (PTR) de ${ip} -> ${MAIL_HOSTNAME} (à régler dans le hPanel Hostinger)"
  exit 0
fi

exec docker compose exec mailserver setup "$@"
