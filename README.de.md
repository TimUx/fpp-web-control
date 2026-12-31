# 🎄 FPP Web Control

**Deutsch** · [English](README.md)

**Web-Steuerung für den Falcon Player (FPP) – für interaktive Weihnachts- und Lichtershows**

Besucher starten per Smartphone Shows, wünschen sich Lieder, hören die Musik synchron auf dem eigenen Gerät und können spenden. Sie sprechen dabei nur mit dieser Web-App, nie direkt mit dem Falcon Player.

[![Docker](https://img.shields.io/badge/docker-%230db7ed.svg?style=for-the-badge&logo=docker&logoColor=white)](https://www.docker.com/)
[![Python](https://img.shields.io/badge/python-3.11+-blue.svg?style=for-the-badge&logo=python&logoColor=white)](https://www.python.org/)
[![Flask](https://img.shields.io/badge/flask-%23000.svg?style=for-the-badge&logo=flask&logoColor=white)](https://flask.palletsprojects.com/)

---

## 📖 Inhaltsverzeichnis

- [Features](#-features)
- [Screenshots](#-screenshots)
- [Schnellstart](#-schnellstart)
- [Konfiguration](#-konfiguration)
- [Sprachen](#-sprachen)
- [Zugangsschutz](#-zugangsschutz)
- [Handbetrieb, Testmodus, Veranstaltungsmodus](#-handbetrieb-testmodus-veranstaltungsmodus)
- [Musik auf dem Besucher-Gerät (FalconBeat)](#-musik-auf-dem-besucher-gerät-falconbeat)
- [Benachrichtigungen](#-benachrichtigungen)
- [Deployment](#-deployment)
- [API](#-api)
- [Entwicklung](#-entwicklung)
- [FAQ](#-faq)
- [Lizenz](#-lizenz)

Weitere Dokumente: [Installation und Verwaltung](docs/installation.de.md), [Betriebsarten](docs/modes.de.md) (Handbetrieb, Test, Veranstaltung), [Genre-Filter](docs/genres.de.md), [Aus dem Internet erreichbar machen](docs/internet-access.de.md), [deploy/README.de.md](deploy/README.de.md) (Reverse Proxy und FalconBeat), [NOTIFICATIONS.de.md](NOTIFICATIONS.de.md) (Benachrichtigungen), [ARCHITECTURE.md](ARCHITECTURE.md) (Aufbau), [CHANGELOG.md](CHANGELOG.md).

---

## ✨ Features

### Für Besucher

- **Shows starten**: beliebig viele Show-Knöpfe, jeder startet eine FPP-Playlist (z. B. Hauptshow, Kindershow, Retro-Show) und zeigt ihre Spielzeit
- **Lieder wünschen**: Liste aus einer FPP-Playlist, Warteschlange mit Platz und geschätzter Wartezeit, eigene Wünsche sind markiert
- **Lieder finden**: Suche, Sortierung (A–Z, beliebt, kurz zuerst) und Filter nach [Genre](docs/genres.de.md) wie „Rock & Metal“ oder „Schlager“
- **„Jetzt läuft“**: Titel und Restzeit des aktuellen Lieds stehen oben auf der Seite
- **Musik auf dem eigenen Gerät**: Ein Knopf spielt die Musik synchron zur Lichtershow im Browser ab (benötigt [FalconBeat](#-musik-auf-dem-besucher-gerät-falconbeat))
- **Countdown** zur nächsten geplanten Show mit Showart und Uhrzeit
- **Spenden**: PayPal-Pool und optional „Buy me a Coffee“
- **Für das Handy gebaut**: große Tippflächen, weihnachtliches Design, Unterstützung für Screenreader und „Bewegung reduzieren“
- **Als App installierbar**: „Zum Startbildschirm hinzufügen“ legt ein Icon an, die Seite öffnet dann ohne Browserleiste (ohne Offline-Modus, alles kommt weiter live vom Server; Installation nur über HTTPS)
- **Mehrsprachig**: Deutsch und Englisch, passend zur Browsersprache, mit Umschalter; weitere Sprachen lassen sich ergänzen

### Für Betreiber

- **Zeitsteuerung**: Saison (Datum) und tägliche Showzeiten, außerhalb sind die Knöpfe gesperrt
- **Zeitplan**: automatische Shows zu frei einstellbaren Uhrzeiten
- **Hintergrund-Effekt**: läuft automatisch, wenn nichts gespielt wird; außerhalb der Showzeiten bleibt er unangetastet (z. B. als normale Weihnachtsbeleuchtung bis spät abends)
- **Lautstärke**: optional setzt die App die Lautstärke des FPP beim Start einer Show oder eines Wunschs, auch nach Uhrzeit gestaffelt, und danach wieder zurück
- **Veranstaltungsmodus**: zwischen Shows und Wünschen Musik aus einer Playlist samt Hintergrund und Tagescode, dazu regelmäßig eine Zufallsauswahl aus der Wunschliste
- **Testmodus**: Shows und Wünsche außerhalb der Showzeiten ausprobieren, schaltet sich von selbst ab
- **Handbetrieb**: die App bei Veranstaltungen von Hand abschalten – aus dem FPP (Scheduler, Playlist) oder per Lesezeichen – und danach wieder einschalten
- **Zugangsschutz**: fester Code oder ein täglich wechselnder Code, den eine Pixel-Matrix am Haus anzeigt
- **Faire Wünsche**: Obergrenzen pro Gerät und für die Warteschlange
- **Statistiken**: Show-Starts und Liedwünsche mit Diagrammen, nach Jahren getrennt; vergangene Jahre im Archiv
- **Benachrichtigungen**: MQTT, ntfy, Home Assistant, Webhook
- **Datenschutzfreundlich**: Schriften, Symbole und Bibliotheken werden selbst ausgeliefert, Besucher bauen keine Verbindung zu Google Fonts oder CDNs auf
- **Docker Secrets**: jede Einstellung kann aus einer Datei gelesen werden

---

## 📸 Screenshots

Aufgenommen auf Handybreite mit Beispieldaten.

| Startseite | Während eines Wunschlieds | Wunschliste |
|---|---|---|
| <img src="docs/screenshots/main.png" width="230" alt="Startseite mit Countdown und Knöpfen"> | <img src="docs/screenshots/playing.png" width="230" alt="Jetzt-läuft-Karte mit Restzeit, Musik-Knopf und Warteschlange mit eigenen Wünschen"> | <img src="docs/screenshots/requests.png" width="230" alt="Liste der wünschbaren Lieder"> |
| Countdown zur nächsten Show, darunter „Lied wünschen“, „Spenden“ und die Show-Knöpfe mit Spielzeit | Titel und Restzeit, „Musik hören“, eigene Wünsche mit Platz und Wartezeit | Suche, Sortierung und Genre-Filter; Titel aus der Note der FPP-Playlist |

| Tagescode an der Matrix | Außerhalb der Showzeiten | Veranstaltungsmodus | Spenden | Statistik |
|---|---|---|---|---|
| <img src="docs/screenshots/access_code.png" width="170" alt="Dialog für den Zahlencode von der Matrix über der Startseite"> | <img src="docs/screenshots/outside_window.png" width="170" alt="Gesperrte Knöpfe mit Hinweis auf den Showzeitraum"> | <img src="docs/screenshots/event_mode.png" width="170" alt="Startseite im Veranstaltungsmodus, zwischendurch läuft Musik"> | <img src="docs/screenshots/donation.png" width="170" alt="Spendenseite mit PayPal und Buy me a Coffee"> | <img src="docs/screenshots/statistics.png" width="170" alt="Statistikseite mit Diagramm"> |

---

## 🚀 Schnellstart

### Voraussetzungen

- Ein Linux-Rechner im Heimnetz (Debian, Ubuntu, Raspberry Pi OS), der den Falcon Player (FPP) erreicht, und `sudo`-Rechte
- Die IP-Adresse des FPP und dort angelegte Playlists (Show, optional Kindershow, Wunschliste)

### In drei Schritten zur eigenen Seite

**1. Installation starten**

```bash
curl -fsSL https://raw.githubusercontent.com/TimUx/fpp-web-control/main/install.sh | sudo bash
```

**2. Fragen beantworten.** Enter übernimmt jeweils den Vorschlag. Die App wird erst eingerichtet, wenn du am Ende zustimmst.

| Abschnitt | Worum es geht |
|---|---|
| Variante | Mit Docker (empfohlen; wird auf Wunsch installiert) oder ohne Container als Systemdienst |
| Seite | Name, Sprache, Zeitzone |
| Falcon Player | Adresse mit Verbindungstest, Show-Knöpfe und Wunschliste aus den Playlists deines FPP |
| Zeiten | Saison, tägliche Showzeiten, automatische Shows |
| Zugangsschutz | Kein Code, fester Code oder Tagescode an der Matrix |
| Netzwerk | Port und Reverse Proxy: keiner, Caddy mit HTTPS, Cloudflare Tunnel (nur mit Docker) oder ein vorhandener |
| Optional | FalconBeat, Spenden, Kanäle, Benachrichtigungen, Lautstärke, Betriebsarten |

**3. Seite öffnen.** Die Adresse steht am Ende der Installation, im Heimnetz z. B. `http://192.168.1.50:8080`. Ob alles läuft, zeigt:

```bash
sudo fpp-control status
```

Jeder Schritt im Detail, Vorbereitung und Fehlersuche: **[Installation und Verwaltung](docs/installation.de.md)**. Damit Besucher die Seite unterwegs erreichen: [Aus dem Internet erreichbar machen](docs/internet-access.de.md).

### Verwalten

`sudo fpp-control` öffnet ein Menü für alles Weitere. Die wichtigsten Befehle direkt:

| Aufgabe | Befehl |
|---|---|
| Einstellungen im Menü ändern | `sudo fpp-control config` |
| Eine Einstellung ändern | `sudo fpp-control set FPP_SHOW_END_TIME 21:30` |
| Port, Domain, Reverse Proxy ändern | `sudo fpp-control network` |
| Update einspielen (mit Sicherung) | `sudo fpp-control update` |
| App neu starten | `sudo fpp-control restart` |
| Protokoll mitlesen | `sudo fpp-control logs -f` |
| Sichern, zurückspielen | `sudo fpp-control backup`, `sudo fpp-control restore` |
| App entfernen | `sudo fpp-control uninstall` |

Startet eine neue Version nicht, kehrt `update` zur alten zurück. Läuft gerade eine Show oder warten Wünsche, fragt `fpp-control` vor einem Neustart nach. [Alle Befehle erklärt](docs/installation.de.md#-verwalten-mit-fpp-control).

Du hast die App bisher von Hand betrieben? So geht der [Umstieg](docs/installation.de.md#-umstieg-von-einer-installation-von-hand).

### Installation von Hand (Docker Compose)

Für alle, die ihre Compose-Datei selbst pflegen. `fpp-control` verwaltet diese Installation nicht.

```bash
git clone https://github.com/TimUx/fpp-web-control.git
cd fpp-web-control
cp .env.example .env
```

In `.env` mindestens diese Werte anpassen:

```bash
SITE_NAME="🎄 Meine Lichtershow 🎄"
FPP_BASE_URL=http://192.168.1.100
FPP_SHOWS="Show=Show starten|Kids=Kids-Show starten"
FPP_PLAYLIST_REQUESTS=wishlist
FPP_SHOW_START_DATE=2026-12-01
FPP_SHOW_END_DATE=2027-01-06
FPP_SHOW_START_TIME=16:30
FPP_SHOW_END_TIME=21:00
ACCESS_CODE=
```

Dann starten und im Browser `http://localhost:8080` öffnen:

```bash
docker compose up -d
```

Ohne `.env` und ohne `config.json` startet der Container mit Standardwerten. Für Docker Swarm siehe [Deployment](#-deployment).

### Titel in der Wunschliste

Als Titel wird die **Note** des Eintrags aus dem FPP-Playlist-Editor angezeigt. Ohne Note erscheint der Name der Sequenz ohne Dateiendung.

### Genre-Filter in der Wunschliste

Die App ermittelt das Genre jedes Wunschlieds und zeigt über der Liste ein Auswahlfeld „Alle Genres“, sobald es mindestens zwei Genres gibt. Die Erkennung läuft von selbst. Nachhelfen kannst du so:

- **Genre in Klammern in die Note** des Playlist-Eintrags schreiben: `Carol of the Bells ( Classic )` oder `Ein bisschen Weihnachten ( Sophia / Pop )`.
- **Genre-Playlists auf dem FPP** anlegen (`Rock`, `Klassik`, `Kids` …), die das Lied enthalten.
- Einen kostenlosen **AcoustID-Schlüssel** setzen (`ACOUSTID_API_KEY`), dann erkennt die App Lieder am akustischen Fingerabdruck.

`GENRE_DETECTION=tags` verzichtet auf Anfragen ins Internet, `off` schaltet den Filter ab. Alle Quellen, ihre Reihenfolge und Sonderfälle: [docs/genres.de.md](docs/genres.de.md).

---

## 🔧 Konfiguration

Jede Einstellung kann auf drei Wegen gesetzt werden. Bei mehreren Angaben gewinnt die weiter oben stehende:

1. **`config/config.json`** (Schlüssel in der Spalte „config.json“)
2. **Datei per `<VARIABLE>_FILE`**, z. B. `ACCESS_CODE_FILE=/run/secrets/fpp_access_code` (Docker Secrets)
3. **Umgebungsvariable** (Spalte „Variable“)

Mit der geführten Installation änderst du alles bequem über `sudo fpp-control config` oder `sudo fpp-control set VARIABLE WERT`; die Werte stehen dann in `/opt/fpp-web-control/.env` ([mehr](docs/installation.de.md#einstellungen-ändern)). Der Rest dieses Abschnitts gilt für Installationen von Hand.

Die mitgelieferte `docker-compose.yml` lädt die Datei `.env`, in `docker-stack.yml` stehen die Variablen direkt in der Datei (siehe [Deployment](#-deployment)).

Änderungen in `config.json` wirken nach `docker compose restart`, Änderungen in `.env` erst nach `docker compose up -d` (ein `restart` liest die Datei nicht neu ein). Vollständige Beispiele: [`config/config.example.json`](config/config.example.json) und [`.env.example`](.env.example).

### Seite

| Variable | config.json | Beschreibung | Standard |
|---|---|---|---|
| `SITE_NAME` | `siteName` | Name der Show (Überschrift, Tab-Titel) | „FPP Lichtershow“ in der Sprache des Besuchers |
| `SITE_SUBTITLE` | `siteSubtitle` | Zeiten und Adresse; Zeilenumbrüche mit `\n`. Außerhalb der Showzeiten offen, während der Showzeiten eingeklappt | „Fernsteuerung für den Falcon Player“ |
| `SITE_DESCRIPTION` | `siteDescription` | Kurztext für Suchmaschinen und Link-Vorschauen | Standardtext in der Sprache des Besuchers |
| `SITE_IMAGE_URL` | `siteImageUrl` | Vollständige URL eines Vorschaubilds für geteilte Links | leer |
| `APP_LANGUAGE` | `language` | Sprache der Seiten: `auto` = Browsersprache des Besuchers mit Umschalter, oder fest `de`, `en` | `auto` |
| `APP_DEFAULT_LANGUAGE` | `defaultLanguage` | Sprache, wenn es für die Browsersprache keine Übersetzung gibt, und für Benachrichtigungen | `en` |
| `TZ` | – | Zeitzone, nach der sich alle Showzeiten richten, z. B. `Europe/Berlin` (ohne sie läuft der Container in UTC) | Zeitzone des Systems |
| `PREVIEW_MODE` | `previewMode` | Vorschau ohne FPP mit Beispieldaten | `false` |

### FPP und Playlists

| Variable | config.json | Beschreibung | Standard |
|---|---|---|---|
| `FPP_BASE_URL` | `fppBaseUrl` | Adresse des FPP | `http://fpp.local` |
| `FPP_FALLBACK_URLS` | `fppFallbackUrls` | Weitere Adressen desselben FPP, durch Komma getrennt (z. B. seine WLAN-Adresse `http://192.168.1.71`). Antwortet `FPP_BASE_URL` nicht, nutzt die App die erste, die antwortet, und prüft jede Minute, ob `FPP_BASE_URL` wieder geht | leer |
| `FPP_SHOWS` | `shows` | Die Show-Knöpfe, siehe unten | die zwei klassischen Knöpfe |
| `FPP_PLAYLIST_1`, `FPP_PLAYLIST_2` | `playlist1`, `playlist2` | Nur ohne `FPP_SHOWS`: Playlists der zwei klassischen Knöpfe | `show 1`, `show 2` |
| `BUTTON_PLAYLIST_1`, `BUTTON_PLAYLIST_2` | `buttonPlaylist1Text`, `buttonPlaylist2Text` | Nur ohne `FPP_SHOWS`: deren Beschriftung | „Playlist 1 starten“, „Playlist 2 starten“ |
| `FPP_PLAYLIST_REQUESTS` | `playlistRequests` | Playlist mit den wünschbaren Liedern | `all songs` |
| `FPP_BACKGROUND_EFFECT` | `backgroundEffect` | FPP-Effekt, der im Leerlauf läuft (leer = keiner), siehe unten | `background` |
| `FPP_SHOW_VOLUME` | `showVolume` | Lautstärke am FPP während Shows und Wünschen: eine Zahl (`80`) oder beliebig viele Zeiträume (`16:00-18:00=90,18:00-20:00=75,20:00-21:00=50`), leer = App ändert die Lautstärke nicht | leer |
| `FPP_IDLE_VOLUME` | `idleVolume` | Lautstärke, sobald alles vorbei ist und der Hintergrund wieder läuft (z. B. `0`), leer = nicht ändern | leer |
| `FPP_POLL_INTERVAL_MS` | `fppPollIntervalMs` | Abfrage des FPP im Leerlauf; läuft etwas, wird alle 5 s abgefragt | `15000` |
| `CLIENT_STATUS_POLL_MS` | `clientStatusPollMs` | Abfrage durch den Browser im Leerlauf; läuft etwas, alle 4 s | `10000` |

### Showzeiten

| Variable | config.json | Beschreibung | Standard |
|---|---|---|---|
| `FPP_SHOW_START_DATE` | `showStartDate` | Erster Tag der Saison (`JJJJ-MM-TT`) | leer (kein Limit) |
| `FPP_SHOW_END_DATE` | `showEndDate` | Letzter Tag der Saison | leer (kein Limit) |
| `FPP_SHOW_START_TIME` | `showStartTime` | Tägliche Startzeit (`HH:MM`) | `16:30` |
| `FPP_SHOW_END_TIME` | `showEndTime` | Tägliche Endzeit; danach ist Ruhezeit | `22:00` |
| `FPP_SHOW_END_CHECK` | `showEndCheck` | Nichts starten, was über das Ende der Showzeit hinaus laufen würde (siehe unten) | `true` |
| `FPP_SHOW_END_TOLERANCE_MINUTES` | `showEndToleranceMinutes` | Puffer in Minuten, um den das Ende überschritten werden darf | `5` |
| `SCHEDULED_SHOWS_ENABLED` | `scheduledShowsEnabled` | Automatische Shows nach Zeitplan | `true` |
| `FPP_SHOW_SCHEDULE` | `showSchedule` | Zeitplan, siehe unten | 17:00 Playlist 2, 18–21 Uhr stündlich Playlist 1 |

**Ende der Showzeit:** Bevor eine Show startet oder ein Wunsch in die Warteschlange kommt, rechnet die App aus, wann alles zu Ende wäre: was gerade läuft (bei einer Show der Rest des Lieds plus alle folgenden Lieder der Playlist), alle wartenden Wünsche mit ihrem Vorspann und das Neue. Läge das Ende nach `FPP_SHOW_END_TIME` plus Puffer, wird abgelehnt, und der Besucher sieht, um wie viel Uhr es enden würde. Beispiel bei Showzeit bis 21:00 und 5 Minuten Puffer: Eine Kids-Show mit 17 Minuten geht um 20:56 nicht mehr, ein Lied mit 6 Minuten um 20:59 gerade noch (Ende 21:05). In der Wunschliste stehen Lieder, die nicht mehr passen, als „Zu lang für heute“. Die Längen kommen aus den FPP-Playlists; ist eine unbekannt, lässt die App den Start zu. Geplante Shows aus dem Zeitplan werden nicht geprüft.

**Vor einer geplanten Show:** Besucher können keine Show starten, die beim Beginn der nächsten geplanten Show (`FPP_SHOW_SCHEDULE`) noch laufen würde; sie würde sonst mittendrin abgebrochen. Ihr Knopf ist gesperrt und zeigt „Zu lang bis 19:36 Uhr“, ein Hinweis nennt die Alternativen: eine kürzere Show, falls noch eine passt, oder einzelne Lieder. Beispiel: Um 19:36 ist eine Show geplant, dann lässt sich um 19:21 eine Show mit 22 Minuten nicht mehr starten, die Kindershow mit 9 Minuten schon. Einen Puffer gibt es hier nicht. Die Prüfung gilt auch im Veranstaltungsmodus und unabhängig von `FPP_SHOW_END_CHECK`; sie entfällt, wenn `SCHEDULED_SHOWS_ENABLED=false` ist oder die Länge einer Show unbekannt ist.

Für Liedwünsche gilt dasselbe, samt allem, was noch läuft oder in der Warteschlange davor steht. Lieder, die nicht mehr passen, zeigen in der Wunschliste „Zu lang bis 19:36 Uhr“; passt gar nichts mehr, sagt der Hinweis auch das. Nach der geplanten Show geht es normal weiter. Gerechnet wird mit den Längen aus den Playlists: Durch kurze Pausen zwischen mehreren Wünschen kann das letzte Lied in seltenen Fällen ein paar Sekunden vor Schluss abgebrochen werden.

<img src="docs/screenshots/scheduled_conflict.png" width="230" alt="Hinweis auf die geplante Show; zu lange Shows sind gesperrt, die kürzere ist frei">

**Hintergrund-Effekt:** Vor jeder Show und jedem Wunsch hält die App ihn an und lässt ihn aus, bis nichts mehr läuft und kein Wunsch mehr wartet. Startet ihn währenddessen etwas anderes, z. B. der FPP-Scheduler, hält sie ihn wieder an. Innerhalb der Showzeiten sorgt sie dafür, dass er läuft, sobald nichts mehr spielt; sie fragt dazu beim FPP nach, ob er wirklich läuft, und startet ihn z. B. nach einem Neustart des FPP neu. Außerhalb der Showzeiten lässt sie ihn in Ruhe: Sie schaltet ihn weder ab noch ein. Nur wenn sie ihn selbst für eine Show oder einen Wunsch angehalten hat, der über das Ende der Showzeit hinaus lief, startet sie ihn danach wieder. So kann der FPP nach der Showzeit als normale Weihnachtsbeleuchtung weiterlaufen; ein- und ausschalten lässt sich das dann über den FPP-Scheduler.

**Lautstärke:** Mit `FPP_SHOW_VOLUME` setzt die App die Lautstärke für Shows und Wünsche. Zeiträume schreibst du als `VON-BIS=PROZENT`, durch Komma getrennt, so viele du willst, z. B. `16:00-18:00=90,18:00-20:00=75,20:00-21:00=50` (`16-18=90` geht auch, ein Zeitraum darf über Mitternacht gehen). Maßgeblich ist der Beginn eines Lieds: Ein laufendes Lied wird nicht leiser, der nächste Zeitraum gilt ab dem nächsten Lied. Beginnt ein Lied außerhalb aller Zeiträume, lässt die App die Lautstärke, wie sie ist. In `config.json` geht auch eine Liste: `[{"from": "16:00", "to": "18:00", "volume": 90}]`. Auch eine direkt am FPP gestartete Show bekommt diese Lautstärke. Mit `FPP_IDLE_VOLUME` geht sie zurück, sobald alles vorbei ist. Die App nutzt dafür den FPP-Befehl *Volume Set*, der die Einstellungsdatei des FPP nicht bei jeder Änderung neu schreibt; nach einer Unterbrechung zum FPP setzt sie die Lautstärke neu. Die Lautstärke am Handy (FalconBeat) betrifft das nicht. Einträge für die Lautstärke im FPP-Scheduler sollten dann entfallen, sonst stellen sich beide gegenseitig um.

**Show-Knöpfe:** Jeder Eintrag in `FPP_SHOWS` wird ein Knopf auf der Startseite, in dieser Reihenfolge, zwei pro Zeile unter „Lied wünschen“ und „Spenden“ und alle gleich groß; bei einer ungeraden Zahl steht der letzte mittig. Unter der Beschriftung zeigt jeder Knopf die Spielzeit seiner Playlist (z. B. „22 Min.“), ausgelesen aus dem FPP; bei Einträgen mit Sequenz oder Musik trägt der FPP die Längen selbst ein. Kurzform: `PLAYLIST=BESCHRIFTUNG`, Einträge mit `|` getrennt, z. B. `FPP_SHOWS="Show=Show starten|Kids=Kids-Show starten|Retro"` (ohne Beschriftung steht „Retro starten“ auf dem Knopf). Für Symbol und Kurznamen JSON verwenden – in `config.json` als Liste oder als JSON-Text in der Variablen:

```json
"shows": [
  { "playlist": "Show", "label": "Show starten" },
  { "playlist": "Kids", "label": "Kids-Show starten", "name": "Kindershow", "icon": "child-reaching" },
  { "playlist": "Retro", "label": "80er-Show", "icon": "music", "special": true }
]
```

| Feld | Bedeutung |
|---|---|
| `playlist` | Name der FPP-Playlist (Pflicht) |
| `label` | Text auf dem Knopf; Standard „<Playlist> starten“ in der Sprache des Besuchers |
| `name` | Kurzname für den Countdown („Nächste Kindershow“); ohne ihn steht beim ersten Knopf „Nächste Show“, bei den anderen der Playlist-Name in Anführungszeichen |
| `icon` | Symbol aus der Liste unten; Standard `star` (zweiter Knopf `child-reaching`) |
| `special` | `true` für eine Sonder-Show neben den Haupt-Shows (z. B. nach Genre oder mit Liedern vergangener Jahre): gleich groß, dezentere Farbe |

**Symbole für Show-Knöpfe:**

| Thema | Symbole |
|---|---|
| Weihnachten | `tree`, `snowflake`, `bell`, `sleigh`, `candy-cane`, `gift`, `gifts`, `snowman`, `holly-berry`, `star` |
| Kinder | `child-reaching`, `snowman`, `candy-cane` |
| Musik | `music`, `guitar` (Rock), `drum`, `microphone`, `microphone-lines` (Pop), `record-vinyl` (Hip-Hop), `headphones`, `sliders`, `bolt` (EDM), `compact-disc`, `radio`, `violin`, `piano` (Klassik), `feather` |
| Sonstiges | `masks-theater`, `crown`, `fire`, `heart`, `champagne-glasses` (Silvester), `wand-magic-sparkles`, `play`, `clock` |

Sie stammen aus Font Awesome Free 6.5.1 (CC BY 4.0); `violin` und `piano` sind eigens für dieses Projekt gezeichnet, weil es sie dort nicht gibt.

Die Knöpfe heißen in dieser Reihenfolge `playlist1`, `playlist2`, …; diese Namen gelten im Zeitplan und in der API. Ohne `FPP_SHOWS` zeigt die App wie bisher die zwei klassischen Knöpfe aus `FPP_PLAYLIST_1`/`_2` und `BUTTON_PLAYLIST_1`/`_2`.

**Zeitplan:** `UHRZEIT=PLAYLIST`, durch Komma getrennt. Als Playlist einen Knopf-Namen (`playlist1`, `playlist2`, …) oder den Namen einer FPP-Playlist angeben. Beispiel: `17:00=playlist2,19:00=playlist1`. Shows, die in die Ruhezeit fallen, werden übersprungen. In `config.json` geht auch eine Liste: `[{"time": "17:00", "playlist": "playlist2"}]`.

### Wünsche und Statistik

| Variable | config.json | Beschreibung | Standard |
|---|---|---|---|
| `MAX_WISHES_PER_DEVICE` | `maxWishesPerDevice` | Offene Wünsche pro Gerät, `0` = unbegrenzt | `2` |
| `MAX_QUEUE_LENGTH` | `maxQueueLength` | Länge der Warteschlange, `0` = unbegrenzt | `10` |
| `FPP_WISH_LEAD_IN_SEQUENCE` | `wishLeadInSequence` | Kurze Sequenz, die vor jedem Wunschlied läuft (Vorspann, siehe unten) | leer |
| `FPP_WISH_LEAD_IN_MEDIA` | `wishLeadInMedia` | Musikdatei zur Vorspann-Sequenz, z. B. `wunsch-intro.mp3` | leer (ohne Musik) |
| `FPP_WISH_LEAD_IN_SECONDS` | `wishLeadInSeconds` | Pause in Sekunden vor jedem Wunschlied, falls keine Vorspann-Sequenz gesetzt ist (höchstens 60), `0` = aus | `0` |
| `FPP_WISH_TITLE_ON_MATRIX` | `wishTitleOnMatrix` | Titel des Wunschs während des Vorspanns als Laufschrift an der Matrix zeigen | `false` |
| `FPP_WISH_TITLE_COLOR` | `wishTitleColor` | Farbe der Laufschrift (`#RRGGBB`) | wie `CODE_MATRIX_COLOR` |
| `FPP_WISH_TITLE_RENDERER` | `wishTitleRenderer` | `fpp` = der FPP zeichnet die Laufschrift selbst (flüssig; weicht die unten eingestellte Verkabelung von der im FPP ab, zeichnet die App); `app` = die App schickt jedes Bild (ältere FPP) | `fpp` |
| `FPP_WISH_TITLE_FONT` | `wishTitleFont` | Schrift für `fpp`, eine aus der Schriftliste des FPP | `FreeSansBold` |
| `STATISTICS_RETENTION_DAYS` | `statisticsRetentionDays` | Statistik-Einträge nach N Tagen löschen, `0` = nie | `0` |
| `GENRE_DETECTION` | `genreDetection` | Genre der Wunschlieder: `auto` = Note, Genre-Playlists, Tag der Musikdatei, sonst online erkennen; `tags` = ohne Online-Erkennung; `off` = kein Genre-Filter ([mehr](#genre-filter-in-der-wunschliste)) | `auto` |
| `ACOUSTID_API_KEY` | `acoustidApiKey` | Schlüssel für die Erkennung per Fingerabdruck (auch als `ACOUSTID_API_KEY_FILE`) | leer (nur Suche nach Name) |

**Vorspann vor Wünschen:** Mit [FalconBeat](#-musik-auf-dem-besucher-gerät-falconbeat) wird ein Wunschlied erst beim Start zum Server hochgeladen, und die Handys laden es danach herunter. Ohne Vorspann setzt die Musik am Handy deshalb einige Sekunden nach den Lichtern ein. Ein Vorspann von etwa 5 Sekunden überbrückt das: entweder eine eigene kurze Sequenz ohne Musik (z. B. ein Countdown auf der Matrix, Name der `.fseq`-Datei) oder eine reine Pause, in der die Lichter dunkel bleiben. Der Vorspann läuft nur vor Wünschen mit Musikdatei. Ohne FalconBeat ist er nicht nötig.

Die Vorspann-Sequenz kann eigene Musik haben (`FPP_WISH_LEAD_IN_MEDIA`). Die Musikdatei sollte so kurz sein wie die Sequenz, weil sie bei jedem Wunsch hochgeladen wird. Am Handy setzt die Musik des Vorspanns verspätet ein, das Wunschlied danach pünktlich.

**Titel an der Matrix:** Mit `FPP_WISH_TITLE_ON_MATRIX=true` läuft der Titel des Wunschs während des Vorspanns als Laufschrift über die Matrix. Verwendet wird die Matrix des [Tagescodes](#tagescode-an-der-pixel-matrix) (`CODE_MATRIX_MODEL` und die Verkabelungswerte). Standardmäßig zeichnet der FPP die Laufschrift selbst (Overlay-Effekt *Text*, Schriftgröße passend zur Matrixhöhe): Die App schickt nur einen Befehl, und die Schrift läuft gleichmäßig Pixel für Pixel, unabhängig vom Netzwerk. Kennt der FPP den Effekt nicht, zeichnet die App wie früher Bild für Bild in Großbuchstaben. Die Laufschrift liegt deckend über der Sequenz und gibt die Matrix kurz vor dem Lied wieder frei. Die Länge der Vorspann-Sequenz liest die App vom FPP; gelingt das nicht, gilt `FPP_WISH_LEAD_IN_SECONDS` (sonst 8 Sekunden). Vorab testen:

```bash
python code_matrix.py --fpp http://192.168.1.100 --model Matrix --scroll --text "Last Christmas" \
    --strands-per-string 12 --orientation V --seconds 10
```

Die Ausgabe nennt am Ende die erreichten Bilder pro Sekunde. Ab etwa 10 läuft die Schrift flüssig; darunter ist die Verbindung zum FPP zu langsam.

### Spenden und Kanäle

| Variable | config.json | Beschreibung |
|---|---|---|
| `DONATION_POOL_ID` | `donationPoolId` | ID des PayPal-Pools |
| `DONATION_CAMPAIGN_NAME` | `donationCampaignName` | Name der Spendenaktion |
| `DONATION_SUBTITLE` | `donationSubtitle` | Untertitel der Spendenseite |
| `DONATION_TEXT` | `donationText` | Beschreibungstext |
| `BUYMEACOFFEE_USERNAME` | `buyMeACoffeeUsername` | Nutzername bei „Buy me a Coffee“ |
| `SOCIAL_FACEBOOK`, `SOCIAL_INSTAGRAM`, `SOCIAL_TIKTOK`, `SOCIAL_WHATSAPP`, `SOCIAL_YOUTUBE`, `SOCIAL_WEBSITE` | `socialFacebook` … `socialWebsite` | Links im Fußbereich (nur `http`/`https`) |
| `SOCIAL_EMAIL` | `socialEmail` | E-Mail-Adresse im Fußbereich |

Die Einstellungen für Zugangsschutz, FalconBeat und Benachrichtigungen stehen in den folgenden Abschnitten.

---

## 🌍 Sprachen

Die Oberfläche gibt es auf **Deutsch** und **Englisch**. Mit `APP_LANGUAGE=auto` (Standard) bekommt jeder Besucher die Sprache seines Browsers; unten auf der Seite kann er umschalten, die Wahl merkt sich der Browser ein Jahr lang. Für Browsersprachen ohne Übersetzung gilt `APP_DEFAULT_LANGUAGE`. Mit `APP_LANGUAGE=de` (oder `en`) ist die Sprache fest, der Umschalter entfällt.

Übersetzt werden alle Texte der App selbst, auch Meldungen des Servers. Deine eigenen Texte (Name der Show, Untertitel, Knopf-Beschriftungen, Spendentexte) erscheinen so, wie du sie einträgst. Lässt du sie leer, erscheint der Standardtext in der Sprache des Besuchers. Benachrichtigungen an dich (ntfy, MQTT …) kommen in `APP_DEFAULT_LANGUAGE` bzw. in der festen Sprache. Für den deutschsprachigen Betrieb also `APP_DEFAULT_LANGUAGE=de` setzen.

**Weitere Sprache ergänzen:** `i18n/en.json` nach `i18n/<code>.json` kopieren (z. B. `fr.json`), die Texte übersetzen und den Container neu bauen. Die Sprache erscheint dann automatisch im Umschalter. Fehlende Einträge werden auf Englisch angezeigt. Über einen Pull Request mit einer neuen Sprache freue ich mich.

---

## 🔐 Zugangsschutz

Ohne Zugangsschutz kann jeder, der die Adresse kennt, Shows starten. Es gibt zwei Verfahren, die sich kombinieren lassen. Bei beiden sieht jeder die Seite mit allen Knöpfen; der Code wird erst bei der ersten Aktion in einem Dialog abgefragt. Der Code wird immer vom Server geprüft und steht nie im Quelltext der Seite. Nach 6 falschen Versuchen muss ein Anschluss 10 Minuten warten.

### Fester Code

| Variable | config.json | Beschreibung |
|---|---|---|
| `ACCESS_CODE` | `accessCode` | Fester Zugangscode (leer = aus) |
| `TRUSTED_PROXIES` | `trustedProxies` | Reverse Proxys, deren `X-Forwarded-For` zählt: Adressen oder Netze, durch Komma getrennt, `private` (Standard: private Netze) oder `none` |

### Tagescode an der Pixel-Matrix

Eine Pixel-Matrix am Haus zeigt einen Zahlencode, der jeden Tag wechselt. Nur wer davorsteht, kann ihn lesen, und ein Schild muss nie geändert werden.

- Der Code erscheint während der Showzeiten immer dann, wenn nichts läuft, auch kurz zwischen zwei Wunschliedern. Startet etwas, verschwindet er vorher. Laufende Lieder werden nicht gestört.
- Die Seite und alle Knöpfe sind ohne Code sichtbar. Der Code wird erst abgefragt, wenn jemand eine Show starten oder ein Lied wünschen will; danach läuft die Aktion weiter.
- Besucher tippen ihn einmal ein und sind bis Mitternacht freigeschaltet.
- Die Matrix muss in FPP als **Pixel-Overlay-Modell** vorhanden sein.

| Variable | config.json | Beschreibung | Standard |
|---|---|---|---|
| `CODE_MATRIX_MODEL` | `codeMatrixModel` | Name des Overlay-Modells in FPP (leer = aus) | leer |
| `CODE_MATRIX_DIGITS` | `codeMatrixDigits` | Anzahl Ziffern (2–6) | `3` |
| `CODE_MATRIX_COLOR` | `codeMatrixColor` | Farbe der Ziffern (`#RRGGBB`) | `#FFFFFF` |
| `CODE_MATRIX_STRINGS` | `codeMatrixStrings` | Anzahl Strings der Matrix | aus FPP |
| `CODE_MATRIX_STRANDS_PER_STRING` | `codeMatrixStrandsPerString` | Stränge pro String | aus FPP |
| `CODE_MATRIX_ORIENTATION` | `codeMatrixOrientation` | `V` (senkrechte Stränge) oder `H` | aus FPP |
| `CODE_MATRIX_START_CORNER` | `codeMatrixStartCorner` | `TL`, `TR`, `BL` oder `BR` | aus FPP |
| `CODE_SECRET` | `codeSecret` | Geheimnis, aus dem der Code berechnet wird | wird erzeugt und in `data/code_secret` gespeichert |
| `ACCESS_HINT` | `accessHint` | Eigener Hinweistext über dem Eingabefeld | Standardtext |

**Verkabelung:** Die vier Verkabelungswerte sind nur nötig, wenn FPP das Modell anders beschreibt, als die Matrix gebaut ist. xLights lädt z. B. eine Matrix aus 3 Strings mit je 12 senkrechten Strängen gern als „300 × 3“ hoch. Die Ziffern werden deshalb von der App selbst gezeichnet (5×7-Raster, so groß wie möglich). Eine Matrix mit 36 × 25 Pixeln zeigt drei Ziffern gut lesbar.

**Vorab testen:** Das Werkzeug zeigt eine Zahl für einige Sekunden und gibt die Matrix danach wieder frei. Mit `--dry-run` gibt es nur ein Textbild aus und schaltet keine Lichter.

```bash
python code_matrix.py --fpp http://192.168.1.100 --model Matrix --text 123 \
    --strands-per-string 12 --orientation V --seconds 20
```

Steht die Zahl gespiegelt oder auf dem Kopf, Startecke oder Ausrichtung anpassen.

---

## 🚦 Handbetrieb, Testmodus, Veranstaltungsmodus

| Betriebsart | Wofür | Adresse |
|---|---|---|
| **Handbetrieb** | Du steuerst den FPP selbst; die App startet nichts und fasst nichts an, bis du sie wieder einschaltest | `/api/control/off`, zurück mit `/api/control/on` |
| **Testmodus** | Shows und Wünsche außerhalb der Showzeiten ausprobieren; schaltet sich von selbst ab (Standard: nach 60 Minuten) | `/api/control/test/on`, `…/off` |
| **Veranstaltungsmodus** | Für Weihnachtsmarkt oder Hoffest: Musik aus einer Playlist, dazu regelmäßig zufällige Lieder aus der Wunschliste, unabhängig von den Showzeiten | `/api/control/event/on`, `…/off` |

Zum Einschalten einen langen, zufälligen Token setzen und an die Adresse anhängen, z. B. `https://lichter.example.de/api/control/off?token=…`:

```bash
CONTROL_TOKEN=ein-langes-zufaelliges-geheimnis   # z. B. aus: openssl rand -hex 16
```

Die Adressen lassen sich als Lesezeichen speichern oder vom FPP selbst aufrufen (Scheduler, Playlist). Ablauf, Einrichtung im FPP und alle Einstellungen: [docs/modes.de.md](docs/modes.de.md).

---

## 🔊 Musik auf dem Besucher-Gerät (FalconBeat)

Ist auf dem FPP das Plugin [fpp-plugin-FalconBeat](https://github.com/GraphicHealer/fpp-plugin-FalconBeat) installiert und aktiv und läuft ein [FalconBeat-Server](https://github.com/GraphicHealer/FalconBeat), erscheint bei laufender Show der Knopf „Musik hören“. Ein Tipp spielt die Musik synchron zur Lichtershow im Browser ab. Die separate FalconBeat-Seite muss niemand öffnen.

| Variable | config.json | Beschreibung | Standard |
|---|---|---|---|
| `FALCONBEAT_MODE` | `falconbeatMode` | `auto` = anbieten, wenn das Plugin aktiv ist; `on` = Plugin-Prüfung überspringen; `off` = aus | `auto` |
| `FALCONBEAT_SERVER_URL` | `falconbeatServerUrl` | Server aus Sicht des Containers, nur für die Erreichbarkeitsprüfung | Adresse aus dem Plugin |
| `FALCONBEAT_CLIENT_BASE` | `falconbeatClientBase` | Pfad, unter dem der Browser den Server erreicht | `/falconbeat` |

**Voraussetzung:** Der Reverse Proxy muss `/falconbeat/ws` und `/falconbeat/media/*` an den FalconBeat-Server weiterreichen. Anleitung und Traefik-Vorlagen: [deploy/README.de.md](deploy/README.de.md).

Gut zu wissen:

- Browser erlauben Ton erst nach einem Tipp. Nach dem Neuladen der Seite muss der Knopf erneut angetippt werden.
- Läuft 5 Minuten lang nichts mehr, trennt sich die Musik von selbst, damit das Display nicht dauerhaft an bleibt.
- Der Wechsel zur Spenden- oder Statistikseite stoppt die Musik. Die Wunschliste ist deshalb Teil der Startseite.

---

## 🔔 Benachrichtigungen

Bei Show-Starts, Liedwünschen und beim Umschalten der [Betriebsarten](docs/modes.de.md) kann die App Benachrichtigungen senden: über **ntfy**, **MQTT**, **Home Assistant** oder einen **Webhook**. Schnellster Einstieg mit ntfy:

```json
{
  "notifyEnabled": true,
  "notifyNtfyEnabled": true,
  "notifyNtfyTopic": "meine-show-xyz123"
}
```

Alle Einstellungen (`NOTIFY_*`) und Anleitungen stehen in [NOTIFICATIONS.de.md](NOTIFICATIONS.de.md). Im Vorschau-Modus werden keine Benachrichtigungen versendet.

---

## 📦 Deployment

Am einfachsten ist die [geführte Installation](docs/installation.de.md) mit oder ohne Docker. Für den Betrieb von Hand gibt es zwei fertige Dateien:

| Datei | Für | Einstellungen |
|---|---|---|
| [`docker-compose.yml`](docker-compose.yml) | Docker Compose auf einem einzelnen Host | aus der Datei `.env` |
| [`docker-stack.yml`](docker-stack.yml) | Docker Swarm (`docker stack deploy`) | direkt in der Datei unter `environment`, Geheimes als Docker Secret |

In beiden Fällen kann zusätzlich `config/config.json` eingebunden werden. Werte dort haben Vorrang.

### Docker Compose

```bash
cp .env.example .env                 # Werte anpassen
docker compose up -d                 # starten (lädt das fertige Image)
docker compose up -d --build         # stattdessen lokal bauen
docker compose pull && docker compose up -d   # aktualisieren
```

- `.env` wird über `env_file` in den Container geladen. Fehlt die Datei, startet der Container mit Standardwerten (benötigt Docker Compose 2.24 oder neuer).
- Werte mit `#` oder Leerzeichen in Anführungszeichen setzen, z. B. `CODE_MATRIX_COLOR="#FFFFFF"`. In doppelten Anführungszeichen wird `\n` zum Zeilenumbruch.
- Eingebunden werden `./config` → `/app/config` (optional) und `./data` → `/app/data` (Statistik, Geheimnis für den Tagescode).

### Docker Swarm

```bash
printf 'mein-code' | docker secret create fpp_access_code -
docker stack deploy -c docker-stack.yml fpp-control
```

- `docker stack deploy` lädt keine `.env` in den Container. Alle Einstellungen stehen deshalb in `docker-stack.yml` unter `environment`.
- Geheime Werte kommen als Docker Secret über `<VARIABLE>_FILE`. Die Datei zeigt das für Zugangscode, PayPal-Pool und ntfy-Token. Nicht benötigte Secrets an beiden Stellen entfernen, sonst startet der Stack nicht.
- Vor dem ersten Start anpassen: Pfade der Volumes, Platzierung (`node.hostname`), Domain und Netzwerk in den Traefik-Labels.
- `replicas: 1` und `update_config.order: stop-first` nicht ändern, siehe nächster Abschnitt.

Fertige Images liegen unter `ghcr.io/timux/fpp-web-control`.

### Wichtig: nur ein Worker

Warteschlange, Zeitplan und Status liegen im Arbeitsspeicher des Prozesses. Die App muss deshalb mit **einem** Gunicorn-Worker laufen (Threads sind in Ordnung):

```bash
gunicorn --workers 1 --threads 8 -b 0.0.0.0:8000 app:app
```

Mehrere Worker oder mehrere Container-Replikas würden Warteschlange und Zeitplan vervielfachen. Das Dockerfile startet bereits so.

### Reverse Proxy und HTTPS

Wie du die App sicher aus dem Internet erreichbar machst (eigene Domain, DynDNS, Portfreigabe, Reverse Proxy, Cloudflare Tunnel, Tailscale), steht ausführlich in [Aus dem Internet erreichbar machen](docs/internet-access.de.md).

Für den Betrieb im Internet einen Reverse Proxy mit HTTPS davorsetzen (Traefik, Caddy, nginx). Zu beachten:

- **`X-Forwarded-For`** muss vom Proxy gesetzt werden. Die Sperre nach falschen Codes zählt pro Adresse und nimmt den letzten Eintrag dieses Headers. Standardmäßig zählt der Header nur, wenn die Verbindung von einer privaten Adresse kommt (dieser Rechner, Heim- oder Docker-Netz, VPN). Hat dein Proxy eine öffentliche Adresse, trage sie in `TRUSTED_PROXIES` ein. Erreichen Besucher die App ganz ohne Proxy, setze `TRUSTED_PROXIES=none`, dann kann niemand die Sperre mit einem erfundenen Header umgehen.
- **Rate-Limit** großzügig wählen: Während einer Show fragt jeder Besucher etwa alle 4 Sekunden den Status ab, und im Mobilfunk teilen sich viele Besucher eine Adresse.
- **Komprimierung** im Proxy einschalten.
- **FalconBeat-Pfade** weiterreichen, falls genutzt.

Vorlagen für Traefik stehen in [deploy/](deploy/README.de.md). Minimalbeispiel für Caddy:

```caddyfile
lichtershow.example.com {
    encode gzip
    reverse_proxy localhost:8080
}
```

### Ohne Docker

Am einfachsten mit der [geführten Installation](docs/installation.de.md), die einen Systemdienst einrichtet. Von Hand:

```bash
python3 -m venv venv && source venv/bin/activate
pip install -r requirements.txt
mkdir -p config data && cp config/config.example.json config/config.json
APP_CONFIG_PATH=config/config.json sh docker-entrypoint.sh \
    gunicorn --workers 1 --threads 8 -b 0.0.0.0:8000 app:app
```

`docker-entrypoint.sh` erzeugt `config.js` für den Browser und startet dann den angegebenen Befehl.

---

## 🔌 API

Die Oberfläche nutzt diese Endpunkte. Schreibende Aufrufe brauchen bei aktivem Zugangsschutz den Header `X-Access-Code`.

| Methode | Pfad | Zweck |
|---|---|---|
| `GET` | `/api/state` | Zustand für die Oberfläche |
| `POST` | `/api/access` | Zugangscode prüfen |
| `POST` | `/api/show` | Show starten |
| `GET` | `/api/requests/songs` | Wünschbare Lieder |
| `POST` | `/api/requests` | Lied wünschen |
| `GET` | `/api/statistics` | Statistik eines Jahres (`?year=JJJJ`, Standard: aktuelles Jahr) |
| `GET` | `/health` | Lebenszeichen (`{"status": "ok"}`) |

### `GET /api/state`

Der optionale Header `X-Device-Id` (anonyme Kennung des Browsers) sorgt dafür, dass eigene Wünsche als `mine` markiert sind.

```json
{
  "siteName": "🎄 Meine Lichtershow 🎄",
  "status": {
    "is_running": true, "is_idle": false,
    "playlist_name": "__wish_single__", "playlist_label": "__wish_single__",
    "current_sequence": "Last Christmas.fseq", "seconds_remaining": 183, "mode_name": "player"
  },
  "fppReachable": true,
  "nowPlaying": { "title": "Last Christmas", "kind": "wish", "secondsRemaining": 181 },
  "currentRequest": { "title": "Last Christmas", "duration": 262, "mine": true },
  "queue": [
    { "title": "Last Christmas", "duration": 262, "mine": true, "waitSeconds": 0 },
    { "title": "Feliz Navidad", "duration": 183, "mine": false, "waitSeconds": 181 }
  ],
  "limits": { "maxWishesPerDevice": 2, "maxQueueLength": 10 },
  "locks": {
    "disableAllButtons": false, "disableShowButtons": true,
    "quiet": false, "outsideShowWindow": false,
    "reason": "Ein Wunsch läuft – Shows können nicht gestartet werden.",
    "showPeriod": { "startDate": "01.12.2026", "endDate": "06.01.2027", "startTime": "16:30", "endTime": "21:00" }
  },
  "nextShow": { "time": "2026-12-01T17:00:00+01:00", "playlist": "Kids", "label": "Kids", "kind": "playlist2", "name": "Kindershow" },
  "scheduledShowActive": false,
  "scheduledShowsEnabled": true,
  "falconbeat": { "available": true },
  "accessCode": { "onMatrix": true, "visible": false },
  "note": ""
}
```

`nowPlaying.kind` ist `show` oder `wish`, im Veranstaltungsmodus auch `music` oder `random` (Zufallsauswahl). `waitSeconds` ist `null`, solange eine Hauptshow läuft, weil deren Restdauer nicht bekannt ist.

### `POST /api/access`

```json
{ "accessCode": "735" }
```

Antwort `200 {"ok": true}`, `403` bei falschem Code, `429` mit `retryAfter` (Sekunden) nach zu vielen Fehlversuchen.

### `POST /api/show`

```json
{ "type": "playlist1" }
```

`type` ist der Knopf-Name `playlist1`, `playlist2`, … (Reihenfolge aus `FPP_SHOWS`). Antwort: `{"ok": true, "message": "Show gestartet."}`.

Texte in Antworten (`message`, `locks.reason`, `note`) kommen in der Sprache der Anfrage: Cookie `fpp-lang`, sonst Header `Accept-Language`.

### `GET|POST /api/control`, `/api/control/off`, `/api/control/on`, `/api/control/test/on|off`, `/api/control/event/on|off`

Handbetrieb, Testmodus und Veranstaltungsmodus, siehe [Betriebsarten](docs/modes.de.md). Braucht `CONTROL_TOKEN`. Antwort: `{"ok": true, "enabled": false, "manualMode": true, "since": "2026-12-12T18:00:00+01:00", "changed": true}`. Antworten enthalten außerdem `testMode` und `testUntil`; `POST /api/control` nimmt auch `{"test": true, "minutes": 90}` und `{"event": true}`; Antworten enthalten dann `eventMode` und `eventSince`. `GET /api/state` enthält außerdem `manualMode`, `testMode` (`{"active", "until", "untilTime"}`), `eventMode` (`{"active"}`), `locks.manual` und `locks.test` sowie `showDurations` (Spielzeit je Knopf in Sekunden, z. B. `{"playlist1": 1326}`) und `showConflict` (`null` oder `{"time", "timeText", "shows": ["playlist1"], "shorterShow": true, "songs": true, "hint", "message"}`: Knöpfe, die vor der nächsten geplanten Show nicht mehr passen).

### `GET /api/requests/songs`

```json
{ "songs": [ { "title": "Last Christmas", "duration": 262, "sequenceName": "Last Christmas.fseq", "mediaName": "Last Christmas.mp3", "wishes": 12, "genre": "pop", "fits": true } ] }
```

`wishes` = wie oft das Lied laut Statistik schon gewünscht wurde (für die Sortierung „Beliebt“). `genre` = Genre-Gruppe (`rock`, `pop`, `hiphop`, `electronic`, `schlager`, `classical`, `soundtrack`, `kids`, `gospel`, `folk`, `jazz`, `christmas`, `other` = nicht bekannt), `null` nur bei `GENRE_DETECTION=off`. `fits` = `false`, wenn das Lied nach dem Ende der Showzeit oder erst nach dem Beginn einer geplanten Show zu Ende wäre; bei einer geplanten Show steht deren Uhrzeit in `tooLongBefore`. `genresPending` = `true`, solange noch Genres ermittelt werden; die Seite fragt dann alle 10 Sekunden erneut.

### `POST /api/requests`

```json
{ "song": "Last Christmas" }
```

Es zählt nur der Titel. Er muss in der Wunsch-Playlist stehen; Sequenz und Musikdatei ermittelt der Server selbst. Antwort: `{"ok": true, "position": 2, "message": "…"}`.

### Statuscodes

| Code | Bedeutung |
|---|---|
| `200` | Erfolg |
| `400` | Ungültige Anfrage, z. B. Lied steht nicht auf der Wunschliste |
| `403` | Zugangscode fehlt oder ist falsch |
| `409` | Nicht möglich: schon gewünscht, Warteschlange voll, Grenze pro Gerät erreicht, Knöpfe gesperrt, würde über das Ende der Showzeit hinaus oder in eine geplante Show hinein laufen |
| `429` | Zu viele falsche Codes |
| `502` | FPP nicht erreichbar oder Start fehlgeschlagen |

---

## 🧰 Entwicklung

### Projektstruktur

```
fpp-web-control/
├── app.py                  # Backend: API, FPP-Anbindung, Warteschlange, Zeitplan, Tagescode
├── code_matrix.py          # Ziffern auf ein FPP-Overlay-Modell zeichnen (auch als Testwerkzeug)
├── genres.py               # Genre der Wunschlieder (Tags, AcoustID, MusicBrainz)
├── index.html              # Startseite mit Wunschliste
├── donation.html           # Spendenseite
├── statistics.html         # Statistikseite
├── styles.css              # Gesamtes Design
├── app.js                  # Gemeinsame Helfer: Zugang, Toasts, Symbole, Fußbereich
├── falconbeat-audio.js     # Sync-Client für die Musik im Browser
├── i18n.py, i18n/          # Übersetzungen (de.json, en.json …) für Server und Browser
├── static/
│   ├── js/                 # Skripte der drei Seiten
│   ├── fonts/              # Schriften (Baloo 2, Nunito)
│   ├── vendor/             # Chart.js
│   ├── icons.svg           # Symbole
│   ├── icons/              # App-Icons für Startbildschirm und Installation
│   └── LICENSES.md         # Lizenzen der mitgelieferten Dateien
├── deploy/                 # Reverse-Proxy-Anleitung und Traefik-Vorlagen
├── install.sh              # Geführte Installation und Verwaltung (fpp-control)
├── docs/                   # Anleitungen (Installation, Internet-Zugang, Betriebsarten, Genres) und Screenshots
├── config/config.example.json
├── docker-entrypoint.sh    # Erzeugt config.js beim Start
├── Dockerfile, requirements.txt
├── docker-compose.yml       # Docker Compose, Einstellungen aus .env
├── docker-stack.yml         # Docker Swarm, Einstellungen in der Datei
└── README.md (englisch), README.de.md, NOTIFICATIONS(.de).md, ARCHITECTURE.md, CONTRIBUTING.md, CHANGELOG.md
```

### Lokal starten

Mit `PREVIEW_MODE=true` (oder `"previewMode": true` in `config/config.json`) läuft die Oberfläche ohne FPP mit Beispieldaten. Start wie unter [Ohne Docker](#ohne-docker).

### Hinweise für Änderungen

- **Keine Inline-Skripte:** Die Content-Security-Policy erlaubt nur Skripte aus eigenen Dateien. Neuer Code gehört nach `static/js/` oder `app.js`.
- **Nichts von fremden Servern laden:** Schriften, Symbole und Bibliotheken liegen in `static/`. Neue Symbole kommen in `static/icons.svg`.
- **Besucher-Eingaben nie als HTML einfügen:** immer `textContent` verwenden.
- **Keine festen Texte:** Neue Texte als Schlüssel in `i18n/de.json` **und** `i18n/en.json` anlegen. In HTML `{{t:schluessel}}`, in JavaScript `t('schluessel')`, in Python `t("schluessel")`.
- **Design:** Farben stehen als CSS-Variablen am Anfang von `styles.css` (`--deep-red`, `--pine`, `--gold` …).

Mehr dazu in [CONTRIBUTING.md](CONTRIBUTING.md).

---

## ❓ FAQ

**Brauche ich einen Falcon Player?**
Für den Betrieb ja. Zum Ausprobieren reicht der Vorschau-Modus.

**Welche FPP-Version wird benötigt?**
Die Grundfunktionen nutzen seit Langem vorhandene Endpunkte. Getestet ist die App mit FPP 10.4. Der Tagescode an der Matrix benötigt die Pixel-Overlay-Modelle von FPP.

**Die Knöpfe sind immer gesperrt.**
Saison (`showStartDate`, `showEndDate`) und Showzeiten (`showStartTime`, `showEndTime`) prüfen. Die Seite zeigt den Grund oberhalb der Knöpfe an. Steht dort „Lichtershow-Steuerung ist gerade nicht erreichbar“, erreicht die App den FPP nicht; `sudo fpp-control status` prüft die Verbindung.

**Die Wunschliste ist leer.**
`playlistRequests` muss auf eine vorhandene FPP-Playlist mit Sequenzen zeigen.

**Der Knopf „Musik hören“ erscheint nicht.**
Er erscheint nur bei laufender Show und wenn `/api/state` `"falconbeat": {"available": true}` meldet. Dafür muss das FPP-Plugin installiert und aktiviert und der FalconBeat-Server vom Container aus erreichbar sein. Das Container-Log nennt den Grund („FalconBeat audio not available …“).

**Der Knopf erscheint, aber es kommt kein Ton.**
Meist fehlt die Weiterleitung im Reverse Proxy, siehe [deploy/README.de.md](deploy/README.de.md).

**An der Matrix erscheint kein Code.**
Der Code erscheint nur während der Showzeiten und nur, wenn nichts läuft. Der Modellname muss genau dem Overlay-Modell in FPP entsprechen. Das Container-Log meldet Probleme („Access code could not be shown on the matrix“).

**Wie schalte ich automatische Shows ab?**
`scheduledShowsEnabled` auf `false` setzen.

**Wo liegen die Statistiken?**
In `data/statistics.json`. Mit eingebundenem `data`-Verzeichnis bleiben sie über Neustarts erhalten. Die Seite `/statistics` zeigt das aktuelle Kalenderjahr; frühere Jahre sind über die Jahresauswahl als Archiv erreichbar (`/statistics?year=2025`).

**Der Container meldet „port already in use“.**
Bei der geführten Installation mit `sudo fpp-control network` einen anderen Port wählen, sonst in `docker-compose.yml` den linken Port ändern, z. B. `"8081:8000"`.

**Wie aktualisiere ich die App?**
Mit `sudo fpp-control update`, bei einer Installation von Hand mit `docker compose pull && docker compose up -d`.

**Die Shows starten zur falschen Uhrzeit.**
Meist fehlt die Zeitzone: `sudo fpp-control set TZ Europe/Berlin`, von Hand `TZ=Europe/Berlin` in `.env`.

---

## 📄 Lizenz

MIT, siehe [LICENSE](LICENSE). Lizenzen der mitgelieferten Schriften, Symbole und Bibliotheken: [static/LICENSES.md](static/LICENSES.md).

## 🙏 Danksagungen

- [Falcon Player (FPP)](https://github.com/FalconChristmas/fpp)
- [FalconBeat](https://github.com/GraphicHealer/FalconBeat) und [BeatSync](https://github.com/freeman-jiang/beatsync) für die synchrone Musik
- [Font Awesome](https://fontawesome.com/), [Chart.js](https://www.chartjs.org/), [ntfy](https://ntfy.sh/)

## 📞 Support

[GitHub Issues](https://github.com/TimUx/fpp-web-control/issues) · [GitHub Discussions](https://github.com/TimUx/fpp-web-control/discussions)
