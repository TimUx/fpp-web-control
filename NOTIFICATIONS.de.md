# 🔔 Benachrichtigungen – Komplett-Anleitung

**Deutsch** · [English](NOTIFICATIONS.md)

Erhalte Push-Nachrichten auf dein Handy, wenn Besucher deine Lichtershow steuern!

FPP Web Control kann dich benachrichtigen, wenn
- 🎄 ein Besucher eine Show startet
- 🎵 ein Besucher sich ein Lied wünscht
- 🚦 eine [Betriebsart](docs/modes.de.md) umgeschaltet wird (Handbetrieb, Testmodus, Veranstaltungsmodus)

---

> **Geführte Installation?** Dann am einfachsten mit `sudo fpp-control config` → „Benachrichtigungen an dich“;
> `a` startet die geführte Einrichtung. Die Befehle mit `docker compose` weiter unten brauchst du nicht:
> statt `docker compose up -d` gilt `sudo fpp-control restart`, statt `docker compose logs` gilt `sudo fpp-control logs`.
>
> **Wo werden die Einstellungen gesetzt?**
> Die Beispiele zeigen Umgebungsvariablen (`NOTIFY_…`). Jede davon lässt sich auf drei Wegen setzen:
>
> - in **`config/config.json`** unter dem entsprechenden Schlüssel in camelCase, z. B.
>   `NOTIFY_NTFY_TOPIC` → `"notifyNtfyTopic"`, `NOTIFY_MQTT_USE_TLS` → `"notifyMqttUseTls"`,
> - als **Umgebungsvariable** des Containers (die mitgelieferte `docker-compose.yml` lädt `.env`,
>   in `docker-stack.yml` stehen die Variablen direkt in der Datei),
> - als **Docker Secret** über `<VARIABLE>_FILE`, z. B. `NOTIFY_NTFY_TOKEN_FILE=/run/secrets/ntfy_token`.
>
> Ein Wert in `config.json` hat Vorrang. Änderungen in `config.json` wirken nach `docker compose restart`,
> Änderungen in `.env` erst nach `docker compose up -d` (ein `restart` liest die Datei nicht neu ein).
> Im Vorschau-Modus werden keine Benachrichtigungen versendet.
>
> **Sprache:** Titel und Text kommen in `APP_DEFAULT_LANGUAGE` (Standard `en`) bzw. in der festen
> Sprache aus `APP_LANGUAGE`. Für deutsche Texte also `APP_DEFAULT_LANGUAGE=de` setzen.

---

## 📖 Inhaltsverzeichnis

- [Übersicht](#-übersicht)
- [Schnellstart mit ntfy.sh](#-schnellstart-mit-ntfysh-empfohlen)
- [Home Assistant](#-home-assistant)
- [Weitere Dienste](#-weitere-dienste)
- [Payload-Format](#-payload-format)
- [Fehlersuche](#-fehlersuche)
- [Sicherheitshinweise](#-sicherheitshinweise)
- [Mehrere Methoden gleichzeitig](#-mehrere-methoden-gleichzeitig)

---

## 🎯 Übersicht

| Methode | Aufwand | Vorteile | Nachteile |
|---|---|---|---|
| **ntfy.sh** | ⭐ Sehr einfach | Keine Registrierung, sofort einsetzbar | Öffentlicher Dienst (Topic frei wählbar) |
| **MQTT (Home Assistant)** | ⭐⭐ Mittel | Volle Kontrolle, lokal | Braucht einen MQTT-Broker |
| **Home-Assistant-Webhook** | ⭐⭐ Mittel | Direkt in Home Assistant | Braucht Home Assistant |
| **Generischer Webhook** | ⭐⭐⭐ Fortgeschritten | Maximale Flexibilität | Integration baust du selbst |

**Zum Einstieg** empfiehlt sich ntfy.sh, das ist in 5 Minuten eingerichtet. Wer Home Assistant hat, nimmt MQTT oder den Webhook.

---

## 🚀 Schnellstart mit ntfy.sh (empfohlen)

### Schritt 1: ntfy-App installieren

- **Android:** [Google Play Store](https://play.google.com/store/apps/details?id=io.heckel.ntfy)
- **iOS:** [Apple App Store](https://apps.apple.com/us/app/ntfy/id1625396347)
- **Web:** https://ntfy.sh (ohne Installation)

### Schritt 2: Topic-Namen wählen

Ein Topic ist der Kanal, über den die Nachrichten laufen. ntfy.sh ist öffentlich: Wer den Namen kennt, kann mitlesen. Wähle deshalb einen **eindeutigen** Namen.

- Gut: `muster-lichtershow-2026-geheim-xyz123`
- Schlecht (zu allgemein): `lichtershow`, `weihnachten`, `test`

### Schritt 3: Topic in der App abonnieren

ntfy-App öffnen, **„+“** antippen, Topic-Namen eingeben (Server: `ntfy.sh`), **„Abonnieren“** antippen.

### Schritt 4: FPP Web Control einrichten

In `.env`:

```bash
NOTIFY_ENABLED=true
NOTIFY_NTFY_ENABLED=true
NOTIFY_NTFY_URL=https://ntfy.sh
NOTIFY_NTFY_TOPIC=muster-lichtershow-2026-geheim-xyz123   # dein Topic
```

Nur für geschützte Topics ([Access Tokens](https://docs.ntfy.sh/publish/#access-tokens)):

```bash
NOTIFY_NTFY_TOKEN=dein_access_token
```

### Schritt 5: Einstellungen übernehmen

```bash
docker compose up -d
```

### Schritt 6: Testen

Eine Show starten oder ein Lied wünschen – die Nachricht sollte sofort ankommen. 🎉

### Eigener ntfy-Server

Für mehr Privatsphäre kannst du [ntfy selbst hosten](https://docs.ntfy.sh/install/):

```bash
docker run -d --name ntfy -p 8080:80 -v /var/cache/ntfy:/var/cache/ntfy binwiederhier/ntfy serve
```

Dann in `.env`: `NOTIFY_NTFY_URL=http://deine-server-ip:8080`

---

## 🏠 Home Assistant

### Weg A: MQTT (empfohlen)

**Voraussetzungen:** Home Assistant, ein MQTT-Broker (z. B. das Mosquitto-Add-on) und die Companion-App auf dem Handy.

1. **Broker prüfen:** Unter **Einstellungen → Geräte & Dienste** sollte MQTT eingerichtet sein. Falls nicht: **Integration hinzufügen → MQTT**.
2. **Zugangsdaten:** Beim Mosquitto-Add-on ist der Broker die IP von Home Assistant, Port `1883`. Benutzer ist ein Home-Assistant-Benutzer oder einer aus den Add-on-Einstellungen.
3. **FPP Web Control einrichten** und danach `docker compose up -d` ausführen:

   ```bash
   NOTIFY_ENABLED=true
   NOTIFY_MQTT_ENABLED=true
   NOTIFY_MQTT_BROKER=192.168.1.100
   NOTIFY_MQTT_PORT=1883
   NOTIFY_MQTT_USERNAME=fpp-control
   NOTIFY_MQTT_PASSWORD=ein-sicheres-passwort
   NOTIFY_MQTT_TOPIC=fpp-control/notifications
   NOTIFY_MQTT_USE_TLS=false                 # true für eine verschlüsselte Verbindung
   ```

4. **Automation anlegen** (`automations.yaml`):

   ```yaml
   automation:
     # Show gestartet
     - id: fpp_show_notification
       alias: "FPP Show gestartet"
       trigger:
         - platform: mqtt
           topic: "fpp-control/notifications"
       condition:
         - condition: template
           value_template: "{{ trigger.payload_json.action_type == 'show_start' }}"
       action:
         - service: notify.mobile_app_dein_handy
           data:
             title: "{{ trigger.payload_json.title }}"
             message: "{{ trigger.payload_json.message }}"
             data:
               priority: high
               notification_icon: mdi:christmas-tree

     # Lied gewünscht
     - id: fpp_song_notification
       alias: "FPP Liedwunsch"
       trigger:
         - platform: mqtt
           topic: "fpp-control/notifications"
       condition:
         - condition: template
           value_template: "{{ trigger.payload_json.action_type == 'song_request' }}"
       action:
         - service: notify.mobile_app_dein_handy
           data:
             title: "{{ trigger.payload_json.title }}"
             message: "{{ trigger.payload_json.message }}"
             data:
               notification_icon: mdi:music-note
   ```

   `mobile_app_dein_handy` durch den Namen deines Geräts ersetzen (**Einstellungen → Geräte & Dienste → Mobile App**, z. B. `mobile_app_pixel_8`). In der Oberfläche geht es genauso: Auslöser **MQTT**, Bedingung **Template**, Aktion **Benachrichtigung senden** mit denselben Werten.

5. **Testen:** Show starten und die Nachricht unter **Einstellungen → Geräte & Dienste → MQTT → Konfigurieren** beim Topic `fpp-control/notifications` mitlesen.

**Mit TLS:** `NOTIFY_MQTT_USE_TLS=true` und `NOTIFY_MQTT_PORT=8883`. Der Broker muss dafür Zertifikate eingerichtet haben.

### Weg B: Webhook

1. **Webhook anlegen:** **Einstellungen → Automatisierungen & Szenen → Automation erstellen**, Auslöser **Webhook**, z. B. mit der ID `fpp_control_notification`.
2. **Token erstellen:** Dein Profil (unten links) → **Sicherheit** → **Langlebige Zugriffstoken** → **Token erstellen**. Er wird nur einmal angezeigt.
3. **FPP Web Control einrichten** und danach `docker compose up -d` ausführen:

   ```bash
   NOTIFY_ENABLED=true
   NOTIFY_HOMEASSISTANT_ENABLED=true
   NOTIFY_HOMEASSISTANT_URL=http://192.168.1.100:8123/api/webhook/fpp_control_notification
   NOTIFY_HOMEASSISTANT_TOKEN=dein_langlebiger_token
   ```

4. **Aktion ergänzen:**

   ```yaml
   action:
     - service: notify.mobile_app_dein_handy
       data:
         title: "{{ trigger.json.title }}"
         message: "{{ trigger.json.message }}"
   ```

---

## 🔧 Weitere Dienste

### Generischer Webhook

```bash
NOTIFY_ENABLED=true
NOTIFY_WEBHOOK_ENABLED=true
NOTIFY_WEBHOOK_URL=https://deine-api.example/notifications
NOTIFY_WEBHOOK_METHOD=POST          # oder GET: die Daten kommen dann als Query-Parameter
NOTIFY_WEBHOOK_HEADERS={"Authorization": "Bearer DEIN_TOKEN", "Content-Type": "application/json"}
```

### Signal, Telegram, Nextcloud Talk und andere

Diese Dienste erwarten ein eigenes Format und nehmen das Payload der App nicht direkt an. Setze ein Automatisierungs-Werkzeug dazwischen: Der generische Webhook ruft einen Ablauf in [n8n](https://n8n.io/) oder [Node-RED](https://nodered.org/) auf (oder du nimmst eine Home-Assistant-Automation), und der gibt `title` und `message` weiter.

---

## 📦 Payload-Format

Jede Benachrichtigung enthält ein JSON-Payload (Texte in `APP_DEFAULT_LANGUAGE`).

### Show-Start

```json
{
  "title": "Hauptshow gestartet",
  "message": "Ein Besucher hat „show 1“ gestartet.",
  "action_type": "show_start",
  "timestamp": "2026-12-24T18:00:00.123456",
  "site_name": "Meine Lichtershow",
  "playlist": "show 1",
  "playlist_type": "playlist1"
}
```

### Liedwunsch

```json
{
  "title": "Neuer Liedwunsch",
  "message": "Ein Besucher wünscht sich: „Jingle Bells“ (Dauer: 3:25)\nPosition in der Warteschlange: 2",
  "action_type": "song_request",
  "timestamp": "2026-12-24T18:05:15.123456",
  "site_name": "Meine Lichtershow",
  "song_title": "Jingle Bells",
  "duration": 205,
  "queue_position": 2,
  "sequence_name": "jingle-bells.fseq",
  "media_name": "jingle-bells.mp3"
}
```

Der Home-Assistant-Webhook bekommt `title` und `message` auf oberster Ebene und alle Felder noch einmal unter `data` (z. B. `trigger.json.data.action_type`). ntfy bekommt nur Titel und Text, mit `action_type` als Tag.

### Felder

| Feld | Typ | Beschreibung | Vorhanden |
|---|---|---|---|
| `title` | string | Kurzer Titel | immer |
| `message` | string | Vollständige Nachricht | immer |
| `action_type` | string | `show_start`, `song_request`, `control`, `test_mode` oder `event_mode` | immer |
| `timestamp` | string | ISO-Zeitstempel (Ortszeit) | immer |
| `site_name` | string | Name der Show (`SITE_NAME`) | immer |
| `playlist` | string | Name der Playlist | nur bei `show_start` |
| `playlist_type` | string | Knopf-Name: `playlist1`, `playlist2`, … | nur bei `show_start` |
| `song_title` | string | Liedtitel | nur bei `song_request` |
| `duration` | number | Dauer in Sekunden | nur bei `song_request` |
| `queue_position` | number | Platz in der Warteschlange | nur bei `song_request` |
| `sequence_name` | string | Name der FSEQ-Datei | nur bei `song_request` |
| `media_name` | string | Name der Musikdatei | nur bei `song_request` |
| `enabled` | boolean | `false` = Handbetrieb ist an | nur bei `control` |
| `active` | boolean | Modus ist an | nur bei `test_mode` und `event_mode` |
| `until` | string | Ende des Testmodus, sonst `null` | nur bei `test_mode` |

---

## 🔍 Fehlersuche

1. **Logs ansehen:** `docker compose logs -f fpp-control`. Gemeldet werden nur Fehler, z. B. `Failed to send ntfy notification`, `ntfy.sh notification failed: HTTP …`, `MQTT publish failed with return code: X`, `Failed to connect to MQTT broker`.
2. **Einstellungen prüfen:** `docker compose exec fpp-control env | grep NOTIFY` – `NOTIFY_ENABLED=true`, mindestens eine Methode aktiviert, Topic oder URL gesetzt. Werte aus `config.json` erscheinen hier nicht.
3. **Häufige Ursachen:**

   | Problem | Ursache und Lösung |
   |---|---|
   | „Connection error“ oder „Timeout“ | Meist DNS im Container. Testen mit `docker compose exec fpp-control getent hosts ntfy.sh`; bei Bedarf in der Compose-Datei `dns: [1.1.1.1, 8.8.8.8]` setzen und `docker compose up -d` ausführen |
   | „HTTP 404“ oder „HTTP 403“ | Falscher Topic-Name oder falsche URL, oder geschütztes Topic ohne Token |
   | Nichts kommt an, kein Fehler im Log | Benachrichtigungen sind nicht aktiviert (`NOTIFY_ENABLED` und `…_ENABLED` der Methode), oder der Vorschau-Modus ist an |
   | MQTT verbindet nicht | Falsche Broker-Daten oder Firewall. Von außen testen: `mosquitto_pub -h 192.168.1.100 -p 1883 -u benutzer -P passwort -t test -m "Test"`. Mit TLS ist der Port meist 8883 |

4. **Von Hand testen,** aus dem Container:

   ```bash
   docker compose exec fpp-control python3 -c "
   import requests
   r = requests.post('https://ntfy.sh/dein-topic', data='Test aus dem Container'.encode(), headers={'Title': 'Test'}, timeout=5)
   print(r.status_code, r.text)
   "
   ```

   Oder vom PC: `curl -d "Test vom PC" https://ntfy.sh/dein-topic`

**Vorschau-Modus:** Mit `PREVIEW_MODE=true` wird **nichts** versendet. Zum Testen ohne FPP `PREVIEW_MODE=false` setzen – Benachrichtigungen kommen auch, wenn der FPP nicht erreichbar ist.

---

## 🔐 Sicherheitshinweise

- **ntfy.sh:** Eindeutige Topic-Namen verwenden. Besser: [eigener Server](https://docs.ntfy.sh/install/) oder [geschütztes Topic](https://docs.ntfy.sh/publish/#access-tokens) mit Token.
- **MQTT:** TLS einschalten, starke Passwörter verwenden, den MQTT-Benutzer auf die nötigen Topics beschränken.
- **Webhooks:** HTTPS verwenden, Tokens nie in öffentliche Repositories schreiben, sondern z. B. als Docker Secret ablegen.
- **Home Assistant:** Langlebige Tokens sicher aufbewahren, schwer zu erratende Webhook-IDs wählen, Home Assistant möglichst nur im LAN erreichbar lassen.

---

## 🔀 Mehrere Methoden gleichzeitig

Alle aktivierten Methoden bekommen dieselbe Nachricht; ein Fehler bei einer stört die anderen nicht.

```bash
NOTIFY_ENABLED=true

# ntfy fürs Handy
NOTIFY_NTFY_ENABLED=true
NOTIFY_NTFY_TOPIC=meine-show-123

# MQTT für Home Assistant
NOTIFY_MQTT_ENABLED=true
NOTIFY_MQTT_BROKER=192.168.1.100
NOTIFY_MQTT_TOPIC=fpp-control/notifications
```
