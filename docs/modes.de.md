# 🚦 Betriebsarten: Handbetrieb, Testmodus, Veranstaltungsmodus

**Deutsch** · [English](modes.md)

Zurück zur [README](../README.de.md).

| Betriebsart | Wofür | Endet |
|---|---|---|
| [Handbetrieb](#-handbetrieb) | Du steuerst den FPP selbst, die App hält sich raus | von Hand |
| [Testmodus](#-testmodus) | Shows und Wünsche außerhalb der Showzeiten ausprobieren | von selbst (Standard: 60 Minuten) |
| [Veranstaltungsmodus](#-veranstaltungsmodus) | Musik und zufällige Lieder laufen von allein, unabhängig von den Showzeiten | von Hand |

Alle drei werden über Adressen mit einem geheimen Token geschaltet. Sind mehrere an, gewinnt der Handbetrieb.

| Variable | config.json | Beschreibung | Standard |
|---|---|---|---|
| `CONTROL_TOKEN` | `controlToken` | Geheimnis für `/api/control` (auch als `CONTROL_TOKEN_FILE`) | leer (abgeschaltet) |
| `TEST_MODE_MINUTES` | `testModeMinutes` | Dauer des Testmodus in Minuten (1–720) | `60` |

Mit der [geführten Installation](installation.de.md) setzt `sudo fpp-control set CONTROL_TOKEN neu` ein zufälliges Geheimnis, und `sudo fpp-control links` zeigt alle Adressen fertig zum Kopieren.

Die Einstellungen des Veranstaltungsmodus stehen in [seinem Abschnitt](#-veranstaltungsmodus).

---

## 🚦 Handbetrieb

Für Veranstaltungen, bei denen du den FPP von Hand steuerst, schaltest du die App ab: Dann lässt sie den FPP in Ruhe, bis du sie wieder einschaltest. Solange sie aus ist,

- startet sie keine Shows und keine Liedwünsche; die Knöpfe sind gesperrt, und die Seite sagt, dass die Show gerade von Hand gesteuert wird,
- verwirft sie die wartenden Wünsche und überspringt geplante Shows (sie starten danach nicht verspätet),
- fasst sie weder Hintergrund-Effekt noch Lautstärke an und zeigt keinen Zugangscode an der Matrix,
- zeigt sie weiter an, was gerade läuft, und FalconBeat funktioniert weiter.

Sobald du sie wieder einschaltest, läuft alles wie gewohnt: Läuft gerade nichts, startet die App (innerhalb der Showzeiten) den Hintergrund-Effekt und setzt die Lautstärke wieder. Der Schalter übersteht einen Neustart der App. Benachrichtigungen melden jede Änderung.

Einen langen, zufälligen Token setzen:

```bash
CONTROL_TOKEN=ein-langes-zufaelliges-geheimnis   # z. B. aus: openssl rand -hex 16
```

Dann eine dieser Adressen aufrufen (ohne `CONTROL_TOKEN` antworten sie mit 404):

| Adresse | Wirkung |
|---|---|
| `/api/control/off?token=…` | Handbetrieb an (die App hält sich raus) |
| `/api/control/on?token=…` | Die App übernimmt wieder |
| `/api/control?token=…` | Zeigt nur den aktuellen Zustand |

Der Token geht auch als `Authorization: Bearer …` oder `X-Control-Token`; `POST /api/control` mit `{"enabled": false}` funktioniert ebenfalls. Falsche Tokens zählen wie ein falscher Zugangscode als Fehlversuch.

**Aus dem FPP heraus:** Der FPP kann so eine Adresse mit seinem Befehl *URL* aufrufen.

1. Im FPP unter *Content Setup → Command Presets* zwei Presets anlegen, z. B. `WebControl aus` und `WebControl an`, jeweils mit dem Befehl **URL**, Methode **GET** und der Adresse, z. B. `https://lichter.example.de/api/control/off?token=…`. Der FPP muss die App unter dieser Adresse erreichen.
2. Je nach Bedarf verwenden:
   - **Scheduler:** Für eine geplante Veranstaltung einen Scheduler-Eintrag vom Typ *Command* mit dem Befehl **Trigger Command Preset** und `WebControl aus` davor und einen mit `WebControl an` danach.
   - **Playlist:** Ein *Command*-Eintrag (**Trigger Command Preset**) am Anfang der Veranstaltungs-Playlist (und `WebControl an` am Ende).
   - **Von Hand:** Eine Playlist, die nur den Befehl enthält, z. B. `WebControl aus`; bei Bedarf auf der Statusseite des FPP starten.

**Vom Handy:** Die Adressen als Lesezeichen speichern. Behalte sie für dich: Wer den Token kennt, kann die App abschalten.

## 🧪 Testmodus

Mit demselben Token lässt sich ein Testmodus einschalten: Dann funktionieren die Show-Knöpfe und Liedwünsche auch außerhalb der Showzeiten (Ruhezeit und außerhalb des Showzeitraums), damit du sie live ausprobieren kannst. Der Zugangscode erscheint dann auch an der Matrix. Die Seite zeigt einen Hinweis „Testmodus bis …“.

| Adresse | Wirkung |
|---|---|
| `/api/control/test/on?token=…` | Testmodus an (für `TEST_MODE_MINUTES`, Standard 60 Minuten; erneut aufrufen verlängert) |
| `/api/control/test/on?token=…&minutes=120` | Testmodus für eine eigene Dauer (1–720 Minuten) |
| `/api/control/test/off?token=…` | Testmodus aus |

- Nach Ablauf schaltet er sich von selbst ab, auch über einen Neustart der App hinweg.
- Alles andere bleibt wie gewohnt: Sperre während einer laufenden Show, Wunsch-Limits, Zugangscode und geplante Shows. Die Prüfung auf das Showende greift nur innerhalb der Showzeiten.
- Shows und Wünsche, die nur dank Testmodus möglich waren, landen nicht in der Statistik. Benachrichtigungen werden verschickt, damit du auch die testen kannst.
- Wird der Testmodus außerhalb der Showzeiten beendet, verwirft die App noch wartende Wünsche; was gerade läuft, spielt zu Ende.
- Der Handbetrieb hat Vorrang: Ist er an, bleibt alles gesperrt.

Im FPP lässt sich der Testmodus genauso wie der Handbetrieb als Command Preset anlegen (z. B. `WebControl Test an` / `WebControl Test aus`). Nicht in Chats einfügen, weil Linkvorschauen die Adresse aufrufen.

## 🎪 Veranstaltungsmodus

Für eine Veranstaltung (z. B. Weihnachtsmarkt, Hoffest) läuft die Anlage im Veranstaltungsmodus von selbst weiter, ohne dass jemand Shows starten muss:

- **Shows und Wünsche** funktionieren wie gewohnt, aber unabhängig von den Showzeiten (wie im Testmodus, nur ohne Ablaufzeit). Sie zählen normal in der Statistik.
- **Zufallsauswahl:** Alle `EVENT_RANDOM_INTERVAL_MINUTES` Minuten spielt die App `EVENT_RANDOM_COUNT` zufällige Lieder aus der Wunschliste (nur Einträge mit Sequenz; kürzlich gespielte kommen erst wieder dran, wenn alle einmal dran waren). Sie wartet dafür das Ende des laufenden Musikstücks ab, aber nie eine laufende Show oder einen Wunsch. Wünsche, die währenddessen eingehen, kommen direkt danach dran. Die Pause zählt ab dem Ende der letzten Zufallsauswahl.
- **Musik dazwischen:** Läuft keine Show, kein Wunsch und keine Zufallsauswahl, spielt die App die Playlist `FPP_EVENT_MUSIC_PLAYLIST` (Standard `Musik`, nur MP3-Einträge). Dazu läuft der Hintergrund-Effekt, und der Tagescode steht an der Matrix (bei gesetztem `CODE_MATRIX_MODEL`). Ein Wunsch oder eine Show unterbricht die Musik sofort; danach startet sie von vorn. Soll sie gemischt laufen, stelle in der FPP-Playlist *Zufällig* ein.

| Adresse | Wirkung |
|---|---|
| `/api/control/event/on?token=…` | Veranstaltungsmodus an |
| `/api/control/event/off?token=…` | Veranstaltungsmodus aus (die Musik stoppt, eine laufende Zufallsauswahl spielt zu Ende) |

| Variable | `config.json` | Bedeutung | Standard |
|---|---|---|---|
| `FPP_EVENT_MUSIC_PLAYLIST` | `eventMusicPlaylist` | FPP-Playlist mit der Musik für die Zeit dazwischen (nur Audio) | `Musik` |
| `EVENT_RANDOM_INTERVAL_MINUTES` | `eventRandomIntervalMinutes` | Minuten Musik zwischen zwei Zufallsauswahlen (`0` = keine) | `15` |
| `EVENT_RANDOM_COUNT` | `eventRandomCount` | Wie viele Lieder je Zufallsauswahl, fest (`2`) oder als Bereich (`1-2`) | `1-2` |
| `FPP_EVENT_MUSIC_VOLUME` | `eventMusicVolume` | Lautstärke der Musik, leer = wie `FPP_SHOW_VOLUME` | leer |

- Der Zustand bleibt über einen Neustart der App erhalten; er hat kein Ablaufdatum. Zum Planen eignen sich wieder Command Presets im FPP-Scheduler (`WebControl Veranstaltung an` / `… aus`).
- Der Handbetrieb hat Vorrang: Ist er an, ruht auch der Veranstaltungsmodus.
- Die Seite zeigt den Hinweis „Veranstaltungsmodus“, „Jetzt läuft“ nennt Musik und Zufallsauswahl als solche. Während einer Zufallsauswahl sind die Show-Knöpfe gesperrt.
- **Geplante Shows** (`FPP_SHOW_SCHEDULE`) bleiben erhalten und starten zu ihren Uhrzeiten, im Veranstaltungsmodus auch außerhalb des Showzeitraums und in der Ruhezeit. Sie unterbrechen Musik und Zufallsauswahl; danach geht es mit Musik weiter. In den 5 Minuten vor einer geplanten Show startet keine Zufallsauswahl, damit sie nicht abgeschnitten wird.
