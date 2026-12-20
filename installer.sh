#!/bin/bash
# installer.sh - Copie les 3 scripts dans /opt/admin (à lancer une seule fois)
# Usage : sudo bash installer.sh
set -e
if [[ $EUID -ne 0 ]]; then echo "Lance : sudo bash installer.sh"; exit 1; fi
cd "$(dirname "$(readlink -f "$0")")"
mkdir -p /opt/admin
cp creer_comptes.sh sauvegarde_homes.sh supprimer_comptes.sh /opt/admin/
sed -i 's/\r$//' /opt/admin/*.sh
chmod 755 /opt/admin/*.sh
service cron start > /dev/null 2>&1 || true
echo "Scripts installés dans /opt/admin :"
ls -l /opt/admin
