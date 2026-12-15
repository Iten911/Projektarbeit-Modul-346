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

# Firewall Group für webserver erstellen
WEB_SG_ID=$(aws ec2 create-security-group --group-name nextcloud-web \
  --description "Nextcloud Web" --query GroupId --output text)

# Firewall Group für DB erstellen
DB_SG_ID=$(aws ec2 create-security-group --group-name nextcloud-db \
  --description "Nextcloud DB" --query GroupId --output text)

# Ports für die Firewall Groups öffnen Port 22 (SSH) und Port 80 (HTTP) sind für alle geöffnet. Port 3306 (MYsql) ist nur für den Webserver offen
aws ec2 authorize-security-group-ingress --group-id "$WEB_SG_ID" --protocol tcp --port 22 --cidr 0.0.0.0/0 >/dev/null
aws ec2 authorize-security-group-ingress --group-id "$WEB_SG_ID" --protocol tcp --port 80 --cidr 0.0.0.0/0 >/dev/null
aws ec2 authorize-security-group-ingress --group-id "$DB_SG_ID" --protocol tcp --port 3306 --source-group "$WEB_SG_ID" >/dev/null 

# DB Server starten und Cloud-INit mit dem Passwörter übergeben
DB_ID=$(aws ec2 run-instances --image-id "$AMI_ID" --instance-type "$INSTANCE_TYPE" \
  --key-name "$KEY_NAME" --security-group-ids "$DB_SG_ID" \
  --user-data file:///tmp/db-init.yaml \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=nextcloud-db}]' \
  --query 'Instances[0].InstanceId' --output text)


# Interme IP merken damit der Webserver die DB erreicht
aws ec2 wait instance-running --instance-ids "$DB_ID"
DB_PRIVATE_IP=$(aws ec2 describe-instances --instance-ids "$DB_ID" \
  --query 'Reservations[0].Instances[0].PrivateIpAddress' --output text)

# = Gian

# Webserver starten mit Cloud-Init
WEB_ID=$(aws ec2 run-instances --image-id "$AMI_ID" --instance-type "$INSTANCE_TYPE" \
  --key-name "$KEY_NAME" --security-group-ids "$WEB_SG_ID" \
  --user-data file://cloud-init-web.yaml \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=nextcloud-web}]' \
  --query 'Instances[0].InstanceId' --output text)

# warten bis Webserver läuft und öffentliche IP holen
aws ec2 wait instance-running --instance-ids "$WEB_ID"
WEB_PUBLIC_IP=$(aws ec2 describe-instances --instance-ids "$WEB_ID" \
  --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)

# Zugangsdaten für Nextcloud-Assistent ausgeben
echo "Nextcloud:     http://$WEB_PUBLIC_IP/  (Installation dauert ca. 5 Minuten)"
echo "DB-Host:       $DB_PRIVATE_IP"
echo "DB-Name:       nextcloud"
echo "DB-Benutzer:   nextcloud"
echo "DB-Passwort:   $DB_USER_PW"
echo "DB-Root-PW:    $DB_ROOT_PW"
