#!/bin/bash
# Aufräumskript

# = Emanuel

# IDs von den 2 Server auslesen
IDS=$(aws ec2 describe-instances \
  --filters "Name=tag:Name,Values=nextcloud-web,nextcloud-db" "Name=instance-state-name,Values=pending,running,stopped" \
  --query 'Reservations[].Instances[].InstanceId' --output text)

# Server löschen und warten bis sie weg sind
aws ec2 terminate-instances --instance-ids $IDS >/dev/null
aws ec2 wait instance-terminated --instance-ids $IDS

# Security Groups löschen
aws ec2 delete-security-group --group-name nextcloud-db
aws ec2 delete-security-group --group-name nextcloud-web