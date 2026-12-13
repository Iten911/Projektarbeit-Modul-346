#!/bin/bash
# bei einem Fehler abbrechen
set -e

# = Emanuel
# Schlüsselpaar
KEY_NAME="vockey"
# Servergrösse
INSTANCE_TYPE="t2.micro"
# Ubuntu 24.04 in us-east-1
AMI_ID="ami-0a084a1652a5603a3"
# Passwort fuer den DB-Root, bei jedem Lauf neu
DB_ROOT_PW=$(openssl rand -hex 16)
# Passwort fuer den DB-User nextcloud, bei jedem Lauf neu
DB_USER_PW=$(openssl rand -hex 16)
# Passwörter in eine Kopie der DB-Config einsetzen
sed -e "s/__DB_ROOT_PW__/$DB_ROOT_PW/" -e "s/__DB_USER_PW__/$DB_USER_PW/" \
  cloud-init-db.yaml > /tmp/db-init.yaml

# = Thijmen

# = Gian