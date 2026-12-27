# 🧰 Installation und Verwaltung

**Deutsch** · [English](installation.md)

Diese Anleitung führt dich von der leeren Linux-Kiste bis zur laufenden Seite und erklärt danach den Alltag: Einstellungen ändern, Updates einspielen, neu starten, sichern. Vorkenntnisse brauchst du nicht, nur ein Terminal.

---

## 📖 Inhalt

- [Welcher Weg passt?](#-welcher-weg-passt)
- [Vorbereitung](#-vorbereitung)
- [Installation Schritt für Schritt](#-installation-schritt-für-schritt)
- [Nach der Installation](#-nach-der-installation)
- [Verwalten mit fpp-control](#-verwalten-mit-fpp-control)
- [Dateien und Ordner](#-dateien-und-ordner)
- [Umstieg von einer Installation von Hand](#-umstieg-von-einer-installation-von-hand)
- [Fehlersuche](#-fehlersuche)

---

## 🧭 Welcher Weg passt?

| Weg | Gut für | Verwaltung |
|---|---|---|
| **Geführt, mit Docker** (Empfehlung) | die meisten; die App läuft getrennt vom übrigen System | `sudo fpp-control` |
| **Geführt, ohne Container** | Rechner ohne Docker, mit Python 3.11 oder neuer und systemd | `sudo fpp-control` |
| [Docker Compose von Hand](../README.de.md#docker-compose) | wer seine Compose-Datei selbst pflegt | `docker compose` |
| [Docker Swarm](../README.de.md#docker-swarm) | vorhandene Swarm-Umgebungen | `docker stack deploy` |

Diese Seite beschreibt die beiden geführten Wege. `fpp-control` verwaltet nur Installationen, die es selbst angelegt hat.

---

## 📝 Vorbereitung

**Das brauchst du:**

- Einen Linux-Rechner, der dauerhaft läuft und den FPP im Netz erreicht, z. B. einen kleinen Server oder einen Raspberry Pi. Das Skript ist unter Debian 12 getestet und für Debian, Ubuntu und Raspberry Pi OS gedacht.
- Einen Benutzer mit `sudo`-Rechten und eine Internetverbindung.
- Die **IP-Adresse deines FPP**. Gib ihm im Router eine feste Adresse, sonst findet die App ihn eines Tages nicht mehr.
- Auf dem FPP angelegte **Playlists**: mindestens eine Show und eine Playlist mit den Wunschliedern.

**Nur wenn du es nutzen willst, vorher bereitlegen:**

| Für | Bereitlegen |
|---|---|
| Zugriff aus dem Internet | Domain oder DynDNS-Name, siehe [Aus dem Internet erreichbar machen](internet-access.de.md) |
| Cloudflare Tunnel | Tunnel-Token aus dem Cloudflare-Dashboard |
| Tagescode an der Matrix | Name des Pixel-Overlay-Modells im FPP |
| Musik am Handy | Adresse des FalconBeat-Servers |
| Spenden | Link zum PayPal-Pool oder Nutzername bei Buy me a Coffee |

Noch keinen FPP zur Hand? Die Installation bietet dann eine Vorschau mit Beispieldaten an.

---

## 🚀 Installation Schritt für Schritt

Auf dem Linux-Rechner diese Zeile ausführen:

```bash
curl -fsSL https://raw.githubusercontent.com/TimUx/fpp-web-control/main/install.sh | sudo bash
```

Willst du das Skript vorher lesen, lade es erst herunter:

```bash
curl -fsSLO https://raw.githubusercontent.com/TimUx/fpp-web-control/main/install.sh
```

```bash
sudo bash install.sh
```

**So bedienst du die Fragen:**

- **Enter** übernimmt den Vorschlag in `[eckigen Klammern]`.
- Bei Listen gibst du die **Nummer** ein.
- Ein einzelnes **`-`** leert einen Vorschlag.
- **Strg+C** bricht ab.

Die App wird erst eingerichtet, wenn du am Ende zustimmst. Nur wenn Docker fehlt, fragt das Skript schon vorher, ob es Docker installieren soll.

### 1. Variante und Ordner

Docker oder ohne Container, dazu der Ordner für Einstellungen und Daten (Standard `/opt/fpp-web-control`). Auf Rechnern, für die es kein fertiges Image gibt, baut das Skript es selbst. Das kann einige Minuten dauern.

### 2. Deine Seite

Name der Lichtershow, Sprache der Seite und Zeitzone. Nach der Zeitzone richten sich alle Showzeiten.

### 3. Falcon Player

Du gibst die Adresse des FPP ein, und das Skript prüft sofort, ob er antwortet. Danach wählst du aus seinen Playlists die **Show-Knöpfe**, die **Wunschliste** und den Hintergrund-Effekt:

```text
Playlist für Knopf 1 (leer = fertig)
  1) show
  2) kids
  3) wunschliste
  Nummer oder Name eingeben.
  [show] > 1
Beschriftung des Knopfs
  [Show starten] >
```

### 4. Saison, Showzeiten und Untertitel

Erster und letzter Tag, tägliche Start- und Endzeit und auf Wunsch feste Uhrzeiten für automatische Shows. Daraus entsteht ein Vorschlag für den Untertitel der Seite mit Zeitraum, Uhrzeit und Adresse.

### 5. Zugangsschutz

| Auswahl | Bedeutung |
|---|---|
| Kein Code | Jeder, der die Adresse kennt, kann Shows starten |
| Fester Code | Ein Code, z. B. auf einem Schild am Haus |
| Tagescode an der Matrix | Wechselt täglich, nur vor dem Haus lesbar |

Ist die Seite aus dem Internet erreichbar, solltest du einen Schutz wählen. Mehr dazu: [Zugangsschutz](../README.de.md#-zugangsschutz).

### 6. Port und Reverse Proxy

Besucher vor dem Haus nutzen mobile Daten. Für sie muss die Seite über HTTPS aus dem Internet erreichbar sein.

| Auswahl | Was das Skript einrichtet | Was du noch tust |
|---|---|---|
| **Nur im Heimnetz** | Port, Standard 8080 | nichts; gut zum Ausprobieren |
| **Cloudflare Tunnel** (nur mit Docker) | den Tunnel neben der App | im Cloudflare-Dashboard den *Public Hostname* anlegen; das Skript nennt dir die Werte |
| **Caddy** | Reverse Proxy mit automatischem HTTPS | Ports 80 und 443 am Router freigeben, Domain auf deinen Anschluss zeigen lassen |
| **Vorhandener Reverse Proxy** | für Traefik in Docker die Labels, für andere eine Beispielkonfiguration (Caddy und nginx) | die Weiterleitung in deinem Proxy eintragen (bei Traefik nicht nötig) |

Du kannst mit „Nur im Heimnetz“ anfangen und später mit `sudo fpp-control network` wechseln.

### 7. Optionale Funktionen

Liedwünsche und Lautstärke, [Musik am Handy](../README.de.md#-musik-auf-dem-besucher-gerät-falconbeat), Spenden, Kanäle im Fußbereich, [Benachrichtigungen](../NOTIFICATIONS.de.md) und [Betriebsarten](modes.de.md). Alles davon geht auch später.

### 8. Zusammenfassung

Du siehst alle Angaben auf einen Blick, kannst jeden Abschnitt noch einmal ändern und startest dann die Installation. Am Ende steht die Adresse deiner Seite.

Schlägt etwas fehl, starte das Skript einfach noch einmal: Hatte die Einrichtung schon begonnen, sind deine Antworten gespeichert und erscheinen als Vorschläge.

---

## ✅ Nach der Installation

1. **Seite öffnen:** die angezeigte Adresse im Browser aufrufen, im Heimnetz z. B. `http://192.168.1.50:8080`.
2. **Zustand prüfen:**

   ```bash
   sudo fpp-control status
   ```

   Beide Zeilen sollten einen grünen Haken haben: „Die App läuft“ und „Der FPP ist erreichbar“.
3. **Eine Show starten.** Außerhalb der Showzeiten sind die Knöpfe gesperrt. Zum Ausprobieren gibt es den [Testmodus](modes.de.md): in `sudo fpp-control` unter „Einstellungen ändern → Betriebsarten“ ein Geheimnis setzen (`neu` erzeugt eines), dann zeigt `sudo fpp-control links` den Link zum Einschalten.
4. **Von außen testen**, falls die Seite im Internet steht: am Handy das WLAN ausschalten und die Adresse öffnen. Siehe [Von außen testen](internet-access.de.md#-von-außen-testen).

---

## 🔧 Verwalten mit fpp-control

```bash
sudo fpp-control
```

öffnet das Menü:

```text
🎄 FPP Web Control  v1.17.0 · Docker · läuft
   http://192.168.1.50:8080

Was möchtest du tun?
  1) Status anzeigen
  2) Einstellungen ändern
  3) App neu starten
  4) Nach Updates suchen und einspielen
  5) Protokoll ansehen (Fehlersuche)
  6) Netzwerk: Port, Domain, Reverse Proxy
  7) Umschalt-Links für die Betriebsarten
  8) Sicherung erstellen
  9) Sicherung zurückspielen
  10) App stoppen
  11) Deinstallieren
  12) Beenden
```

Alles geht auch als direkter Befehl:

| Befehl | Zweck |
|---|---|
| `sudo fpp-control status` | Läuft die App, ist der FPP erreichbar? |
| `sudo fpp-control config` | Einstellungen im Menü ändern |
| `sudo fpp-control get [NAME]` | Eine oder alle Einstellungen zeigen |
| `sudo fpp-control set NAME WERT` | Eine Einstellung ändern und übernehmen |
| `sudo fpp-control unset NAME` | Eine Einstellung auf den Standard zurücksetzen |
| `sudo fpp-control network` | Port, Domain und Reverse Proxy ändern |
| `sudo fpp-control update [VERSION]` | Update einspielen oder eine bestimmte Version |
| `sudo fpp-control restart` | App neu starten |
| `sudo fpp-control stop` / `start` | App anhalten und wieder starten |
| `sudo fpp-control logs [-f]` | Protokoll zeigen, mit `-f` fortlaufend (Ende mit Strg+C) |
| `sudo fpp-control links` | Umschalt-Links für Handbetrieb, Test- und Veranstaltungsmodus |
| `sudo fpp-control backup` | Sicherung erstellen |
| `sudo fpp-control restore [DATEI]` | Sicherung zurückspielen |
| `sudo fpp-control uninstall` | App entfernen |
| `sudo fpp-control help` | Diese Übersicht im Terminal |

`-y` beantwortet Rückfragen mit Ja, z. B. `sudo fpp-control -y update`.

> **Warteschlange:** Ein Neustart leert sie. Spielt gerade etwas oder warten Wünsche, fragt `fpp-control` deshalb vorher nach. Mit `-y` entfällt diese Rückfrage.

### Einstellungen ändern

**Im Menü:** `sudo fpp-control config`, Gruppe wählen, Nummer der Einstellung eingeben. `standard` setzt sie zurück. Bei einigen Gruppen startet `a` die geführte Einrichtung. Übernommen wird alles zusammen, wenn du „Fertig“ wählst; die App startet dafür kurz neu.

**Direkt**, zum Beispiel:

```bash
sudo fpp-control set FPP_SHOW_END_TIME 21:30
```

```bash
sudo fpp-control set SITE_NAME "🎄 Lichtershow Musterstadt 🎄"
```

```bash
sudo fpp-control set FPP_SHOW_SCHEDULE "17:00=playlist2,19:00=playlist1"
```

Ungültige Werte lehnt `fpp-control` ab. Alle Namen und ihre Bedeutung stehen in der [Konfiguration](../README.de.md#-konfiguration).

**Von Hand:** `/opt/fpp-web-control/.env` bearbeiten und danach `sudo fpp-control restart` ausführen.

> Gibt es zusätzlich eine `config/config.json`, haben die Werte dort Vorrang. `fpp-control` weist beim Ändern darauf hin.

### Updates einspielen

```bash
sudo fpp-control update
```

1. Aktualisiert zuerst `fpp-control` selbst.
2. Sucht das neueste Release und fragt, ob du wechseln willst.
3. Lädt alles herunter, während die alte Version weiterläuft.
4. Erstellt eine Sicherung und startet die neue Version.
5. Antwortet sie nicht, kommt die alte zurück.

Eine bestimmte Version, auch eine ältere, wählst du so:

```bash
sudo fpp-control update v1.17.0
```

Automatische Updates gibt es bewusst nicht, damit während der Showzeit nichts neu startet.

### Port, Domain oder Reverse Proxy ändern

`sudo fpp-control network` stellt dieselben Fragen wie die Installation, mit den bisherigen Werten als Vorschlag. So wechselst du zum Beispiel vom Heimnetz zu Caddy oder zum Cloudflare Tunnel.

### Sichern und zurückspielen

`sudo fpp-control backup` packt Einstellungen und Daten (Statistik, Geheimnis für den Tagescode) in eine Datei unter `/opt/fpp-web-control/backups/`. Vor jedem Update und jedem Zurückspielen geschieht das von selbst. Die letzten 10 Sicherungen bleiben erhalten.

Die Dateien enthalten auch Zugangscode und Tokens. Bewahre Kopien also sicher auf, am besten zusätzlich auf einem anderen Rechner. `sudo fpp-control restore` zeigt die vorhandenen Sicherungen zur Auswahl.

### Deinstallieren

`sudo fpp-control uninstall` entfernt die App. Einstellungen, Statistik und Sicherungen bleiben liegen, außer du bestätigst ihre Löschung ausdrücklich. Docker, Python und Caddy bleiben installiert.

---

## 📁 Dateien und Ordner

Alles liegt unter `/opt/fpp-web-control` (oder dem Ordner, den du gewählt hast):

| Pfad | Inhalt |
|---|---|
| `.env` | Alle Einstellungen der App |
| `data/` | Statistik, Genres, Geheimnis für den Tagescode |
| `config/` | Optional: `config.json` (hat Vorrang vor `.env`) |
| `backups/` | Sicherungen |
| `docker-compose.yml` | Nur Docker: wird bei jeder Änderung neu geschrieben |
| `docker-compose.override.yml` | Nur Docker: Platz für deine eigenen Ergänzungen, wird nie überschrieben |
| `releases/`, `current` | Nur ohne Container: die aktuelle und die vorige Version |
| `proxy-example.txt` | Beispiel für einen vorhandenen Reverse Proxy |

Außerhalb davon: `/usr/local/bin/fpp-control` (das Programm), `/etc/fpp-control.conf` (wie installiert wurde) und ohne Container `/etc/systemd/system/fpp-control.service`.

---

## 🔁 Umstieg von einer Installation von Hand

Beispiel für eine bisherige Installation mit Docker Compose in `~/fpp-web-control`:

1. In den alten Ordner wechseln und die alte App beenden. Zwei Instanzen würden denselben FPP steuern:

   ```bash
   cd ~/fpp-web-control
   ```

   ```bash
   docker compose down
   ```

2. **Im selben Ordner** die Installation starten. Sie findet die `.env` und bietet deren Werte als Vorschläge an:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/TimUx/fpp-web-control/main/install.sh | sudo bash
   ```

3. Die Statistik übernehmen:

   ```bash
   sudo fpp-control stop
   ```

   ```bash
   sudo cp -a data/. /opt/fpp-web-control/data/
   ```

   ```bash
   sudo fpp-control start
   ```

Einstellungen aus einer `config/config.json` übernimmt das Skript nicht. Trage sie über die Fragen oder `sudo fpp-control config` ein. Den alten Ordner kannst du löschen, sobald alles läuft.

---

## 🩺 Fehlersuche

Erst der Zustand, dann das Protokoll:

```bash
sudo fpp-control status
```

```bash
sudo fpp-control logs
```

| Problem | Was tun |
|---|---|
| „Der FPP ist nicht erreichbar“ | Ist er an? Mit Docker funktionieren Namen wie `fpp.local` oft nicht, dann die IP-Adresse eintragen: `sudo fpp-control set FPP_BASE_URL http://192.168.1.100` |
| „Port … ist schon belegt“ | Einen anderen Port eingeben, z. B. 8081 |
| Caddy lässt sich nicht auswählen | Port 80 oder 443 ist belegt, z. B. durch einen anderen Webserver. Dann „Ich habe schon einen Reverse Proxy“ wählen |
| Shows starten eine oder zwei Stunden versetzt | Zeitzone prüfen: `sudo fpp-control set TZ Europe/Berlin` |
| „cloudflared läuft nicht richtig“ | Meist ein falscher Tunnel-Token; mit `sudo fpp-control network` neu eingeben |
| Kein HTTPS-Zertifikat mit Caddy | Domain und Portfreigaben prüfen, siehe [Fehlersuche im Internet-Guide](internet-access.de.md#️-fehlersuche) |
| „Python 3.11 oder neuer fehlt“ | Die Variante mit Docker nehmen |
| Eine Änderung wirkt nicht | Steht der Wert auch in `config/config.json`? Der dort hat Vorrang |
| „GitHub ist nicht erreichbar“ | Internetverbindung und DNS des Rechners prüfen |

Kommst du nicht weiter, hilft ein [Issue auf GitHub](https://github.com/TimUx/fpp-web-control/issues) mit der Ausgabe von `sudo fpp-control status` und den letzten Zeilen des Protokolls. Entferne vorher Zugangscodes, Tokens und private Adressen.
