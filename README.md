# Mini-projet Linux : script d'administration

Réalisé par : Hammi Salma et Yasser Mouyr
Module : Système Linux (1/2 module), Pr. Hassan ZILI

## Contenu
- creer_comptes.sh : création automatique des comptes depuis un CSV (parties A et B)
- sauvegarde_homes.sh : sauvegarde des répertoires avec rotation (partie C)
- supprimer_comptes.sh : suppression des comptes après archivage (bonus)
- installer.sh : installation des scripts dans /opt/admin
- tests_captures.sh : tests guidés pour les captures
- etudiants.csv : fichier CSV de test

## Utilisation
sudo bash installer.sh
sudo bash tests_captures.sh
sudo /opt/admin/creer_comptes.sh [-n] etudiants.csv
