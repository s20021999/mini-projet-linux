#!/bin/bash
# creer_comptes.sh - Création automatique des comptes étudiants depuis un CSV
# Usage  : sudo ./creer_comptes.sh [-n] [-h] etudiants.csv
# Codes  : 0 = OK | 1 = pas root | 2 = usage / fichier absent | 3 = au moins une erreur
set -euo pipefail

JOURNAL="/var/log/creer_comptes.log"
IDENTIFIANTS="/root/identifiants_$(date +%F_%H%M%S).csv"
BASE_GROUPES="/srv/groupes"
simulation=0
crees=0; ignores=0; erreurs=0
declare -A groupes_vus=() rep_vus=()

usage() {
  cat << EOF2
Usage : sudo $0 [-n] [-h] fichier.csv
  -n   mode simulation : affiche ce qui serait fait, ne modifie rien
  -h   affiche cette aide
Format du CSV (séparateur ;, avec ligne d'en-tête) : login;nom;prenom;groupe
EOF2
}

# Écrit dans le journal (ou à l'écran seulement en simulation)
log() {
  local niveau="$1"; shift
  local ligne
  ligne="$(date '+%F %T') [$niveau] $*"
  if (( simulation )); then
    echo "[SIMULATION] $ligne"
  else
    echo "$ligne" | tee -a "$JOURNAL"
  fi
}

# Crée /srv/groupes/<groupe> : propriétaire root, groupe = groupe, SGID + rwx pour le groupe
preparer_repertoire_groupe() {
  local g="$1" rep="$BASE_GROUPES/$1"
  if (( simulation )); then
    log INFO "Répertoire $rep serait préparé (root:$g, mode 2770)"
    return 0
  fi
  mkdir -p "$rep"
  chown root:"$g" "$rep"
  chmod 2770 "$rep"
}

# ---------- Options ----------
if [[ "${1:-}" == "-h" ]]; then usage; exit 0; fi
if [[ "${1:-}" == "-n" ]]; then
  simulation=1
  shift
fi

# ---------- Vérifications ----------
if [[ $EUID -ne 0 ]]; then
  echo "Erreur : ce script doit être lancé en root (sudo)." >&2
  exit 1
fi
if [[ $# -ne 1 || ! -f "$1" ]]; then
  echo "Erreur : fichier CSV manquant ou introuvable." >&2
  usage >&2
  exit 2
fi
CSV="$1"

if (( ! simulation )); then
  touch "$JOURNAL"; chmod 640 "$JOURNAL"
  install -m 600 /dev/null "$IDENTIFIANTS"     # lisible par root uniquement
  mkdir -p "$BASE_GROUPES"
fi

log INFO "=== Début : traitement de $CSV ==="

# ---------- Boucle principale ----------
numero=0
while IFS= read -r ligne || [[ -n "$ligne" ]]; do    # gère la dernière ligne sans retour
  numero=$((numero + 1))
  ligne="${ligne//$'\r'/}"                           # retire les \r (CSV venant de Windows)

  if (( numero == 1 )); then continue; fi            # en-tête
  if [[ -z "${ligne// /}" ]]; then continue; fi      # ligne vide

  IFS=';' read -r login nom prenom groupe <<< "$ligne"

  # Champs obligatoires
  if [[ -z "${login:-}" || -z "${nom:-}" || -z "${prenom:-}" || -z "${groupe:-}" ]]; then
    log ERREUR "Ligne $numero : champ manquant -> ignorée"
    erreurs=$((erreurs + 1)); continue
  fi
  # Format du login : minuscules/chiffres, 3 à 16 caractères
  if ! [[ "$login" =~ ^[a-z0-9]{3,16}$ ]]; then
    log ERREUR "Ligne $numero : login '$login' invalide"
    erreurs=$((erreurs + 1)); continue
  fi
  if ! [[ "$groupe" =~ ^[a-z][a-z0-9_-]*$ ]]; then
    log ERREUR "Ligne $numero : groupe '$groupe' invalide"
    erreurs=$((erreurs + 1)); continue
  fi

  # Groupe + répertoire de groupe (partie B)
  if ! getent group "$groupe" > /dev/null && [[ -z "${groupes_vus[$groupe]:-}" ]]; then
    groupes_vus[$groupe]=1
    if (( simulation )); then
      log INFO "Groupe '$groupe' serait créé"
    elif groupadd "$groupe"; then
      log INFO "Groupe '$groupe' créé"
    else
      log ERREUR "Ligne $numero : échec création du groupe '$groupe'"
      erreurs=$((erreurs + 1)); continue
    fi
  fi
  if (( ! simulation )) || [[ -z "${rep_vus[$groupe]:-}" ]]; then
    rep_vus[$groupe]=1
    preparer_repertoire_groupe "$groupe"
  fi

  # Compte déjà existant : on ne touche à rien
  if id "$login" &> /dev/null; then
    log WARN "Le login '$login' existe déjà -> ignoré"
    ignores=$((ignores + 1)); continue
  fi

  # Création du compte
  if (( simulation )); then
    log INFO "Compte '$login' ($prenom $nom, groupe $groupe) serait créé"
    crees=$((crees + 1)); continue
  fi

  mdp="$(openssl rand -base64 12)"
  if useradd -m -s /bin/bash -c "$prenom $nom" -g "$groupe" "$login" \
     && echo "$login:$mdp" | chpasswd \
     && chage -d 0 "$login" \
     && chmod 700 "/home/$login" \
     && echo "umask 002" >> "/home/$login/.bashrc"; then
    echo "$login;$mdp" >> "$IDENTIFIANTS"          # le mdp n'est JAMAIS écrit dans le journal
    log OK "Compte '$login' créé (groupe $groupe)"
    crees=$((crees + 1))
  else
    log ERREUR "Ligne $numero : échec de création du compte '$login'"
    erreurs=$((erreurs + 1))
  fi
done < "$CSV"

# ---------- Bilan ----------
log INFO "=== BILAN : $crees créé(s), $ignores ignoré(s), $erreurs erreur(s) ==="
if (( ! simulation )); then
  if (( crees > 0 )); then
    echo "Identifiants initiaux : $IDENTIFIANTS"
  else
    [[ -s "$IDENTIFIANTS" ]] || rm -f "$IDENTIFIANTS"   # rien créé : pas de fichier vide
  fi
fi

if (( erreurs > 0 )); then exit 3; fi
exit 0
