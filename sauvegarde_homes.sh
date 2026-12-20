#!/bin/bash
# sauvegarde_homes.sh - Archive /home et /srv/groupes, garde les 7 dernières
# Codes : 0 = OK | 1 = pas root ou échec de la sauvegarde
set -euo pipefail

DEST="/var/backups/etudiants"
JOURNAL="/var/log/sauvegarde_homes.log"
GARDER=7
archive="$DEST/sauvegarde_$(date +%F_%H%M%S).tar.gz"

log() { echo "$(date '+%F %T') [$1] $2" | tee -a "$JOURNAL"; }

if [[ $EUID -ne 0 ]]; then
  echo "Erreur : ce script doit être lancé en root." >&2
  exit 1
fi

mkdir -p "$DEST" /srv/groupes
chmod 700 "$DEST"
touch "$JOURNAL"
log INFO "=== Début de la sauvegarde ==="

# Création puis vérification de l'archive (-C / pour des chemins relatifs)
if tar -czpf "$archive" -C / home srv/groupes 2>> "$JOURNAL" && tar -tzf "$archive" > /dev/null; then
  chmod 600 "$archive"
  log OK "Archive créée : $archive ($(du -h "$archive" | cut -f1))"
else
  log ERREUR "Échec de la sauvegarde"
  rm -f "$archive"
  exit 1
fi

# Rotation : on ne garde que les $GARDER plus récentes
mapfile -t anciennes < <(find "$DEST" -maxdepth 1 -name 'sauvegarde_*.tar.gz' -printf '%T@ %p\n' | sort -rn | tail -n +$((GARDER + 1)) | cut -d' ' -f2-)
for f in "${anciennes[@]}"; do
  rm -f -- "$f"
  log INFO "Ancienne archive supprimée : $f"
done

log INFO "=== Fin : $(find "$DEST" -maxdepth 1 -name 'sauvegarde_*.tar.gz' | wc -l) archive(s) conservée(s) ==="
