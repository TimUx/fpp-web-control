# Changelog

Alle nennenswerten Änderungen an diesem Projekt werden in dieser Datei dokumentiert.

Das Format basiert auf [Keep a Changelog](https://keepachangelog.com/de/1.0.0/),
und dieses Projekt hält sich an [Semantic Versioning](https://semver.org/lang/de/).

---

## [Unreleased]

---

## [1.18.2] - 2027-01-02

### Security
- **Sperre nach falschen Codes nicht mehr umgehbar:** `X-Forwarded-For` zählt nur noch, wenn die Verbindung von einem vertrauenswürdigen Proxy kommt (neue Einstellung `TRUSTED_PROXIES`, Standard: private Netze). Bisher konnte ein direkt verbundener Besucher bei jedem Versuch eine andere Adresse vortäuschen. Wer die App ohne Proxy betreibt, setzt `TRUSTED_PROXIES=none`.

### Fixed
- **Tageswechsel des Codes sperrt niemanden mehr aus:** Derselbe falsche Code zählt pro Adresse nur einmal. Bisher reichten einige Handys mit dem Code von gestern hinter einer Mobilfunk-Adresse für die Sperre.
- **Handbetrieb greift sofort:** Ein Start, der beim Einschalten schon lief, bricht vor dem nächsten Befehl an den FPP ab.
- Wartezeiten in der Warteschlange enthalten die Vorspanne; nach einer Unterbrechung durch eine geplante Show stimmt die Restzeit des Wunsches wieder.
- Shows und Wünsche müssen 15 Sekunden vor der nächsten geplanten Show zu Ende sein, weil der Start selbst Zeit braucht.
- Die Länge einer Show wird auch erkannt, wenn der FPP sie als `seconds`, `length` oder `time` angibt.
- Im Testmodus außerhalb der Saison gilt das Ende der Showzeit nicht mehr.
- Mit nur einem Show-Knopf enthält der Standard-Zeitplan keine zweite, nicht vorhandene Show mehr.
- Meldet der FPP nach einem langsamen Start keinen Playlist-Namen, wird die Playlist nicht ein zweites Mal gestartet.
- Laufschrift: Weicht die eingestellte Verkabelung der Matrix von der im FPP ab, zeichnet die App den Titel wieder selbst.
- Genres: Alltagswörter im Titel („The House That Built Me“) ergeben kein Genre mehr, „Weinachts-Medley“ gilt als Weihnachtslied, und Filter und Beschriftung erscheinen in der offenen Wunschliste, sobald die Erkennung fertig ist.
- Suche in der Wunschliste findet auch Titel in anderen Schriften (z. B. Kyrillisch). Ihre Leiste bleibt auch in älteren Browsern oben stehen.
- Statistik- und Spendenseite laden sich nach einem Update ebenfalls neu.
- Ohne Docker wird `config/config.json` auch ohne `APP_CONFIG_PATH` gefunden.

---

## [1.18.1] - 2026-12-27

### Fixed
- **Kein Hintergrund-Effekt mehr zwischen den Liedern einer Show:** Fragte die App den FPP genau beim Start einer Show ab, galt er noch als untätig. Sie schaltete dann den Hintergrund wieder ein, der in jeder Pause zwischen zwei Liedern zu sehen war, und stellte den Ton für einige Sekunden auf die Ruhelautstärke.
- Ein Wunsch, der sich nicht starten lässt, wird nach drei Versuchen aus der Warteschlange genommen. Bisher versuchte die App es endlos, und das Haus blieb dunkel.
- Ein unerwarteter Fehler beendet die Statusabfrage und den Zeitplan nicht mehr.

### Changed
- **Shows und Wünsche steuern den Hintergrund-Effekt jetzt selbst:** Vor dem Start einer Show, eines Wunsches oder der Zufallslieder hält die App ihn an und sperrt ihn, bis nichts mehr läuft und kein Wunsch mehr wartet. Die Abfrage des FPP erkennt das Ende und dient sonst als Sicherheitsnetz. Startet etwas anderes den Effekt während einer Show, z. B. der FPP-Scheduler, hält die App ihn wieder an.
- Eine laufende oder gerade startende Show kann nur noch von einer geplanten Show abgelöst werden, nicht mehr von einem gleichzeitigen Wunsch oder einer zweiten Show.
- Pausiert der FPP oder spielt er nach „Stop Gracefully“ noch das letzte Lied, gilt die Show nicht mehr als beendet.

---

## [1.18.0] - 2026-12-27

### Added
- **Geführte Installation mit einem Befehl** (`install.sh`): fragt auf Deutsch oder Englisch alles Nötige ab und richtet die App mit Docker oder ohne Container als Systemdienst ein, auf Wunsch mit Caddy, Cloudflare Tunnel oder passend zu einem vorhandenen Reverse Proxy. Playlists, Effekte und Matrix-Modelle liest sie direkt vom FPP. Gibt es für die CPU kein fertiges Image (z. B. 32-Bit-Systeme), baut sie es vor Ort.
- **Verwaltung auf der Konsole** (`sudo fpp-control`): Menü und direkte Befehle für Einstellungen, Netzwerk, Updates mit Sicherung und automatischem Zurück zur alten Version, Neustart, Protokoll, Sicherungen und Deinstallation.
- **Anleitung „Installation und Verwaltung“** (`docs/installation.de.md`, `docs/installation.md`): Vorbereitung, jeder Schritt der Installation, alle Befehle, Umstieg von einer Installation von Hand und Fehlersuche. Der Schnellstart in der README führt jetzt darüber.
- **Fertiges Image auch für den Raspberry Pi:** Neue Versionen erscheinen unter `ghcr.io/timux/fpp-web-control` jetzt zusätzlich für 64-Bit-ARM (`linux/arm64`). Docker wählt das passende Image selbst aus. Auf dem Raspberry Pi ist dafür ein 64-Bit-Betriebssystem nötig.

### Changed
- `.env.example` enthält jetzt `TZ`. Ohne Zeitzone läuft der Container in UTC, und alle Showzeiten verschieben sich.

---

## [1.17.0] - 2026-12-23

### Added
- **Auch Liedwünsche überschneiden sich nicht mehr mit geplanten Shows:** Lieder, die samt Warteschlange davor beim Beginn der nächsten geplanten Show noch laufen würden, sind in der Wunschliste gesperrt („Zu lang bis … Uhr“), und der Server lehnt sie ab. Passt vorher gar nichts mehr, sagt der Hinweis auf der Startseite das. `GET /api/requests/songs` enthält dafür `tooLongBefore`.

### Changed
- Gesperrte Lieder sind in der Wunschliste jetzt deutlich ausgegraut.

---

## [1.16.0] - 2026-12-23

### Added
- **Keine Überschneidung mit geplanten Shows:** Besucher können keine Show mehr starten, die beim Beginn der nächsten geplanten Show noch laufen würde und dann abgebrochen würde. Der Knopf ist gesperrt und zeigt „Zu lang bis … Uhr“. Ein Hinweis auf der Startseite nennt die Uhrzeit und was noch geht: eine kürzere Show, falls eine passt, oder einzelne Lieder. Auch der Server lehnt den Start ab. `GET /api/state` enthält dafür `showConflict`.

---

## [1.15.0] - 2026-12-23

### Changed
- **Startseite, neue Reihenfolge der Knöpfe:** „Lied wünschen“ steht jetzt ganz oben, darunter „Spenden“, dann die Show-Knöpfe. „Spenden“ stand bisher unter der Warteschlange; bei geöffneter Wunschliste ist der Knopf ausgeblendet.
- **Dokumentation überarbeitet:** Alle Screenshots sind neu, jetzt auch auf Englisch und mit dem Veranstaltungsmodus. Die Betriebsarten (`docs/modes.de.md`) und der Genre-Filter (`docs/genres.de.md`) haben eigene Seiten, die README ist kürzer. `NOTIFICATIONS.de.md` ist gestrafft; `ARCHITECTURE.md` und `CONTRIBUTING.md` sind auf dem aktuellen Stand.
- **Beispielkonfigurationen:** `docker-stack.yml` und `config.example.json` enthalten jetzt auch die neueren Einstellungen (`FPP_SHOWS`, Sprache, Lautstärke, Betriebsarten, Vorspann).

### Fixed
- **Falsche Angaben in der Benachrichtigungs-Anleitung:** Änderungen in `.env` brauchen `docker compose up -d`, ein `restart` liest die Datei nicht neu ein. Die Beispiele für Signal, Telegram und Nextcloud Talk sind entfernt, weil diese Dienste das Format der App nicht direkt annehmen.

---

## [1.14.1] - 2026-12-12

### Changed
- gunicorn 27.0.1 (bisher 26.2.0).

---

## [1.14.0] - 2026-12-05

### Added
- **Veranstaltungsmodus** (`/api/control/event/on` und `/api/control/event/off`, gleicher `CONTROL_TOKEN` wie Handbetrieb und Testmodus; auch `POST /api/control` mit `{"event": true}`): Shows und Wünsche funktionieren unabhängig von den Showzeiten. Alle `EVENT_RANDOM_INTERVAL_MINUTES` Minuten (Standard 15) spielt die App `EVENT_RANDOM_COUNT` (Standard `1-2`) zufällige Lieder aus der Wunschliste, am Ende des laufenden Musikstücks und nie mitten in eine Show oder einen Wunsch. Dazwischen läuft die Playlist `FPP_EVENT_MUSIC_PLAYLIST` (Standard `Musik`, nur MP3) mit Hintergrund-Effekt und Tagescode an der Matrix, optional mit eigener Lautstärke `FPP_EVENT_MUSIC_VOLUME`. Geplante Shows (`FPP_SHOW_SCHEDULE`) bleiben erhalten und starten auch außerhalb des Showzeitraums und in der Ruhezeit; 5 Minuten davor startet keine Zufallsauswahl mehr. Der Zustand übersteht einen Neustart; die Seite zeigt „Veranstaltungsmodus“, „Jetzt läuft“ nennt Musik und Zufallsauswahl.

---

## [1.13.2] - 2026-12-04

### Fixed
- **Filmmusik am Dateinamen:** „Film“, „Soundtrack“, „Musical“ oder „Disney“ in Titel oder Dateiname ergibt Film & Musical, vor Genre-Playlists, Tag und Online-Erkennung. `Der ewige Kreis` (Datei „…-Original-Film.mp3“) stand bisher unter Jazz, dem Genre der Sängerin.
- **Weihnachts-Medleys:** Ein Medley mit „Weihnacht“/„Christmas“ in Titel oder Dateiname ist ein Weihnachtslied, auch wenn es in einer Playlist „Kids“ steht.
- **Parodie einer Band vor Genre-Wörtern:** Eine bei MusicBrainz gefundene Band in `( … Parody )` zählt vor Genre-Wörtern in derselben Klammer und wird jetzt auch nachgeschlagen, wenn die Note ein Genre-Wort enthält. `AC/DC` wird in der Suche richtig maskiert.

---

## [1.13.1] - 2026-12-04

### Changed
- **Genre-Filter als Auswahlfeld:** Statt Knöpfen mit „+N mehr“ steht über der Wunschliste ein Auswahlfeld „Alle Genres“ mit allen gefundenen Genres und der Zahl ihrer Lieder. Es braucht nur eine Zeile, egal wie viele Genres es gibt, und öffnet auf dem Handy die Auswahlliste des Systems.

### Fixed
- **Genre bei Mashups:** „Mashup“ in Note oder Tag galt als Elektro. Es ist aber eine Machart, kein Genre, und zählt nicht mehr; `( Mashup Parody )` wird auch nicht mehr als Band gesucht. Als letzte Quelle zählen jetzt Wörter im Titel selbst („Hits“/„Charts“ = Pop), sodass `80's Hits Santa Style` Pop ist statt Elektro.

---

## [1.13.0] - 2026-12-04

### Added
- **Als App installierbar (PWA):** Manifest (`/manifest.webmanifest`) mit dem Namen der Show und Icons in `static/icons/`, dazu ein Service Worker (`/sw.js`), damit Browser „App installieren“ bzw. „Zum Startbildschirm“ anbieten. Die installierte App öffnet ohne Browserleiste. Bewusst ohne Offline-Modus: Der Service Worker speichert nichts zwischen, alle Anfragen gehen wie bisher an den Server.

---

## [1.12.0] - 2026-12-04

### Added
- **Genre-Filter in der Wunschliste:** Die App ermittelt das Genre jedes Wunschlieds und zeigt über der Liste Filter-Knöpfe (z. B. „Rock & Metal“, „Schlager“, „Pop“), sobald es mindestens zwei Genres gibt. Das Genre steht auch unter jedem Titel. Quelle ist zuerst der Genre-Tag der Musikdatei (über `/api/media/<datei>/meta` des FPP). Fehlt er oder sagt er nichts („Other“), erkennt die App das Lied online: mit `ACOUSTID_API_KEY` am akustischen Fingerabdruck (`fpcalc`, jetzt im Docker-Image), sonst über eine MusicBrainz-Suche nach Interpret und Titel aus Tags, Dateiname oder Note. Die Genres werden auf feste Gruppen abgebildet; „Weihnachtslieder“ gilt nur, wenn nichts anderes bekannt ist. Ergebnisse stehen in `data/genres.json`. Neue Einstellungen `GENRE_DETECTION` (`auto`/`tags`/`off`) und `ACOUSTID_API_KEY`.
- **Genre aus Note und Playlists:** Vor dem Tag der Musikdatei zählen ein Genre in Klammern in der Note (`Carol of the Bells ( Classic )`) und FPP-Playlists, die nach einem Genre heißen (`Rock`, `Klassik`, `Kids`) und das Lied enthalten. Klammern mit dem Interpreten (`( For King & Country )`) zählen nicht als Genre. Lieder ohne erkanntes Genre stehen unter „Sonstiges“.
- **Parodien, Cover, traditionelle Lieder:** `( AC/DC Parody )` oder `( Queen Cover )` in der Note ergibt das Genre der Band (MusicBrainz). `( Sophia / Pop )` = Interpret und Genre. Lieder mit „traditional“ als Komponist bei MusicBrainz und Lieder in einer Playlist „Traditionell“ gelten als Weihnachtslieder, egal wer singt. AcoustID bevorzugt die Aufnahme, die zu Dateiname, Note oder Tag passt (statt einer Cover-Version).
- **Viele Genres:** Die Filter-Knöpfe brechen in mehrere Zeilen um; bei mehr als sechs Genres stehen die größten vorne und der Rest hinter „+N mehr“.

---

## [1.11.4] - 2026-12-02

### Changed
- **Befehle an den FPP per POST:** Playlist-Start, Stopp und Hintergrund-Effekt gingen bisher per `GET` an den FPP. FPP 10.3 und neuer melden das im Log als veraltet, FPP 11 wird es ablehnen. Die App schickt Befehle jetzt per `POST /api/command` und startet Playlists per `POST /api/playlist/<name>/start` (nur ab FPP 10.3, ältere FPP weiter per `GET`; die App fragt dafür einmal die FPP-Version ab). Den zusätzlichen Aufruf `/api/playlists/stop` gibt es nicht mehr, weil `Stop Now` die Playlist schon beendet.

---

## [1.11.3] - 2026-11-30

### Changed
- **Keine FPP-Einstellungs-Backups mehr durch Wünsche:** Jedes Anlegen und Löschen der temporären Wunsch-Playlist über `/api/playlist` ließ den FPP ein komplettes Backup (rund 400 kB) auf die SD-Karte schreiben und verzögerte den Start. Die App schreibt und löscht die Playlist jetzt über die Datei-Schnittstelle (`/api/file/playlists`); der bisherige Weg bleibt als Rückfall.

### Fixed
- **Wunschtitel startet mit dem Vorspann statt in dessen Mitte:** Der FPP beantwortet den Playlist-Start erst 6–8 Sekunden später, die Laufschrift begann deshalb mitten im Vorspann und lief bis zu 4 Sekunden ins Lied hinein. Jetzt stößt die App sie unmittelbar vor dem Playlist-Start an. Sie hat so mehr Zeit (läuft langsamer), endet vor dem Lied, und der FPP muss den Text nicht mehr während des laufenden Vorspanns zeichnen.

---

## [1.11.2] - 2026-11-29

### Changed
- **Weniger Aufrufe am FPP** (während einer Show etwa 15–20 statt 60 pro Minute):
  - Statusabfrage und Anzeige des Tagescodes teilen sich eine Statusantwort, statt den FPP beide getrennt zu fragen.
  - Während ein Lied läuft, fragt die Code-Anzeige erst 4 Sekunden vor dessen Ende wieder im 1,5-Sekunden-Takt nach. Der Code erscheint in der Pause danach genauso schnell wie bisher.
  - Die temporäre Wunsch-Playlist wird einmal nach dem Wunsch gelöscht, nicht mehr bei jeder Statusabfrage im Leerlauf. Sie wird auch nicht mehr gelöscht, während ein neuer Wunsch sie gerade anlegt.
  - Ob das FalconBeat-Plugin am FPP installiert und aktiv ist, fragt die App alle 2 Minuten statt alle 30 Sekunden ab (den FalconBeat-Server selbst weiterhin alle 30 Sekunden).

## [1.11.1] - 2026-11-29

### Fixed
- **Wunschlieder liefen doppelt (oder dreifach):** Mit Vorspann antwortet der FPP auf den Playlist-Start erst, wenn der Vorspann klingt – oft nach 8 Sekunden und mehr. Die App hielt das für einen Fehlstart, obwohl das Lied lief, und startete es danach erneut. Jetzt wartet sie bis zu 30 Sekunden, fragt nach einem Fehler beim FPP nach, ob die Playlist trotzdem läuft, und nutzt den Ersatzweg über die Befehls-API nur dann (dieser schickte bisher den Playlist-Namen falsch mit und schlug immer fehl).
- **Kein Doppelstart mehr zwischen Wunsch und Statusabfrage:** Solange ein Wunsch gestartet wird, startet die Statusabfrage keinen zweiten, löscht die temporäre Playlist nicht und wertet ein kurzes „idle“ direkt nach dem Start nicht als Liedende. Meldet der FPP zwischen zwei Einträgen keinen Playlist-Namen, gilt der Wunsch nicht mehr als unterbrochen.

---

## [1.11.0] - 2026-11-25

### Added
- **Ersatzadresse für den FPP** (`FPP_FALLBACK_URLS`): Antwortet der FPP unter `FPP_BASE_URL` nicht (z. B. Netzwerkkabel getrennt), wechselt die App zur nächsten Adresse desselben FPP, etwa seiner WLAN-Adresse, und kehrt zur ersten zurück, sobald sie wieder antwortet (Prüfung jede Minute). Die Statusabfrage gibt bei einem gezogenen Kabel nach 3 Sekunden auf statt nach 8. `/api/control` zeigt die genutzte Adresse (`fppUrl`).

### Changed
- **Laufschrift vor dem Wunsch ruckelt nicht mehr:** Der FPP zeichnet den Titel jetzt selbst (Overlay-Effekt *Text*, geglättete Schrift in Matrixhöhe) und schiebt ihn gleichmäßig Pixel für Pixel, statt dass die App jedes Bild über das Netzwerk schickt. Die Geschwindigkeit passt den Titel in den Vorspann. Ältere FPP ohne den Effekt bekommen automatisch die bisherige Methode (`FPP_WISH_TITLE_RENDERER`, `FPP_WISH_TITLE_FONT`).
- **Lautstärke per FPP-Befehl *Volume Set*:** `/api/system/volume` schrieb bei jeder Änderung die FPP-Einstellungen samt Backup auf die SD-Karte. Nach einer Unterbrechung zum FPP setzt die App die Lautstärke neu, weil ein neu gestarteter FPP mit der gespeicherten Lautstärke beginnt.

---

## [1.10.0] - 2026-11-25

### Added
- **Wunschliste: Suche und Sortierung.** Ein Suchfeld filtert beim Tippen (ohne Rücksicht auf Groß-/Kleinschreibung, Akzente und Wortreihenfolge). Sortiert wird standardmäßig alphabetisch mit Buchstaben-Trennern (englische Artikel wie „The“ zählen nicht mit); alternativ „Beliebt“ (am häufigsten gewünscht, aus der Statistik) und „Kurz zuerst“. Die gewählte Sortierung merkt sich das Gerät. `/api/requests/songs` liefert dafür `wishes`.

### Changed
- **Wunschliste:** Kopf mit Überschrift, Suche und Sortierung bleibt beim Scrollen oben stehen. Solange die Liste offen ist, sind Zeiten & Adresse, Countdown und allgemeine Hinweise ausgeblendet. Nach dem Wunsch geht es zurück an den Anfang der Startseite.

---

## [1.9.0] - 2026-11-23

### Added
- **Testmodus** (`/api/control/test/on` und `/api/control/test/off`, gleicher `CONTROL_TOKEN` wie der Handbetrieb): Show-Knöpfe und Liedwünsche funktionieren auch außerhalb der Showzeiten, damit sie sich live testen lassen. Er läuft `TEST_MODE_MINUTES` lang (Standard 60, per `?minutes=` änderbar) und schaltet sich dann selbst ab. Die Seite zeigt „Testmodus bis …“; Testläufe außerhalb der Showzeiten zählen nicht in der Statistik.

### Changed
- README: Die Anleitung für FPP-Presets nennt den Befehl **Trigger Command Preset**.

---

## [1.8.0] - 2026-11-22

### Added
- **Handbetrieb** (`CONTROL_TOKEN`, `/api/control/off` und `/api/control/on`): Für Veranstaltungen, bei denen der FPP von Hand gesteuert wird, lässt sich die App abschalten. Sie startet dann keine Shows, Wünsche oder geplanten Shows, fasst Hintergrund, Lautstärke und Matrix nicht an und zeigt den Besuchern einen Hinweis; wartende Wünsche werden verworfen. Nach dem Wiedereinschalten läuft alles wie gewohnt. Der Schalter übersteht einen Neustart und lässt sich aus dem FPP heraus (Befehl *URL* im Scheduler oder in einer Playlist) oder per Lesezeichen umlegen.
- **Spielzeit auf den Show-Knöpfen**: Unter der Beschriftung steht, wie lange die Show dauert (z. B. „22 Min.“ oder „1 Std. 5 Min.“), ausgelesen aus der FPP-Playlist und einmal pro Minute aktualisiert.

---

## [1.7.0] - 2026-11-20

### Added
- **Sonder-Shows** (`"special": true` in `FPP_SHOWS`): Shows neben den Haupt-Shows, etwa nach Genre oder mit Liedern vergangener Jahre, bekommen einen dezenteren Knopf (gleich groß, gedeckte Farbe), damit die Haupt-Shows vorne stehen.

---

## [1.6.0] - 2026-11-20

### Added
- **Beliebig viele Show-Knöpfe** (`FPP_SHOWS`): Jede Playlist bekommt einen roten Knopf (zwei pro Zeile, alle gleich groß, ein einzelner letzter mittig), mit eigener Beschriftung, optionalem Symbol und Kurznamen für den Countdown. Kurzform `Show=Show starten|Kids=Kids-Show starten|Retro`, ausführlich als JSON-Liste. Für die Knöpfe gibt es neue Symbole: Weihnachten (Baum, Schneeflocke, Glocke, Schlitten, Zuckerstange, Schneemann …), Musik (Gitarre, Schlagzeug, Mikrofon, Schallplatte, Kopfhörer, Mischpult, Blitz, Violine und Klavier für Klassik …) und mehr. Die Knöpfe heißen `playlist1`, `playlist2`, … und lassen sich so auch im Zeitplan verwenden. Ohne `FPP_SHOWS` bleibt es bei den zwei Knöpfen aus `FPP_PLAYLIST_1`/`_2`.

---

## [1.5.1] - 2026-11-18

### Changed
- **Statistik und Sprache als dezente Symbole**: Beide stehen getrennt von den Kanälen als zwei kleine Symbole ganz unten; das Sprach-Symbol wechselt zur jeweils anderen Sprache und nennt sie als Tooltip bzw. für Screenreader. Der Kanäle-Kasten zeigt nur noch die Kanäle und entfällt, wenn keine eingetragen sind.

---

## [1.5.0] - 2026-11-18

### Added
- **Kein Überziehen der Showzeit**: Shows und Wünsche, die über `FPP_SHOW_END_TIME` plus Puffer (`FPP_SHOW_END_TOLERANCE_MINUTES`, Standard 5) hinaus laufen würden, werden abgelehnt; die Meldung nennt, wann sie enden würden. Gerechnet wird mit dem, was gerade läuft (bei Shows mit allen restlichen Liedern der Playlist), und der ganzen Warteschlange. In der Wunschliste stehen solche Lieder als „Zu lang für heute“. Abschaltbar mit `FPP_SHOW_END_CHECK=false`.
- **Show-Start auch im Server gesperrt**, solange eine Show oder ein Wunsch läuft (bisher nur die Knöpfe im Browser).
- **Mehrsprachig (Englisch und Deutsch)**: Alle Seiten, Meldungen des Servers und Benachrichtigungen gibt es auf Englisch und Deutsch. Mit `APP_LANGUAGE=auto` (Standard) bekommt jeder Besucher die Sprache seines Browsers und kann unten auf der Seite umschalten; `APP_DEFAULT_LANGUAGE` gilt für andere Browsersprachen und für Benachrichtigungen. Weitere Sprachen lassen sich als `i18n/<code>.json` ergänzen.
- **Englische Dokumentation**: `README.md`, `NOTIFICATIONS.md` und `deploy/README.md` sind jetzt englisch, die deutschen Fassungen heißen `README.de.md`, `NOTIFICATIONS.de.md` und `deploy/README.de.md`.
- **Anleitung „Aus dem Internet erreichbar machen“** (`docs/internet-access.md`, deutsch `docs/internet-access.de.md`): Cloudflare Tunnel, eigene Domain bzw. DynDNS mit Portfreigabe und Reverse Proxy (Caddy, Nginx Proxy Manager, Traefik), Tailscale Funnel, VPS als Relais, FalconBeat-Pfade, Prüfung des Anschlusses auf DS-Lite/CGNAT und eine Sicherheits-Checkliste.
- **Lautstärke über die App** (`FPP_SHOW_VOLUME`, `FPP_IDLE_VOLUME`): Während Shows und Wünschen setzt die App die Lautstärke des FPP, auf Wunsch in beliebig vielen Zeiträumen (`16:00-18:00=90,18:00-20:00=75,20:00-21:00=50`), jeweils ab Beginn eines Lieds; sobald alles vorbei ist, geht sie auf den Leerlauf-Wert zurück. Auch eine direkt am FPP gestartete Show bekommt die Show-Lautstärke. Standardmäßig aus.

### Changed
- **Standardtexte folgen der Sprache**: Leere Einstellungen für Name, Untertitel, Knopf-Beschriftungen und Spendentexte zeigen jetzt den Standardtext in der Sprache des Besuchers. Wer bisher ohne `SITE_NAME` lief, sieht auf Englisch „FPP Light Show“.
- **Benachrichtigungen** kommen in `APP_DEFAULT_LANGUAGE` (Standard Englisch). Für deutsche Benachrichtigungen `APP_DEFAULT_LANGUAGE=de` setzen.
- **Hintergrund-Effekt außerhalb der Showzeiten**: Die App schaltet ihn nach dem Ende der Showzeit nicht mehr ab und schickt dafür auch nicht mehr alle 15 Sekunden „FSEQ Effect Stop“. Der FPP kann so als normale Weihnachtsbeleuchtung weiterlaufen. Hat die App ihn für eine Show oder einen Wunsch angehalten, der über das Ende der Showzeit hinaus lief, startet sie ihn danach wieder.

### Fixed
- **Hintergrund nach einem FPP-Neustart**: Die App fragt beim FPP nach, ob der Effekt wirklich läuft, statt sich auf ihre eigene Markierung zu verlassen. Bisher startete sie ihn nach einem Neustart des FPP während der Showzeit erst nach der nächsten Show wieder.

---

## [1.4.2] - 2026-11-16

### Changed
- **„Musik hören“ in eigener Zeile**: Der Lautsprecher-Knopf steht jetzt in voller Breite zwischen „Jetzt läuft“ und den Show-Knöpfen. Bei langen Liedtiteln rutschte er auf dem Handy rechts aus dem Bild; lange Titel ohne Leerzeichen werden außerdem umbrochen.

---

## [1.4.1] - 2026-11-16

### Fixed
- **Veraltete Seite im Browser (vor allem Safari)**: Skripte und Styles tragen jetzt einen Inhalts-Hash in der Adresse (`app.js?v=…`) und werden nach einem Update sofort neu geladen; bisher blieben Teile bis zu einer Woche im Browser-Cache. Seiten und API-Antworten werden nicht mehr zwischengespeichert, Icons bei jedem Aufruf beim Server abgeglichen. Ein noch offener Tab lädt sich nach einem Update einmal selbst neu – nicht, solange darüber Musik läuft.

---

## [1.4.0] - 2026-11-16

### Added
- Vorspann vor Wunschliedern (`FPP_WISH_LEAD_IN_SEQUENCE`, optional mit Musik über `FPP_WISH_LEAD_IN_MEDIA`, oder `FPP_WISH_LEAD_IN_SECONDS`; Standard: aus): eine kurze Sequenz oder Pause vor jedem Wunsch, in der die Handys das Lied von FalconBeat laden, damit der Ton mit dem ersten Takt einsetzt. Restzeit und Wartezeiten rechnen den Vorspann mit ein
- Titel des Wunschs als Laufschrift an der Matrix während des Vorspanns (`FPP_WISH_TITLE_ON_MATRIX`, `FPP_WISH_TITLE_COLOR`; Standard: aus). `code_matrix.py` kann dafür Buchstaben zeichnen und hat den Testmodus `--scroll`

### Fixed
- „Musik hören“ blieb endlos bei „Lädt …“, wenn der FalconBeat-Server die Audiodatei eines Lieds nicht ausliefern konnte. Der Knopf zeigt jetzt „Kein Ton“, die App versucht es mit wachsendem Abstand erneut (statt jede Sekunde) und umgeht dabei den Browser-Cache, damit eine zwischengespeicherte Fehlerantwort das Laden nicht eine Stunde lang blockiert

---

## [1.3.0] - 2026-11-10

### Changed
- Die Statistik zeigt nur noch das aktuelle Kalenderjahr. Frühere Jahre sind über eine Jahresauswahl als Archiv erreichbar (`/statistics?year=JJJJ`, API `GET /api/statistics?year=JJJJ` mit Liste der vorhandenen Jahre)

---

## [1.2.0] - 2026-11-10

### Changed
- Die Startseite zeigt allen Besuchern sofort alle Knöpfe. Der Zugangscode wird erst abgefragt, wenn eine Show gestartet oder ein Lied gewünscht werden soll (Dialog über der Seite), danach läuft die Aktion weiter
- Spenden- und Statistikseite sind ohne Code erreichbar
- „Zeiten & Adresse“ ist außerhalb der Showzeiten aufgeklappt und während der Showzeiten eingeklappt, auf allen Bildschirmgrößen; ein manuelles Auf- oder Zuklappen bleibt erhalten

---

## [1.1.0] - 2026-11-10

### Added
- **Musik auf dem Besucher-Gerät (FalconBeat):** Erkennt das FPP-Plugin `fpp-plugin-FalconBeat` und zeigt bei laufender Show einen Lautsprecher-Button, der die Musik synchron im Browser abspielt (`falconbeat-audio.js`, Einrichtung siehe `deploy/README.md`)
- **Tagescode an der Pixel-Matrix:** täglich wechselnder Zugangscode, der im Leerlauf an einem FPP-Overlay-Modell angezeigt wird (`CODE_MATRIX_MODEL`, `code_matrix.py`); der feste `ACCESS_CODE` bleibt optional gültig
- Sperre nach 6 falschen Codes pro Anschluss für 10 Minuten
- Neue Einstellungen `FALCONBEAT_MODE`, `FALCONBEAT_SERVER_URL`, `FALCONBEAT_CLIENT_BASE`
- Docker Secrets: jede Variable kann als `<NAME>_FILE` gesetzt werden (z. B. `ACCESS_CODE_FILE`)
- `POST /api/access` prüft den Zugangscode serverseitig
- `/api/state` meldet `fppReachable` und `falconbeat.available`; die Oberfläche zeigt an, wenn FPP nicht erreichbar ist
- Umfassende Dokumentations-Überarbeitung mit strukturierter Gliederung
- Neue `ARCHITECTURE.md` mit technischer System-Dokumentation
- Neue `CONTRIBUTING.md` mit Richtlinien für Beiträge
- Neue `CHANGELOG.md` für Versions-Historie
- Detaillierte API-Dokumentation in README
- Erweiterte Deployment-Optionen (Docker Compose, Docker Run, Manual, Reverse Proxy, Systemd)
- FAQ-Sektion mit häufigen Problemen und Lösungen
- Vergleichstabelle für Benachrichtigungsmethoden

- Zeitplan der automatischen Shows ist konfigurierbar (`FPP_SHOW_SCHEDULE` / `showSchedule`)
- Optionale Aufbewahrungsfrist für Statistiken (`STATISTICS_RETENTION_DAYS`)
- Docker-`HEALTHCHECK` auf `/health`
- Barrierefreiheit: Live-Regionen für Status und Hinweise, sichtbarer Tastaturfokus, `prefers-reduced-motion`
- `app.js` mit gemeinsamen Helfern für alle Seiten (ersetzt duplizierten Code)

- „Jetzt läuft“-Karte oben auf der Startseite mit Liedtitel, Restzeit und Musik-Knopf; gesperrte Knöpfe werden klein
- Knöpfe mit Symbolen und klarer Rangfolge; „Spenden“ als dezenter Knopf am Ende
- Eigene Wünsche sind in der Warteschlange markiert, bereits gewünschte Lieder in der Liste gesperrt
- Grenzen für Wünsche: `MAX_WISHES_PER_DEVICE` (Standard 2) und `MAX_QUEUE_LENGTH` (Standard 10)
- Titel ohne Note fallen auf den Sequenznamen ohne Dateiendung zurück

- Geschätzte Wartezeit je Wunsch, Countdown nennt Showart und Uhrzeit, „Wird gestartet …“ als Rückmeldung
- Kopfbereich auf dem Handy kürzer: Zeiten und Adresse aufklappbar
- Seitentitel aus `SITE_NAME`, Symbol, Farbe der Browserleiste, Link-Vorschau (`SITE_DESCRIPTION`, optional `SITE_IMAGE_URL`)

- `docker-compose.yml` lädt die Einstellungen aus `.env` und nutzt das fertige Image; neue `docker-stack.yml` für Docker Swarm mit allen Variablen, Secrets und Traefik-Labels

### Security
- Sicherheits-Header (Content-Security-Policy ohne Inline-Skripte, kein Einbetten in fremde Seiten, `nosniff`, Referrer-Policy); Seiten-Skripte liegen dafür in `static/js/`
- Schriften, Symbole und Chart.js werden selbst ausgeliefert (`static/`); Besucher bauen keine Verbindung mehr zu Google Fonts oder CDNs auf
- Die App lieferte ihr gesamtes Verzeichnis statisch aus (`/app.py`, `/config/config.json`, `/data/statistics.json`); jetzt sind nur noch die vorgesehenen Dateien erreichbar
- Der Zugangscode steht nicht mehr im Klartext in `config.js`
- Liedwünsche akzeptieren nur noch Titel aus der Wunsch-Playlist; Sequenz- und Mediennamen kommen ausschließlich von FPP
- Statistikseite gibt gespeicherte Titel als Text statt als HTML aus (Stored XSS)
- Fehlermeldungen der API enthalten keine internen FPP-Adressen mehr

### Changed
- paho-mqtt 2.1.0 → 2.2.0
- Neue Screenshots der aktuellen Oberfläche unter `docs/screenshots/` (sieben Ansichten); die alten Bilder im Hauptverzeichnis entfallen
- Countdown nennt bei Shows an einem anderen Tag das Datum und zeigt ab zwei Tagen „in N Tagen“ statt einer dreistelligen Stundenzahl; außerhalb der Showzeiten heißt der Status „Gerade keine Wiedergabe.“ statt „Bereit“; lange Titel in der Warteschlange werden auf dem Handy nicht mehr vom Abzeichen überdeckt
- Aufgeräumt: nicht verwendeter Screenshot, tote CSS-Regeln und Dependabot-Einträge für npm und Composer (das Projekt nutzt beides nicht) entfernt; CI prüft auch `code_matrix.py`
- Dokumentation auf den aktuellen Stand gebracht: README neu gegliedert (Konfiguration mit `config.json`-Schlüsseln, Zugangsschutz, FalconBeat, API), ARCHITECTURE.md neu geschrieben, CONTRIBUTING.md und NOTIFICATIONS.md angepasst
- `.env.example`: `FPP_PLAYLIST_IDLE` durch die tatsächlich gelesene Variable `FPP_BACKGROUND_EFFECT` ersetzt
- Liedwünsche sind ein Panel auf der Hauptseite (`/requests` leitet um), damit die Musik weiterläuft
- gunicorn läuft mit einem Worker und 8 Threads (der Zustand liegt im Prozessspeicher, mehrere Worker würden Warteschlange und Scheduler vervielfachen)
- `/api/state` enthält die FPP-Rohantwort nicht mehr
- Status wird schneller aktualisiert: Server und Browser fragen bei laufender Show häufiger ab, direkt nach einer Aktion wird sofort nachgefragt; im Hintergrund-Tab pausiert die Abfrage
- Chart.js wird mit Integritätsprüfung (SRI) geladen
- `config.template.js` entfernt (wurde nicht verwendet, `config.js` erzeugt der Entrypoint)
- Vollständige Umstrukturierung der README.md mit klarer Gliederung
- Verbesserte NOTIFICATIONS.md mit Schritt-für-Schritt-Anleitungen
- Übersichtlichere Darstellung aller Features und Konfigurationsoptionen

---

## [1.0.0] - 2025-12-08

🎉 **Major Release** - Statistiken, Benachrichtigungen und verbesserte Stabilität

### Added
- **Statistik-Seite** (`statistics.html`)
  - Vollständige Erfassung von Show-Starts und Liedwünschen
  - Interaktive Charts mit Chart.js
  - Top-5-Listen (beliebteste Shows und Songs)
  - Zeitverlauf-Diagramme (nach Stunden, Tagen, Wochen)
  - Persistente Speicherung in `statistics.json`
  - Atomare Schreibvorgänge gegen Datenkorruption
- **Benachrichtigungssystem**
  - Multi-Channel-Support: MQTT, ntfy.sh, Home Assistant, Webhooks
  - Benachrichtigungen bei Show-Start und Liedwunsch
  - Detaillierte NOTIFICATIONS.md Dokumentation
  - Preview-Modus überspringt Benachrichtigungen
- **Geplante-Show-Banner**
  - Prominente Anzeige wenn geplante Show läuft
  - "Wünsche pausiert" Hinweis
- **Docker-Verbesserungen**
  - Volume-Unterstützung für persistente Statistiken
  - `docker-compose.yml` mit Volume-Mount
  - Verbessertes `docker-entrypoint.sh`
  - `statistics.html` im Docker-Image enthalten

### Changed
- ntfy.sh-Integration überarbeitet
  - UTF-8 Encoding korrekt
  - Header-basierte API-Nutzung (statt JSON-Body)
  - Stabilere Fehlerbehandlung
- UI-Verbesserungen
  - Übersichtlichere Banner-Logik
  - Footer-Link zur Statistikseite
  - Redundante Hinweise entfernt
- Konfiguration
  - `.env.example` aktualisiert mit neuen Parametern
  - `config.template.js` erweitert

### Fixed
- ntfy.sh Encoding-Probleme
- Doppelte Quiet-Hours-Hinweise
- Statistik-Daten Korruptionsgefahr durch atomare Writes

### Breaking Changes
- **Statistik-Persistenz**: Bei Docker-Betrieb Volume für `data/` anlegen
- **Benachrichtigungen**: ntfy.sh API-Verwendung geändert (Header statt JSON)
- **Preview-Modus**: Benachrichtigungen werden übersprungen
- **Konfiguration**: Neue Umgebungsvariablen prüfen und übernehmen

---

## [0.9.8] - 2025-12-07

### Added
- Benachrichtigungssystem (Initial-Version)
- Statistik-Tracking für Benutzer-Interaktionen
- Docker-Support für Statistiken

### Changed
- Diagnostische Hinweise aufgeräumt
- Hinweistexte in Banner verschoben

---

## [0.9.6] - 2025-12-06

### Added
- Toast-Benachrichtigungen für Benutzeraktionen
- `SCHEDULED_SHOWS_ENABLED` Toggle
- Duplicate-Detection für Liedwünsche

### Changed
- Verbesserte Sichtbarkeit von Toast-Benachrichtigungen
- Scrolling in Liedwunsch-Liste optimiert

---

## [0.9.5] - 2025-11-27

### Added
- Buy Me a Coffee Button auf Spendenseite
- `BUYMEACOFFEE_USERNAME` Umgebungsvariable

### Changed
- Spendenseite Layout optimiert

---

## [0.9.4] - 2025-11-26

### Added
- Automatische Button-Deaktivierung außerhalb der Show-Zeiten
- Konfigurierbare Button-Texte (`BUTTON_PLAYLIST_1`, `BUTTON_PLAYLIST_2`)
- Show-Zeitraum Konfiguration (`FPP_SHOW_START_DATE`, `FPP_SHOW_END_DATE`)
- Tägliche Show-Zeiten (`FPP_SHOW_START_TIME`, `FPP_SHOW_END_TIME`)

### Changed
- Playlist-Namen über Umgebungsvariablen konfigurierbar
- Verbesserte Hinweise für deaktivierte Buttons

---

## [0.9.3] - 2025-11-26

### Added
- Social-Media-Footer mit Font Awesome Icons
- Konfigurierbare Social-Media-Links via `.env`
  - Facebook, Instagram, TikTok, WhatsApp, YouTube, Website, Email

### Changed
- Footer-Design verbessert

---

## [0.9] - 2025-11-19

🎊 **Erster öffentlicher Release**

### Added
- **Kern-Funktionalität**
  - Zwei konfigurierbare Playlist-Buttons
  - Liedwunsch-System mit Queue-Verwaltung
  - Serverseitige Queue-Verwaltung
  - Automatische Show-Planung
  - Background-Effekt nach letztem Wunsch
  - Countdown zur nächsten Show
- **Zugangscode-Schutz**
  - Optionaler Zugangscode für UI-Zugriff
  - Code-Prüfung auf allen Control-APIs
  - Konfigurierbar via `ACCESS_CODE` Umgebungsvariable
- **Spendenseite**
  - PayPal Pool Integration
  - Konfigurierbare Texte und Kampagnenname
  - Separate Seite mit "Zurück"-Button
- **FPP-API-Integration**
  - Status-Polling (Scheduler, Player)
  - Playlist-Verwaltung (Start, Stop)
  - Song-Details aus Playlists
  - Effekte und Ausgaben steuern
  - Kompatibilität mit älteren FPP-Versionen (Command-API Fallback)
- **UI/UX**
  - Responsive Mobile-First Design
  - Festliches Weihnachts-Theme
    - Schneeflocken-Animation
    - Weihnachtsbaum-Deko
    - Sterne und Ornamente
  - Button-Locking während Playback
  - Scrollbare Layouts
  - Status-Anzeige mit Live-Updates
- **Zeitsteuerung**
  - Scheduling-Window (Start/End-Date, Start/End-Time)
  - Automatische Button-Deaktivierung außerhalb Zeitfenster
  - Quiet-Hours-Hinweis
- **Konfiguration**
  - Umfangreiche `.env` Konfiguration
  - `config.template.js` für Frontend-Config
  - `docker-entrypoint.sh` für Config-Generierung
- **Docker**
  - Dockerfile für Containerisierung
  - docker-compose.yml für einfaches Deployment
  - Gunicorn WSGI Server (4 Worker)
  - Python 3.11 Slim-Image
- **Dokumentation**
  - Ausführliche README.md
  - `.env.example` mit Beispielwerten
  - Screenshots aller Hauptseiten

### Changed
- Migrated from old project structure to fpp-web-control
- UI-Verbesserungen über mehrere Iterationen
  - Button-Styling
  - Layout-Anpassungen
  - Scroll-Verhalten
  - Festive-Overlay Optimierungen

### Fixed
- Config-Generation für valides JSON
- Wishlist-Parsing aus FPP mainPlaylist
- Zeitmanagement mit Standard-time-Modul
- Thread-Safety mit RLock
- Doppelte Quiet-Hours-Hinweise
- Layout-Alignment für korrektes Scrolling

---

## Versions-Schema

Dieses Projekt verwendet [Semantic Versioning](https://semver.org/lang/de/):

- **MAJOR** (1.x.x): Breaking Changes, größere Architektur-Änderungen
- **MINOR** (x.1.x): Neue Features, abwärtskompatibel
- **PATCH** (x.x.1): Bugfixes, kleine Verbesserungen

### Release-Tags

- Stabile Releases: `1.0.0`, `1.1.0`, etc.
- Pre-Releases: `0.9`, `0.9.3`, etc.

---

## Migration & Upgrade-Hinweise

### Von 0.9.x zu 1.0.0

**Wichtige Änderungen:**

1. **Statistiken (Breaking)**
   - Neu: `data/statistics.json` wird erstellt
   - Docker: Volume für `/app/data` empfohlen
     ```yaml
     volumes:
       - ./data:/app/data
     ```
   - Backup bestehender Daten vor Upgrade

2. **Benachrichtigungen (Breaking)**
   - ntfy.sh API geändert: Header statt JSON
   - Neue Umgebungsvariablen prüfen:
     - `NOTIFY_ENABLED`
     - `NOTIFY_NTFY_ENABLED`
     - `NOTIFY_MQTT_ENABLED`
     - etc.
   - Preview-Modus überspringt Benachrichtigungen

3. **Konfiguration**
   - `.env.example` kopieren und anpassen
   - Neue Variablen hinzugefügt (siehe `.env.example`)

4. **Docker**
   - `docker-compose.yml` aktualisiert
   - Volume-Mount für Statistiken hinzufügen
   - Container neu bauen:
     ```bash
     docker compose down
     docker compose build --no-cache
     docker compose up -d
     ```

**Empfohlener Upgrade-Prozess:**

```bash
# 1. Backup
cp data/statistics.json data/statistics.json.backup  # falls vorhanden
cp .env .env.backup

# 2. Code aktualisieren
git pull
git checkout 1.0.0

# 3. Konfiguration prüfen
diff .env.backup .env.example
# Neue Variablen aus .env.example in .env übernehmen

# 4. Docker neu bauen
docker compose down
docker compose build --no-cache
docker compose up -d

# 5. Testen
# - UI öffnen und prüfen
# - Statistik-Seite testen
# - Benachrichtigungen testen
# - Show-Start testen
# - Liedwunsch testen
```

---

## Support & Feedback

- **Issues**: [GitHub Issues](https://github.com/TimUx/fpp-web-control/issues)
- **Discussions**: [GitHub Discussions](https://github.com/TimUx/fpp-web-control/discussions)
- **Pull Requests**: Siehe [CONTRIBUTING.md](CONTRIBUTING.md)

---

[Unreleased]: https://github.com/TimUx/fpp-web-control/compare/v1.6.0...HEAD
[1.6.0]: https://github.com/TimUx/fpp-web-control/compare/v1.5.1...v1.6.0
[1.5.1]: https://github.com/TimUx/fpp-web-control/compare/v1.5.0...v1.5.1
[1.5.0]: https://github.com/TimUx/fpp-web-control/compare/v1.4.2...v1.5.0
[1.4.2]: https://github.com/TimUx/fpp-web-control/compare/v1.4.1...v1.4.2
[1.4.1]: https://github.com/TimUx/fpp-web-control/compare/v1.4.0...v1.4.1
[1.4.0]: https://github.com/TimUx/fpp-web-control/compare/v1.3.0...v1.4.0
[1.3.0]: https://github.com/TimUx/fpp-web-control/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/TimUx/fpp-web-control/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/TimUx/fpp-web-control/compare/v1.0.4...v1.1.0
[1.0.0]: https://github.com/TimUx/fpp-web-control/releases/tag/1.0.0
[0.9.8]: https://github.com/TimUx/fpp-web-control/releases/tag/0.9.8
[0.9.6]: https://github.com/TimUx/fpp-web-control/releases/tag/0.9.6
[0.9.5]: https://github.com/TimUx/fpp-web-control/releases/tag/0.9.5
[0.9.4]: https://github.com/TimUx/fpp-web-control/releases/tag/0.9.4
[0.9.3]: https://github.com/TimUx/fpp-web-control/releases/tag/0.9.3
[0.9]: https://github.com/TimUx/fpp-web-control/releases/tag/0.9
