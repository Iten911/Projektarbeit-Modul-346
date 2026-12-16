# Projektarbeit-Modul-346 - Nextcloud auf AWS: Gruppe 4

## 1. Einleitung

Im Modul 346 an der GBS St.Gallen richtet unsere Gruppe, die aus Gian Moser, Emanuel Iten und Thijmen Rohrbach besteht, einen Dienst in der Cloud ein. Wir installieren [Nextcloud](http://nextcloud.com/de/) in der Community-Edition aus dem Archiv, ohne Docker und ohne Web Installer. Die Datenbank läuft auf einem eigenen Server und ist nur über die interne IP-Adresse erreichbar.

Das Skript `deploy.sh` erstellt beide Server im AWS Lab mit der AWS CLI und richtet sie per Cloud-Init ein. Am Ende gibt es die IP Adresse von Nextcloud und die Angaben zur Datenbankverbindung aus. Unter `http://<IP>/` erscheint danach der Installationsassistent.

Die Konfigurationsdateien und diese Dokumentation liegen im selben Git Repository. Kapitel 2 zeigt den Aufbau unserer Umgebung, und Kapitel 4 erklärt die Inbetriebnahme.

## 2. Architektur

Unsere Umgebung besteht aus zwei Servern in der AWS Cloud. Auf dem Webserver laufen Apache, PHP und Nextcloud. Auf dem Datenbankserver läuft MariaDB. Der Browser erreicht unseren Webserver direkt über die öffentliche IP auf Port 80 (http). Der Webserver spricht über die interne IP mit der Datenbank über Port 3306. Somit ist die Datenbank von aussen nicht erreichbar und geschützt.

Jeder Server hat eine eigene Security Group. Das ist die Firewall von AWS, so kann man festlegen welcher Verkehr durchkommt.

![Architektur](docs/images/architektur.jpeg)

## 3. Aufgabenverteilung

Jede Person hat eine eigene Konfigurationsdatei, einen eigenen Abschnitt in deploy.sh, zwei Kapitel in der Dokumentation und zwei Testfälle. Ausserdem prüft jede Person die Pull Requests einer anderen.

| | Thijmen | Gian | Emanuel |
|---|---|---|---|
| Schwerpunkt | Datenbank | Webserver | Automatisierung |
| Datei | cloud-init-db.yaml | cloud-init-web.yaml | Repo-Gerüst, cleanup.sh |
| Abschnitt in deploy.sh | Security Groups, DB-Server | Webserver, Ausgabe | Variablen, Passwörter |
| Dokumentation | Kap. 1, 2, 5.2 | Kap. 5.3, 7 | Kap. 3, 4, 5.1 |
| Tests | T2, T3 | T1, T4 | T5, T6 |
| Prüft PRs von | Emanuel | Thijmen | Gian |


Die Pull Requests haben wir wie in der Tabelle geprüft. Eine Ausnahme war PR #2: Gian hat ihn selbst gemergt, bevor Emanuel ihn geprüft hatte, weil die Branch Protection noch fehlte. Am 9. Dezember haben wir angefangen. Bis zum 12. Dezember entstanden die beiden Cloud-Init-Dateien. Am 13. Dezember folgte das Gerüst mit deploy.sh und der README-Struktur, am 14. und 15. Dezember kamen die Abschnitte für Datenbank und Webserver dazu. Danach haben wir die Dokumentation geschrieben und die Tests durchgeführt. Wer was gemacht hat, zeigt die Commit-History.

## 4. Inbetriebnahme
### 4.1 Voraussetzungen

| Was | Wozu | Hinweis |
|---|---|---|
| Bash | deploy.sh ist ein Bash-Skript | macOS und Linux: vorhanden. Windows: Git Bash oder WSL |
| AWS CLI v2 | erstellt die Server | Prüfen mit aws --version |
| openssl | erzeugt die Passwörter | auf macOS, Linux und in Git Bash vorhanden |
| git | Repository klonen | |
| AWS Learner Lab | Cloud Umgebung | Das Lab muss gestartet sein |

### 4.2 Schritt für Schritt

1. Learner Lab starten. Unter «AWS Details» die CLI-Zugangsdaten anzeigen und in ~/.aws/credentials einfügen.
2. In ~/.aws/config die Region us-east-1 eintragen.
3. Repository klonen und in den Ordner wechseln. deploy.sh sucht die cloud-init-Dateien relativ zum aktuellen Ordner und muss deshalb im Repository-Ordner starten.

   ```bash
   git clone https://github.com/Iten911/Projektarbeit-Modul-346.git
   cd Projektarbeit-Modul-346
   ```

4. Skript starten:

   ```bash
   chmod +x deploy.sh cleanup.sh
   ./deploy.sh
   ```

5. Etwa 5 Minuten warten. Das Skript gibt die URL von Nextcloud und die Datenbankangaben aus. Die URL `http://<IP>/` im Browser öffnen.
6. Im Installationsassistenten ein Admin-Konto anlegen, als Datenbank «MySQL/MariaDB» wählen und die ausgegebenen Angaben eintragen. Als Host gilt die interne IP-Adresse des Datenbankservers.
7. Zum Aufräumen ./cleanup.sh starten.

## 5. Konfiguration
### 5.1 deploy.sh

Das Skript ⁠ deploy.sh ⁠ erstellt beide Server mit einem Aufruf. Bei einem Fehler bricht es ab (⁠ set -e ⁠), damit kein halbes System übrig bleibt.

| Schritt | Was passiert | Wichtigster Befehl |
|---|---|---|
| 1. Variablen und Passwörter | Schlüsselpaar ⁠ vockey ⁠, Servergrösse ⁠ t2.micro ⁠ und die Ubuntu-24.04-AMI für us-east-1 werden gesetzt. Für den DB Root und den Benutzer ⁠ nextcloud ⁠ entsteht bei jedem Lauf ein neues Passwort mit 32 Zeichen. Es wird in eine Kopie der DB-Konfiguration (⁠ /tmp/db-init.yaml ⁠) eingesetzt, deshalb steht im Repo kein Passwort. | ⁠ openssl rand -hex 16 ⁠, ⁠ sed ⁠ |
| 2. Security Groups | Die Gruppen ⁠ nextcloud-web ⁠ und ⁠ nextcloud-db ⁠ werden angelegt. | ⁠ create-security-group ⁠ |
| 3. Regeln | Port 22 und 80 sind für alle offen. Port 3306 ist nur für die Web-Gruppe offen. | ⁠ authorize-security-group-ingress ⁠ |
| 4. DB-Server | Die Instanz startet mit der DB-Konfiguration als Cloud-Init. Das Skript wartet auf den Status «running» und liest die interne IP aus. | ⁠ run-instances ⁠, ⁠ wait instance-running ⁠ |
| 5. Webserver | Die Instanz startet mit ⁠ cloud-init-web.yaml ⁠. Das Skript wartet auf den Status «running» und liest die öffentliche IP aus. | ⁠ run-instances ⁠, ⁠ wait instance-running ⁠ |
| 6. Ausgabe | Das Skript zeigt die Nextcloud-Adresse, den DB-Host, den DB-Namen, den Benutzer und beide Passwörter an. | ⁠ echo ⁠ |

Das Skript wartet nur, bis die Server laufen. Cloud-Init arbeitet danach weiter, darum erscheint der Assistent erst nach etwa 5 Minuten. Der Webserver bekommt die DB-IP nicht automatisch. Man trägt sie im Assistenten von Hand ein, deshalb gibt das Skript sie aus. Gestartet wird ⁠ deploy.sh ⁠ im Repo-Ordner, weil ⁠ cloud-init-web.yaml ⁠ mit einem relativen Pfad geladen wird. Details zu den Security Groups stehen in 5.2, die Webserver-Konfiguration in 5.3.

### 5.2 Datenbank

Der Datenbankserver richtet sich beim ersten Start selbst ein, dies macht er über die Datei `cloud-init-db.yaml`:

| Schritt |Was passiert | Wozu |
|---------|-------------|------|
| 1       | Paket `mariadb-server` wird installiert | Datenbank bereitstellen |
| 2       | `bind-address = 0.0.0.0` wird gesetzt | MariaDB nimmt Verbindungen von anderen Servern an |
| 3       | Datenbank `nextcloud` wird angelegt | Ablage für Benutzer, Freigaben und Metadaten |
| 4       | Benutzer `nextcloud` mit Rechten auf diese Datenbank | Zugang für den Webserver |
| 5       | Root Passwort wird gesetzt | Schutz des Administartorzugang |

Die Passwörter werden aber nicht im Repository gespeichert. In der Datei stehen nur die Platzhalter `__DB_ROOT_PW__` und `__DB_USER_PW__`. `deploy.sh` erzeugt bei jedem Lauf neue Zufallspasswörter mit 32 Zeichen und setzt sie in eine Kopie unter `/tmp`.

MariaDB hört wegen `bind-address = 0.0.0.0` auf allen Netzwerkschnittstellen. Den Schutz übernimmt die Security Group. Wir haben diese Lösung gewählt, weil man dafür weniger Code braucht.

| Security Group | Port | Quelle | Zweck |
|---|---|---|---|
| `nextcloud-web` | 80 | alle (`0.0.0.0/0`) | Nextcloud im Browser |
| `nextcloud-web` | 22 | alle (`0.0.0.0/0`) | SSH zur Fehlersuche |
| `nextcloud-db` | 3306 | nur `nextcloud-web` | MariaDB für Nextcloud |

Als Quelle der Regel für Port 3306 steht die Web Gruppe. Denn beim Erstellen der Regel läuft der Webserver noch nicht, und hat somit auch keine IP Adresse.
### 5.3 Webserver
Der Webserver richtet sich beim ersten Start mit der Datei `cloud-init-web.yaml` selbst ein:

| Schritt | Was passiert | Wozu |
|---------|-------------|------|
| 1 | `apache2` und `libapache2-mod-php` werden installiert | Apache liefert die Seite aus und führt PHP aus |
| 2 | PHP-Module werden installiert | Nextcloud braucht sie (siehe Tabelle unten) |
| 3 | `latest.tar.bz2` wird von nextcloud.com heruntergeladen | aktuelle Nextcloud-Version |
| 4 | Apache-Standardseite in `/var/www/html` wird gelöscht | Platz für Nextcloud |
| 5 | Archiv wird mit `--strip-components=1` nach `/var/www/html` entpackt | Nextcloud liegt direkt im Webroot |
| 6 | Besitzer von `/var/www/html` wird auf `www-data` gesetzt | Apache läuft als `www-data` und muss dort schreiben können |
| 7 | Apache wird neu gestartet | PHP ist sicher geladen |

Das Archiv enthält einen Ordner `nextcloud/`. Mit `--strip-components=1` fällt dieser Ordner beim Entpacken weg. Deshalb erscheint der Installationsassistent direkt unter `http://<IP>/` und nicht unter `http://<IP>/nextcloud`.

Der Webserver legt nur die Dateien ab. Installiert wird Nextcloud danach im Assistenten im Browser. Dort trägt man die Datenbankangaben ein, die `deploy.sh` am Schluss ausgibt.

Neben Apache installiert Cloud-Init diese Pakete:

| Paket | Wozu |
|---|---|
| `php-mysql` | Verbindung zu MariaDB |
| `php-gd` | Bilder und Vorschaubilder |
| `php-curl` | Verbindungen zu anderen Servern (HTTP und HTTPS) |
| `php-mbstring` | Umlaute und Sonderzeichen |
| `php-xml` | XML-Daten lesen und schreiben |
| `php-zip` | ZIP-Archive |
| `php-intl` | Sprache, Datums- und Zahlenformate |
| `bzip2` | Nextcloud-Archiv (`.tar.bz2`) entpacken |

## 6. Tests

Jeder Testfall wird mit Zeitpunkt, Testperson, Ergebnis, Screenshot und Fazit protokolliert. Die Tests laufen auf einer Umgebung, die `deploy.sh` frisch erstellt hat.

| ID | Testfall und erwartetes Ergebnis | Zeitpunkt | Testperson | Ergebnis | Screenshot | Fazit / Massnahme |
|---|---|---|---|---|---|---|
| T1 | Assistent erreichbar: erscheint unter `http://54.242.12.119/` | 16.12.2026 19:30 | Gian | Bestanden | ![T1](docs/images/T3-instanzen.png) | Der Installationsassistent erscheint direkt unter der öffentlichen IP. Die Adresszeile zeigt «Nicht sicher», weil nur HTTP genutzt wird. Für den Betrieb wäre HTTPS nötig. |
| T2 | DB Verbindung: Installation im Assistenten läuft ohne Fehler durch | 16.12.2026 19:40 | Thijmen | Bestanden | ![T2](docs/images/T2-assistent.png) ![T2](docs/images/T2-db-verbindung.png) ![T2](docs/images/T2-ergebnis.png) | Der Assistent bietet als Datenbank-Host `localhost` an. Eingetragen wurde die interne DB-IP, danach lief die Installation durch. Die Massnahme steht in der Inbetriebnahme Kapitel 4.2. |
| T3 | DB von aussen gesperrt: Verbindung auf Port 3306 läuft in ein Timeout | 16.12.2026 19:50 | Thijmen | Bestanden | ![T3](docs/images/T3-db-gesperrt.png) ![T3](docs/images/T3-sg-regeln.png) | `nc` auf die öffentliche IP der DB, Port 3306, lief in ein Timeout. Die Security Group `nextcloud-db` erlaubt Port 3306 nur aus der Web-Gruppe. Kontrolle: Port 80 des Webservers war erreichbar. |
| T4 | Anmeldung mit dem Admin Konto funktioniert | 16.12.2026, 21:20 | Gian | Bestanden | ![T4 Anmeldeseite](docs/images/T4-login.png) ![T4 angemeldet](docs/images/T4-ergebnis.png) | Die Anmeldung mit `admin` funktioniert, danach erscheint das Dashboard. Sie läuft über HTTP, das Passwort geht also unverschlüsselt über das Netz. Für den echten Betrieb braucht es HTTPS mit Zertifikat. |
| T5 | Datei-Upload: Datei erscheint in Nextcloud | 16.12.2026, 21:50 | Emanuel Iten | Bestanden | ![T5 Upload](docs/images/T5-upload.png) ![T5 Inhalt](docs/images/T5-ergebnis.png) | Die Textdatei wurde ohne Fehler hochgeladen. Die Seite wurde einmal neugeladen und die Datei war noch mit richtigem  Inhalt da. Webserver und Datenbank arbeiten also zusammen. Es war mit wenig Text  eine sehr kleine Datei. Empfehlung: Vor dem Betrieb auch grössere Dateien hochladen und prüfen. |
| T6 | Gesamttest: alles läuft in einem frischen Lab mit Schritten von README.md | 16.12.2026, 22:40–22:59 | Emanuel | Bestanden | ![T6 Deploy](docs/images/T6-deploy.png) ![T6 Ergebnis](docs/images/T6-ergebnis.png) ![T6 Cleanup](docs/images/T6-cleanup.png) | In einem frischen Lab laufen `deploy.sh`, der Assistent mit der internen DB-IP, der Login, ein Datei-Upload und `cleanup.sh` nur mit dem README und ohne Abweichung sauber durch. Nach dem Cleanup waren beide Server beendet und beide Security Groups gelöscht. Empfehlung: Die AMI-ID kurz vor der Abgabe nochmals prüfen, weil eine feste ID ungültig werden kann. |

## 7. Fazit
## 8. Quellen

## 8. Quellen

### 8.1 Quellen

| Quelle | Verwendet für | Link |
|---|---|---|
| Nextcloud | Einleitung | [nextcloud.com](https://nextcloud.com/de/) |
| Nextcloud Download | Nextcloud Archiv für den Webserver | [nextcloud.com/de/install](https://nextcloud.com/de/install/) |
| Nextcloud Systemanforderungen | PHP-Version, PHP-Module und Apache | [docs.nextcloud.com](https://docs.nextcloud.com/server/stable/admin_manual/installation/system_requirements.html) |
| AWS CLI EC2-Referenz | Befehle in `deploy.sh` und `cleanup.sh` | [docs.aws.amazon.com](https://docs.aws.amazon.com/cli/latest/reference/ec2/) |
| Ubuntu-Images auf AWS finden | Auswahl der AMI-ID | [documentation.ubuntu.com](https://documentation.ubuntu.com/aws/aws-how-to/instances/find-ubuntu-images) |
| Schulunterlagen IaC mit AWS CLI | Aufbau der Skripte, Vorbild für `deploy.sh` | [gbssg.gitlab.io](https://gbssg.gitlab.io/m346/iac-aws-cli/) |

### 8.2 Hilfsmittel

Wir haben bei Erklärungen, Textentwürfen und der Fehlersuche KI genutzt. Jedes Gruppenmitglied kann den Code seines Teils erklären.

| Hilfsmittel | Link |
|---|---|
| Claude (Anthropic) | [claude.ai](https://claude.ai) |
| Gemini (Google) | [gemini.google.com](https://gemini.google.com) |