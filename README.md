# Mini-projet Linux : script d'administration

- **Réalisé par :** Hammi Salma et Yasser Mouyr
- **Module :** Système Linux (1/2 module), Pr. Hassan ZILI
- **Filière :** LST-IDAI (S5), FSTT, 2026/2027

## Description

Automatisation en Bash de la création des comptes des nouveaux étudiants à partir d'un fichier CSV : groupes, mots de passe aléatoires, droits, répertoires de groupe partagés, journalisation, mode simulation et bilan. Une sauvegarde quotidienne des répertoires (avec rotation) est planifiée avec `cron`.

## Contenu du dépôt

| Fichier | Rôle |
|---|---|
| `creer_comptes.sh` | Création des comptes et des répertoires de groupe (parties A et B) |
| `sauvegarde_homes.sh` | Sauvegarde de `/home` et `/srv/groupes`, 7 archives conservées (partie C) |
| `supprimer_comptes.sh` | Suppression des comptes après archivage (bonus D) |
| `installer.sh` | Installation des scripts dans `/opt/admin` |
| `tests_captures.sh` | Tests guidés (simulation, erreurs, droits, sauvegarde, cron, shellcheck) |
| `etudiants.csv` | Fichier CSV de test (cas particuliers inclus) |

## Format du CSV

Séparateur `;`, avec une ligne d'en-tête :

```
login;nom;prenom;groupe
salaoui;Alaoui;Sara;gi1
ybenali;Benali;Youssef;gi1
```

Le login doit contenir 3 à 16 caractères (minuscules et chiffres).

## Prérequis:

Ubuntu (testé sur Ubuntu 26.04), droits `sudo` et les paquets suivants :

```bash
sudo apt update
sudo apt install -y git shellcheck cron
```

## Installation et utilisation

```bash
git clone https://github.com/s20021999/mini-projet-linux.git
cd mini-projet-linux
sudo bash installer.sh
```

Créer les comptes :

```bash
sudo /opt/admin/creer_comptes.sh -n etudiants.csv   # simulation : ne modifie rien
sudo /opt/admin/creer_comptes.sh etudiants.csv      # exécution réelle
sudo /opt/admin/creer_comptes.sh -h                 # aide
```

Sauvegarde et suppression :

```bash
sudo /opt/admin/sauvegarde_homes.sh
sudo /opt/admin/supprimer_comptes.sh etudiants.csv
```

## Fichiers produits

- Journal : `/var/log/creer_comptes.log`
- Identifiants initiaux : `/root/identifiants_<date>.csv` (format `login;mot_de_passe`, mode 600, lisible par root uniquement)
- Répertoires de groupe : `/srv/groupes/<groupe>` (mode 2770, SGID)
- Sauvegardes : `/var/backups/etudiants/` (journal : `/var/log/sauvegarde_homes.log`)

## Codes de sortie de creer_comptes.sh

| Code | Signification |
|---|---|
| 0 | Succès |
| 1 | Script non lancé en root |
| 2 | Usage incorrect ou fichier CSV introuvable |
| 3 | Au moins une ligne en erreur |

## Planification de la sauvegarde (cron)

Exécution tous les jours à 2h00 (`sudo crontab -e`) :

```
0 2 * * * /opt/admin/sauvegarde_homes.sh >> /var/log/sauvegarde_cron.log 2>&1
```

## Tests

```bash
sudo bash tests_captures.sh
```

Tous les scripts passent `shellcheck` sans avertissement.
