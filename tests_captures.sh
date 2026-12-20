#!/bin/bash
# tests_captures.sh - Lance les tests un par un. Entre chaque test : fais ta capture
# d'écran, puis appuie sur Entrée. Usage : sudo bash tests_captures.sh
if [[ $EUID -ne 0 ]]; then echo "Lance : sudo bash tests_captures.sh"; exit 1; fi
cd "$(dirname "$(readlink -f "$0")")" || exit 1
ADM=/opt/admin

etape() { clear; echo "=============== CAPTURE $1 : $2 ==============="; echo; }
cmd()   { echo "\$ $1"; eval "$1"; echo; }
pause() { read -r -p ">>> Fais ta capture (Win+Shift+S), puis appuie sur Entrée... " _; }

etape 1 "Mode simulation (-n)"
cmd "$ADM/creer_comptes.sh -n etudiants.csv"
cmd 'getent passwd salaoui || echo "(salaoui n existe pas : normal, c etait une simulation)"'
pause

etape 2 "Exécution normale"
cmd "$ADM/creer_comptes.sh etudiants.csv; echo \"code = \$?\""
pause

etape 3 "Cas d'erreur"
cmd "$ADM/creer_comptes.sh; echo \"code = \$?\""
cmd "runuser -u nobody -- $ADM/creer_comptes.sh etudiants.csv; echo \"code = \$?\""
pause

etape 4 "Relance : comptes déjà existants ignorés"
cmd "$ADM/creer_comptes.sh etudiants.csv; echo \"code = \$?\""
pause

etape 5 "Droits"
cmd "ls -ld /home/salaoui"
cmd "ls -l /root/identifiants_*.csv"
cmd "cat /root/identifiants_*.csv"
cmd "chage -l salaoui | head -3"
pause

etape 6 "Répertoire de groupe (SGID)"
cmd "ls -ld /srv/groupes/gi1"
cmd "runuser -u salaoui -- sh -c 'umask 002; touch /srv/groupes/gi1/test.txt'"
cmd "ls -l /srv/groupes/gi1"
cmd "runuser -u ybenali -- sh -c 'umask 002; echo hello >> /srv/groupes/gi1/test.txt' && echo 'membre du groupe : OK'"
cmd "runuser -u sidrissi -- ls /srv/groupes/gi1"
pause

etape 7 "Sauvegarde et rotation (9 sauvegardes, 7 gardées)"
for _ in $(seq 9); do "$ADM/sauvegarde_homes.sh" > /dev/null; sleep 1; done
cmd "ls -l /var/backups/etudiants"
pause

etape 8 "Planification cron (tous les jours à 2h)"
LIGNE="0 2 * * * /opt/admin/sauvegarde_homes.sh >> /var/log/sauvegarde_cron.log 2>&1"
( crontab -l 2> /dev/null | grep -vF "sauvegarde_homes.sh"; echo "$LIGNE" ) | crontab -
cmd "crontab -l"
pause

etape 9 "shellcheck"
cmd "shellcheck $ADM/*.sh && echo 'shellcheck : aucun avertissement'"
pause

etape 10 "Bonus : suppression des comptes (après archivage)"
cmd "$ADM/supprimer_comptes.sh etudiants.csv"
cmd "ls /var/backups/etudiants/suppressions"
echo "Fini ! Tous les tests sont terminés."
