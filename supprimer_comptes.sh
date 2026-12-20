#!/bin/bash
# supprimer_comptes.sh - Supprime les comptes d'un CSV après archivage de leur home
# Usage : sudo ./supprimer_comptes.sh [-h] etudiants.csv
set -euo pipefail

ARCHIVES="/var/backups/etudiants/suppressions"
JOURNAL="/var/log/supprimer_comptes.log"
supprimes=0; ignores=0; erreurs=0

usage() { echo "Usage : sudo $0 [-h] fichier.csv  (format : login;nom;prenom;groupe)"; }
log() { echo "$(date '+%F %T') [$1] $2" | tee -a "$JOURNAL"; }

if [[ "${1:-}" == "-h" ]]; then usage; exit 0; fi
if [[ $EUID -ne 0 ]]; then echo "Erreur : lancer en root." >&2; exit 1; fi
if [[ $# -ne 1 || ! -f "$1" ]]; then usage >&2; exit 2; fi

mkdir -p "$ARCHIVES"; chmod 700 "$ARCHIVES"; touch "$JOURNAL"
numero=0
while IFS= read -r ligne || [[ -n "$ligne" ]]; do
  numero=$((numero + 1))
  ligne="${ligne//$'\r'/}"
  if (( numero == 1 )); then continue; fi
  if [[ -z "${ligne// /}" ]]; then continue; fi
  IFS=';' read -r login _ <<< "$ligne"

  if ! [[ "$login" =~ ^[a-z0-9]{3,16}$ ]]; then
    log ERREUR "Ligne $numero : login '$login' invalide"; erreurs=$((erreurs + 1)); continue
  fi
  if ! id "$login" &> /dev/null; then
    log WARN "'$login' n'existe pas -> ignoré"; ignores=$((ignores + 1)); continue
  fi

  # Protection : ne jamais toucher aux comptes système (UID < 1000)
  if (( $(id -u "$login") < 1000 )); then
    log ERREUR "'$login' est un compte système protégé -> ignoré"; erreurs=$((erreurs + 1)); continue
  fi

  home="$(getent passwd "$login" | cut -d: -f6)"
  if tar -czf "$ARCHIVES/${login}_$(date +%F_%H%M%S).tar.gz" -C "$(dirname "$home")" "$(basename "$home")" \
     && userdel -r "$login" 2> /dev/null; then
    log OK "Compte '$login' archivé puis supprimé"; supprimes=$((supprimes + 1))
  else
    log ERREUR "Échec de suppression de '$login'"; erreurs=$((erreurs + 1))
  fi
done < "$1"

log INFO "=== BILAN : $supprimes supprimé(s), $ignores ignoré(s), $erreurs erreur(s) ==="
if (( erreurs > 0 )); then exit 3; fi
exit 0
