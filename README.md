# Projektarbeit-Modul-346 - Nextcloud auf AWS: Gruppe 4

## 1. Einleitung
## 2. Architektur

Unsere Umgebung besteht aus 2 Server in der AWS Cloud. Auf dem Webserver laufen Apache, PHP und Nextcloud. Auf dem Datenbankserver läuft MariaDB. Der Browser erreicht unseren Webserver direkt über die öffentliche IP auf Port 80 (http). Der Webserver spricht über die interne IP mit der Datenbank über Port 3306. Somit ist die Datenbank von aussen nicht erreichbar und geschützt.

Jeder Server hat eine eigene Security Group. Das ist die Firewall von AWS, so kann man festlegen welcher Verkehr durchkommt.

![Architektur](docs/images/architektur.jpeg)
## 3. Aufgabenverteilung
## 4. Inbetriebnahme
### 4.1 Voraussetzungen
### 4.2 Schritt für Schritt
## 5. Konfiguration
### 5.1 deploy.sh
### 5.2 Datenbank
### 5.3 Webserver
## 6. Tests
## 7. Fazit
## 8. Quellen