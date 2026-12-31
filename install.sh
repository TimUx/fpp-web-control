#!/usr/bin/env bash
# FPP Web Control - guided installer and admin tool in one file.
#
#   curl -fsSL https://raw.githubusercontent.com/TimUx/fpp-web-control/main/install.sh | sudo bash
#
# The first run installs the app (Docker or systemd, step by step) and puts
# this script at /usr/local/bin/fpp-control. From then on `sudo fpp-control`
# opens the admin menu; `fpp-control help` lists the direct commands.
#
# Everything is a function and main() is called in the very last line, so an
# interrupted download never runs half a script.

set -uo pipefail

REPO="TimUx/fpp-web-control"
IMAGE="ghcr.io/timux/fpp-web-control"
SCRIPT_URL="${FPP_CONTROL_SCRIPT_URL:-https://raw.githubusercontent.com/$REPO/main/install.sh}"
SCRIPT_MARKER="FPP Web Control - guided installer and admin tool"
TOOL="/usr/local/bin/fpp-control"
STATE_FILE="/etc/fpp-control.conf"
UNIT_NAME="fpp-control"
UNIT_FILE="/etc/systemd/system/$UNIT_NAME.service"
SERVICE_USER="fppcontrol"
PROJECT="fppwebcontrol"
KEEP_BACKUPS=10

UI="de"              # language of this tool: de / en
ANS=""               # answer of the last question
ERR=""               # message of the last failed validation
ASSUME_YES=0
CFG_DIRTY=0
declare -A CFG=()    # app settings (.env); a missing key means "default"
declare -A ST=()     # how it is installed (STATE_FILE)

# ───────────────────────────── output ─────────────────────────────

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  C_B=$'\e[1m' C_D=$'\e[2m' C_R=$'\e[31m' C_G=$'\e[32m' C_Y=$'\e[33m' C_C=$'\e[36m' C_0=$'\e[0m'
else
  C_B="" C_D="" C_R="" C_G="" C_Y="" C_C="" C_0=""
fi

# L "deutsch" "english": the text in the language of the tool
L() { if [[ $UI == de ]]; then printf '%s' "$1"; else printf '%s' "$2"; fi; }
say() { printf '%s\n' "$(L "$1" "${2-$1}")"; }
hint() { printf '%s%s%s\n' "$C_D" "$(L "$1" "${2-$1}")" "$C_0"; }
ok() { printf '%s✔%s %s\n' "$C_G" "$C_0" "$(L "$1" "${2-$1}")"; }
warn() { printf '%s!%s %s\n' "$C_Y" "$C_0" "$(L "$1" "${2-$1}")"; }
err() { printf '%s✘%s %s\n' "$C_R" "$C_0" "$(L "$1" "${2-$1}")" >&2; }
die() { err "$@"; exit 1; }
title() { printf '\n%s%s── %s ──%s\n\n' "$C_B" "$C_C" "$(L "$1" "${2-$1}")" "$C_0"; }
# row WIDTH "left" "right": printf's own padding counts bytes, not characters
row() { printf '%s%*s %s\n' "$2" "$(($1 > ${#2} ? $1 - ${#2} : 0))" "" "$3"; }
have() { command -v "$1" >/dev/null 2>&1; }

# ───────────────────────────── questions ─────────────────────────────

# Reads one line into ANS (raw). End of input ends the script.
read_line() {
  local prompt=$1 opts=(-r)
  [[ -t 0 ]] && opts+=(-e)
  if ! IFS= read "${opts[@]}" -p "$prompt" ANS; then
    printf '\n'
    die "Keine Eingabe möglich. Bitte in einem Terminal starten." "No input available. Please run this in a terminal."
  fi
  ANS="${ANS#"${ANS%%[![:space:]]*}"}"
  ANS="${ANS%"${ANS##*[![:space:]]}"}"
}

# ask "Frage" "question" default: Enter takes the default, "-" empties it
ask() {
  local q def=${3-}
  q=$(L "$1" "$2")
  printf '%s%s%s\n' "$C_B" "$q" "$C_0"
  read_line "  ${def:+[$def] }> "
  case $ANS in
    "") ANS=$def ;;
    -) ANS="" ;;
  esac
}

# yesno "Frage" "question" j|n: returns 0 for yes
yesno() {
  local q def=$3 opts
  ((ASSUME_YES)) && return 0
  q=$(L "$1" "$2")
  if [[ $def == j ]]; then opts=$(L "J/n" "Y/n"); else opts=$(L "j/N" "y/N"); fi
  while :; do
    printf '%s%s%s\n' "$C_B" "$q" "$C_0"
    read_line "  [$opts] > "
    case ${ANS,,} in
      "") [[ $def == j ]]; return ;;
      j | ja | y | yes) return 0 ;;
      n | nein | no) return 1 ;;
    esac
    warn "Bitte j oder n eingeben." "Please enter y or n."
  done
}

# choose "Frage" "question" default option...: ANS = number of the option
choose() {
  local q def=$3 i
  q=$(L "$1" "$2")
  shift 3
  printf '%s%s%s\n' "$C_B" "$q" "$C_0"
  for ((i = 1; i <= $#; i++)); do printf '  %s%d)%s %s\n' "$C_C" "$i" "$C_0" "${!i}"; done
  while :; do
    read_line "  [$def] > "
    [[ -z $ANS ]] && ANS=$def
    [[ $ANS =~ ^[0-9]+$ ]] && ((10#$ANS >= 1 && 10#$ANS <= $#)) && { ANS=$((10#$ANS)); return; }
    warn "Bitte eine Zahl von 1 bis $# eingeben." "Please enter a number from 1 to $#."
  done
}

# pick "Frage" "question" default item...: a list entry by number, or free text
pick() {
  local q def=$3 i
  q=$(L "$1" "$2")
  shift 3
  printf '%s%s%s\n' "$C_B" "$q" "$C_0"
  for ((i = 1; i <= $#; i++)); do printf '  %s%d)%s %s\n' "$C_C" "$i" "$C_0" "${!i}"; done
  (($#)) && hint "  Nummer oder Name eingeben." "  Enter a number or a name."
  read_line "  ${def:+[$def] }> "
  case $ANS in
    "") ANS=$def ;;
    -) ANS="" ;;
    *) [[ $ANS =~ ^[0-9]{1,4}$ ]] && ((10#$ANS >= 1 && 10#$ANS <= $#)) && ANS=${*:10#$ANS:1} ;;
  esac
}

pause() { printf '\n'; read_line "$(L "Weiter mit Enter " "Press Enter to continue ")"; }

# ───────────────────────────── .env files ─────────────────────────────

# Scans a quoted value; $1 = quote, $2 = text after it. Appends to SCANNED,
# returns 0 when the closing quote was found.
SCANNED=""
scan_quoted() {
  local q=$1 s=$2 i c n
  for ((i = 0; i < ${#s}; i++)); do
    c=${s:i:1}
    if [[ $c == "\\" ]]; then
      n=${s:i+1:1}
      if [[ $q == "'" ]]; then
        if [[ $n == "'" ]]; then SCANNED+="'"; i=$((i + 1)); else SCANNED+="\\"; fi
      else
        case $n in
          n) SCANNED+=$'\n' ;;
          r) SCANNED+=$'\r' ;;
          t) SCANNED+=$'\t' ;;
          "\\" | '"' | '$') SCANNED+=$n ;;
          *) SCANNED+="\\$n" ;;
        esac
        i=$((i + 1))
      fi
    elif [[ $c == "$q" ]]; then
      return 0
    else
      SCANNED+=$c
    fi
  done
  return 1
}

# parse_env FILE ARRAY: same rules as Docker Compose (quotes, \n, comments)
parse_env() {
  local file=$1 line key val
  local -n _out=$2
  [[ -r $file ]] || return 0
  while IFS= read -r line || [[ -n $line ]]; do
    line=${line%$'\r'}
    [[ $line =~ ^[[:space:]]*(export[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*)[[:space:]]*=[[:space:]]*(.*)$ ]] || continue
    key=${BASH_REMATCH[2]} val=${BASH_REMATCH[3]}
    case $val in
      \'* | \"*)
        SCANNED=""
        local q=${val:0:1}
        val=${val:1}
        while ! scan_quoted "$q" "$val"; do
          IFS= read -r val || break
          SCANNED+=$'\n'
        done
        val=$SCANNED
        ;;
      \#*) val="" ;;
      *)
        val=${val%%[[:space:]]#*}
        val="${val%"${val##*[![:space:]]}"}"
        ;;
    esac
    _out[$key]=$val
  done <"$file"
}

# A value as Docker Compose, our launcher and parse_env all read it back
env_quote() {
  local v=$1
  if [[ $v != *[\'\\$'\n']* ]]; then
    printf "'%s'" "$v"
    return
  fi
  v=${v//\\/\\\\}
  v=${v//\"/\\\"}
  v=${v//\$/\\\$}
  v=${v//$'\n'/\\n}
  printf '"%s"' "$v"
}

# env_write FILE KEY [VALUE]: changes one line and keeps the rest of the file.
# Without VALUE the line becomes a comment, so the default applies.
env_write() {
  local file=$1 key=$2 new line active=0 done_=0 val tmp
  if (($# > 2)); then new="$key=$(env_quote "$3")"; else new="#$key=$(env_quote "${K_DEF[$key]:-}")"; fi
  grep -qE "^[[:space:]]*(export[[:space:]]+)?${key}[[:space:]]*=" "$file" && active=1
  tmp=$(mktemp) || return 1
  while IFS= read -r line || [[ -n $line ]]; do
    if [[ $line =~ ^[[:space:]]*(export[[:space:]]+)?${key}[[:space:]]*=[[:space:]]*(.*)$ ]]; then
      val=${BASH_REMATCH[2]}
      if [[ $val == [\'\"]* ]]; then # skip the further lines of a multi-line value
        local q=${val:0:1}
        val=${val:1}
        while ! scan_quoted "$q" "$val"; do IFS= read -r val || break; done
      fi
      ((done_)) || printf '%s\n' "$new"
      done_=1
    elif ((!active && !done_)) && [[ $line =~ ^#[[:space:]]?$key= ]]; then
      printf '%s\n' "$new"
      done_=1
    else
      printf '%s\n' "$line"
    fi
  done <"$file" >"$tmp"
  ((done_)) || (($# < 3)) || printf '%s\n' "$new" >>"$tmp"
  cat "$tmp" >"$file"
  rm -f "$tmp"
}

# ───────────────────────────── the app's settings ─────────────────────────────

KEYS=()
GROUPS_=()
declare -A K_GROUP K_TYPE K_JSON K_DEF K_LABEL K_HELP G_LABEL

G() { GROUPS_+=("$1"); G_LABEL[$1]=$(L "$2" "$3"); }
# S group KEY type config.json-key default "label de" "label en" ["help de" "help en"]
S() {
  KEYS+=("$2")
  K_GROUP[$2]=$1 K_TYPE[$2]=$3 K_JSON[$2]=$4 K_DEF[$2]=$5
  K_LABEL[$2]=$(L "$6" "$7")
  K_HELP[$2]=$(L "${8-}" "${9-}")
}

define_settings() {
  KEYS=() GROUPS_=()

  G site "Seite (Name, Texte, Sprache)" "Page (name, texts, language)"
  S site SITE_NAME text siteName "" "Name der Lichtershow" "Name of the light show" \
    "Überschrift und Tab-Titel." "Heading and tab title."
  S site SITE_SUBTITLE multi siteSubtitle "" "Untertitel (Zeiten, Adresse)" "Subtitle (times, address)" \
    'Steht unter der Überschrift. Neue Zeile mit \n.' 'Shown below the heading. \n starts a new line.'
  S site SITE_DESCRIPTION text siteDescription "" "Kurzbeschreibung" "Short description" \
    "Für Suchmaschinen und Link-Vorschauen (WhatsApp usw.)." "For search engines and link previews (WhatsApp etc.)."
  S site SITE_IMAGE_URL url siteImageUrl "" "Vorschaubild (URL)" "Preview picture (URL)" \
    "Vollständige Adresse eines Bilds für geteilte Links, etwa 1200x630." "Full address of a picture for shared links, about 1200x630."
  S site APP_LANGUAGE enum:auto,de,en language auto "Sprache der Seiten" "Language of the pages" \
    "auto = Browsersprache des Besuchers mit Umschalter." "auto = the visitor's browser language, with a switch."
  S site APP_DEFAULT_LANGUAGE enum:de,en defaultLanguage en "Ersatzsprache" "Fallback language" \
    "Für andere Browsersprachen und für Benachrichtigungen an dich." "For other browser languages and for notifications to you."
  S site TZ tz "" UTC "Zeitzone" "Time zone" \
    "Danach richten sich alle Showzeiten, z. B. Europe/Berlin." "All show times follow it, e.g. Europe/Berlin."
  S site PREVIEW_MODE bool previewMode false "Vorschau ohne FPP" "Preview without FPP" \
    "Zeigt Beispieldaten und steuert keinen FPP." "Shows sample data and controls no FPP."

  G fpp "Falcon Player, Shows und Playlists" "Falcon Player, shows and playlists"
  S fpp FPP_BASE_URL url fppBaseUrl http://fpp.local "Adresse des FPP" "Address of the FPP" \
    "Am besten die feste IP-Adresse, z. B. http://192.168.1.100" "Best use its fixed IP address, e.g. http://192.168.1.100"
  S fpp FPP_FALLBACK_URLS urls fppFallbackUrls "" "Weitere Adressen desselben FPP" "Further addresses of the same FPP" \
    "Zum Beispiel seine WLAN-Adresse, durch Komma getrennt." "For example its WiFi address, separated by commas."
  S fpp FPP_SHOWS shows shows "" "Show-Knöpfe" "Show buttons" \
    "PLAYLIST=BESCHRIFTUNG, mit | getrennt, z. B. Show=Show starten|Kids=Kids-Show starten" \
    "PLAYLIST=LABEL, separated by |, e.g. Show=Start the show|Kids=Kids' show"
  S fpp FPP_PLAYLIST_REQUESTS playlist playlistRequests "all songs" "Playlist mit den Wunschliedern" "Playlist with the songs to request"
  S fpp FPP_BACKGROUND_EFFECT effect backgroundEffect background "Hintergrund-Effekt" "Background effect" \
    "FPP-Effekt, der läuft, wenn nichts spielt (leer = keiner)." "FPP effect that runs while nothing plays (empty = none)."
  S fpp FPP_SHOW_VOLUME volume showVolume "" "Lautstärke während Shows" "Volume during shows" \
    "Eine Zahl (80) oder Zeiträume: 16:00-18:00=90,18:00-21:00=60. Leer = nicht ändern." \
    "A number (80) or periods: 16:00-18:00=90,18:00-21:00=60. Empty = leave it alone."
  S fpp FPP_IDLE_VOLUME percent idleVolume "" "Lautstärke, wenn nichts läuft" "Volume while nothing plays" \
    "0 bis 100, leer = nicht ändern." "0 to 100, empty = leave it alone."
  S fpp FPP_POLL_INTERVAL_MS int:1000:600000 fppPollIntervalMs 15000 "Abfrage des FPP (ms)" "Polling of the FPP (ms)"
  S fpp CLIENT_STATUS_POLL_MS int:1000:600000 clientStatusPollMs 10000 "Abfrage durch den Browser (ms)" "Polling by the browser (ms)"

  G times "Saison, Showzeiten und Zeitplan" "Season, show times and schedule"
  S times FPP_SHOW_START_DATE date showStartDate "" "Erster Tag der Saison" "First day of the season" "JJJJ-MM-TT, leer = kein Limit." "YYYY-MM-DD, empty = no limit."
  S times FPP_SHOW_END_DATE date showEndDate "" "Letzter Tag der Saison" "Last day of the season" "JJJJ-MM-TT, leer = kein Limit." "YYYY-MM-DD, empty = no limit."
  S times FPP_SHOW_START_TIME time showStartTime 16:30 "Tägliche Startzeit" "Daily start time"
  S times FPP_SHOW_END_TIME time showEndTime 22:00 "Tägliche Endzeit" "Daily end time" \
    "Danach können Besucher nichts mehr starten." "After that visitors cannot start anything."
  S times FPP_SHOW_END_CHECK bool showEndCheck true "Nichts über das Ende hinaus starten" "Start nothing that runs past the end"
  S times FPP_SHOW_END_TOLERANCE_MINUTES int:0:600 showEndToleranceMinutes 5 "Puffer am Ende (Minuten)" "Tolerance at the end (minutes)"
  S times SCHEDULED_SHOWS_ENABLED bool scheduledShowsEnabled true "Automatische Shows nach Zeitplan" "Automatic shows by schedule"
  S times FPP_SHOW_SCHEDULE schedule showSchedule "17:00=playlist2,18:00=playlist1,19:00=playlist1,20:00=playlist1,21:00=playlist1" "Zeitplan" "Schedule" \
    "UHRZEIT=PLAYLIST, durch Komma getrennt. playlist1 = erster Show-Knopf, playlist2 = zweiter usw." \
    "TIME=PLAYLIST, separated by commas. playlist1 = first show button, playlist2 = second etc."

  G access "Zugangsschutz" "Access protection"
  S access ACCESS_CODE secret accessCode "" "Fester Zugangscode" "Fixed access code" "Leer = kein fester Code." "Empty = no fixed code."
  S access TRUSTED_PROXIES text trustedProxies private "Vertrauenswürdige Reverse Proxys" "Trusted reverse proxies" \
    "Deren X-Forwarded-For zählt: private = private Netze, Adressen/Netze mit Komma, none = kein Proxy." "Their X-Forwarded-For counts: private = private networks, addresses/networks with commas, none = no proxy."
  S access CODE_MATRIX_MODEL model codeMatrixModel "" "Matrix für den Tagescode" "Matrix for the daily code" \
    "Name des Pixel-Overlay-Modells im FPP, leer = aus." "Name of the pixel overlay model in FPP, empty = off."
  S access CODE_MATRIX_DIGITS int:2:6 codeMatrixDigits 3 "Ziffern des Tagescodes" "Digits of the daily code"
  S access CODE_MATRIX_COLOR color codeMatrixColor "#FFFFFF" "Farbe der Ziffern" "Colour of the digits"
  S access CODE_MATRIX_STRINGS optint codeMatrixStrings "" "Matrix: Anzahl Strings" "Matrix: number of strings" \
    "Nur nötig, wenn der FPP die Matrix anders beschreibt, als sie gebaut ist." "Only needed if FPP describes the matrix differently from how it is built."
  S access CODE_MATRIX_STRANDS_PER_STRING optint codeMatrixStrandsPerString "" "Matrix: Stränge pro String" "Matrix: strands per string"
  S access CODE_MATRIX_ORIENTATION optenum:V,H codeMatrixOrientation "" "Matrix: Ausrichtung" "Matrix: orientation" "V = senkrecht, H = waagerecht." "V = vertical, H = horizontal."
  S access CODE_MATRIX_START_CORNER optenum:TL,TR,BL,BR codeMatrixStartCorner "" "Matrix: Startecke" "Matrix: start corner" \
    "TL/TR = oben links/rechts, BL/BR = unten links/rechts." "TL/TR = top left/right, BL/BR = bottom left/right."
  S access CODE_SECRET secret codeSecret "" "Geheimnis für den Tagescode" "Secret for the daily code" \
    "Leer = wird automatisch erzeugt." "Empty = generated automatically."
  S access ACCESS_HINT text accessHint "" "Eigener Hinweistext zum Code" "Own hint text for the code"

  G wishes "Liedwünsche und Statistik" "Song requests and statistics"
  S wishes MAX_WISHES_PER_DEVICE int:0:1000 maxWishesPerDevice 2 "Wünsche pro Gerät" "Requests per device" "0 = unbegrenzt." "0 = unlimited."
  S wishes MAX_QUEUE_LENGTH int:0:1000 maxQueueLength 10 "Länge der Warteschlange" "Length of the queue" "0 = unbegrenzt." "0 = unlimited."
  S wishes GENRE_DETECTION enum:auto,tags,off genreDetection auto "Genre-Filter" "Genre filter" \
    "auto = auch online erkennen, tags = ohne Internet, off = kein Filter." "auto = also look online, tags = no internet, off = no filter."
  S wishes ACOUSTID_API_KEY secret acoustidApiKey "" "AcoustID-Schlüssel" "AcoustID key" \
    "Kostenlos unter acoustid.org/new-application; erkennt Lieder am Klang." "Free at acoustid.org/new-application; recognises songs by sound."
  S wishes FPP_WISH_LEAD_IN_SEQUENCE text wishLeadInSequence "" "Vorspann: Sequenz" "Lead-in: sequence" \
    "Kurze .fseq-Sequenz vor jedem Wunschlied, sinnvoll mit FalconBeat." "Short .fseq sequence before every request, useful with FalconBeat."
  S wishes FPP_WISH_LEAD_IN_MEDIA text wishLeadInMedia "" "Vorspann: Musikdatei" "Lead-in: music file"
  S wishes FPP_WISH_LEAD_IN_SECONDS int:0:60 wishLeadInSeconds 0 "Vorspann: Pause (Sekunden)" "Lead-in: pause (seconds)"
  S wishes FPP_WISH_TITLE_ON_MATRIX bool wishTitleOnMatrix false "Liedtitel an der Matrix zeigen" "Show the song title on the matrix"
  S wishes FPP_WISH_TITLE_COLOR optcolor wishTitleColor "" "Farbe des Liedtitels" "Colour of the song title" "Leer = wie die Ziffern." "Empty = same as the digits."
  S wishes FPP_WISH_TITLE_RENDERER enum:fpp,app wishTitleRenderer fpp "Laufschrift zeichnet" "Scrolling text drawn by" "app nur für ältere FPP." "app only for older FPP."
  S wishes FPP_WISH_TITLE_FONT text wishTitleFont "" "Schrift der Laufschrift" "Font of the scrolling text" "Leer = FreeSansBold." "Empty = FreeSansBold."
  S wishes STATISTICS_RETENTION_DAYS int:0:36500 statisticsRetentionDays 0 "Statistik aufheben (Tage)" "Keep statistics (days)" "0 = für immer." "0 = forever."

  G modes "Betriebsarten (Handbetrieb, Test, Veranstaltung)" "Modes (manual, test, event)"
  S modes CONTROL_TOKEN secret controlToken "" "Geheimnis für die Umschalt-Links" "Secret for the switch links" \
    "Leer = Links abgeschaltet. „neu“ erzeugt ein zufälliges." "Empty = links are off. \"new\" generates a random one."
  S modes TEST_MODE_MINUTES int:1:720 testModeMinutes 60 "Dauer des Testmodus (Minuten)" "Length of the test mode (minutes)"
  S modes FPP_EVENT_MUSIC_PLAYLIST playlist eventMusicPlaylist Musik "Musik-Playlist bei Veranstaltungen" "Music playlist for events"
  S modes EVENT_RANDOM_INTERVAL_MINUTES int:0:1440 eventRandomIntervalMinutes 15 "Zufallslieder alle … Minuten" "Random songs every … minutes" "0 = keine." "0 = none."
  S modes EVENT_RANDOM_COUNT range eventRandomCount 1-2 "Zufallslieder je Runde" "Random songs per round" "Zum Beispiel 2 oder 1-2." "For example 2 or 1-2."
  S modes FPP_EVENT_MUSIC_VOLUME percent eventMusicVolume "" "Lautstärke der Musik" "Volume of the music" "Leer = wie während Shows." "Empty = same as during shows."

  G audio "Musik am Handy (FalconBeat)" "Music on the phone (FalconBeat)"
  S audio FALCONBEAT_MODE enum:auto,on,off falconbeatMode auto "FalconBeat" "FalconBeat" \
    "auto = Knopf erscheint, wenn das FPP-Plugin aktiv ist." "auto = the button appears when the FPP plugin is active."
  S audio FALCONBEAT_SERVER_URL url falconbeatServerUrl "" "Adresse des FalconBeat-Servers" "Address of the FalconBeat server" \
    "Leer = Adresse aus dem FPP-Plugin." "Empty = address from the FPP plugin."
  S audio FALCONBEAT_CLIENT_BASE text falconbeatClientBase /falconbeat "Pfad für den Browser" "Path for the browser"

  G donate "Spenden" "Donations"
  S donate DONATION_POOL_ID text donationPoolId "" "PayPal-Pool" "PayPal pool" "Die ID oder der ganze Link zum Pool." "The ID or the whole link to the pool."
  S donate BUYMEACOFFEE_USERNAME text buyMeACoffeeUsername "" "Buy-me-a-Coffee-Nutzername" "Buy me a Coffee user name"
  S donate DONATION_CAMPAIGN_NAME text donationCampaignName "" "Name der Spendenaktion" "Name of the campaign"
  S donate DONATION_SUBTITLE text donationSubtitle "" "Untertitel der Spendenseite" "Subtitle of the donation page"
  S donate DONATION_TEXT text donationText "" "Text der Spendenseite" "Text of the donation page"

  G social "Kanäle im Fußbereich" "Channels in the footer"
  local s
  for s in Facebook Instagram TikTok WhatsApp YouTube; do
    S social "SOCIAL_${s^^}" url "social${s:0:1}$(tr '[:upper:]' '[:lower:]' <<<"${s:1}")" "" "$s (Link)" "$s (link)"
  done
  S social SOCIAL_WEBSITE url socialWebsite "" "Eigene Webseite (Link)" "Own website (link)"
  S social SOCIAL_EMAIL email socialEmail "" "E-Mail-Adresse" "Email address"

  G notify "Benachrichtigungen an dich" "Notifications to you"
  S notify NOTIFY_ENABLED bool notifyEnabled false "Benachrichtigungen" "Notifications" "Hauptschalter für alle Wege." "Main switch for all channels."
  S notify NOTIFY_NTFY_ENABLED bool notifyNtfyEnabled false "ntfy: an" "ntfy: on"
  S notify NOTIFY_NTFY_URL url notifyNtfyUrl https://ntfy.sh "ntfy: Server" "ntfy: server"
  S notify NOTIFY_NTFY_TOPIC topic notifyNtfyTopic "" "ntfy: Thema (Topic)" "ntfy: topic" \
    "Frei wählbar, aber schwer zu erraten: Wer es kennt, liest mit." "Choose freely but hard to guess: whoever knows it can read along."
  S notify NOTIFY_NTFY_TOKEN secret notifyNtfyToken "" "ntfy: Token" "ntfy: token" "Nur für geschützte Themen." "Only for protected topics."
  S notify NOTIFY_MQTT_ENABLED bool notifyMqttEnabled false "MQTT: an" "MQTT: on"
  S notify NOTIFY_MQTT_BROKER text notifyMqttBroker "" "MQTT: Broker" "MQTT: broker" "Name oder IP-Adresse." "Name or IP address."
  S notify NOTIFY_MQTT_PORT int:1:65535 notifyMqttPort 1883 "MQTT: Port" "MQTT: port"
  S notify NOTIFY_MQTT_USERNAME text notifyMqttUsername "" "MQTT: Benutzer" "MQTT: user"
  S notify NOTIFY_MQTT_PASSWORD secret notifyMqttPassword "" "MQTT: Passwort" "MQTT: password"
  S notify NOTIFY_MQTT_TOPIC text notifyMqttTopic fpp-control/notifications "MQTT: Topic" "MQTT: topic"
  S notify NOTIFY_MQTT_USE_TLS bool notifyMqttUseTls false "MQTT: TLS" "MQTT: TLS"
  S notify NOTIFY_HOMEASSISTANT_ENABLED bool notifyHomeassistantEnabled false "Home Assistant: an" "Home Assistant: on"
  S notify NOTIFY_HOMEASSISTANT_URL url notifyHomeassistantUrl "" "Home Assistant: Webhook-Adresse" "Home Assistant: webhook address" \
    "Zum Beispiel http://homeassistant.local:8123/api/webhook/ID" "For example http://homeassistant.local:8123/api/webhook/ID"
  S notify NOTIFY_HOMEASSISTANT_TOKEN secret notifyHomeassistantToken "" "Home Assistant: Token" "Home Assistant: token"
  S notify NOTIFY_WEBHOOK_ENABLED bool notifyWebhookEnabled false "Webhook: an" "Webhook: on"
  S notify NOTIFY_WEBHOOK_URL url notifyWebhookUrl "" "Webhook: Adresse" "Webhook: address"
  S notify NOTIFY_WEBHOOK_METHOD enum:POST,PUT,GET notifyWebhookMethod POST "Webhook: Methode" "Webhook: method"
  S notify NOTIFY_WEBHOOK_HEADERS json notifyWebhookHeaders "" "Webhook: Kopfzeilen" "Webhook: headers" \
    'Als JSON, z. B. {"Authorization": "Bearer TOKEN"}' 'As JSON, e.g. {"Authorization": "Bearer TOKEN"}'
}

# Types whose empty value means something; all others fall back to the default.
may_be_empty() {
  case ${K_TYPE[$1]} in
    int:* | bool | time | enum:* | color | range | tz) return 1 ;;
  esac
}

valid_time() {
  [[ $1 =~ ^([0-9]{1,2})([:.]([0-9]{2}))?$ ]] || return 1
  local h=$((10#${BASH_REMATCH[1]})) m=$((10#${BASH_REMATCH[3]:-0}))
  ((h < 24 && m < 60)) || return 1
  printf -v ANS '%02d:%02d' "$h" "$m"
}

# validate TYPE VALUE: ANS = cleaned value, or ERR and return 1
validate() {
  local type=$1 v=$2 part item out="" list
  ANS=$v ERR=""
  if [[ -z $v ]]; then
    case $type in
      int:* | bool | time | enum:* | color | range | tz)
        ERR=$(L "Hier wird ein Wert gebraucht." "A value is needed here.")
        return 1
        ;;
    esac
    return 0
  fi
  case $type in
    multi) ANS=${v//\\n/$'\n'} ;;
    bool)
      case ${v,,} in
        j | ja | y | yes | true | on | an | 1) ANS=true ;;
        n | nein | no | false | off | aus | 0) ANS=false ;;
        *) ERR=$(L "Bitte ja oder nein." "Please yes or no."); return 1 ;;
      esac
      ;;
    int:*)
      IFS=: read -r _ part item <<<"$type"
      if ! [[ $v =~ ^[0-9]{1,9}$ ]] || ((10#$v < part || 10#$v > item)); then
        ERR=$(L "Bitte eine Zahl von $part bis $item." "Please a number from $part to $item.")
        return 1
      fi
      ANS=$((10#$v))
      ;;
    optint) [[ $v =~ ^[0-9]{1,5}$ ]] || { ERR=$(L "Bitte eine Zahl." "Please a number."); return 1; } ;;
    percent)
      v=${v%\%}
      [[ $v =~ ^[0-9]{1,3}$ ]] && ((10#$v <= 100)) || { ERR=$(L "Bitte eine Zahl von 0 bis 100." "Please a number from 0 to 100."); return 1; }
      ANS=$((10#$v))
      ;;
    range)
      [[ $v =~ ^([0-9]{1,2})(-([0-9]{1,2}))?$ ]] || { ERR=$(L "Bitte z. B. 2 oder 1-2." "Please e.g. 2 or 1-2."); return 1; }
      part=${BASH_REMATCH[1]} item=${BASH_REMATCH[3]:-${BASH_REMATCH[1]}}
      ((10#$part >= 1 && 10#$item >= 10#$part && 10#$item <= 10)) || { ERR=$(L "Bitte 1 bis 10, z. B. 1-2." "Please 1 to 10, e.g. 1-2."); return 1; }
      ;;
    enum:* | optenum:*)
      list=${type#*:}
      IFS=, read -ra list <<<"$list"
      for item in "${list[@]}"; do [[ ${item,,} == "${v,,}" ]] && { ANS=$item; return 0; }; done
      ERR="$(L "Möglich sind" "Possible values"): ${list[*]}"
      return 1
      ;;
    time) valid_time "$v" || { ERR=$(L "Bitte eine Uhrzeit wie 16:30." "Please a time such as 16:30."); return 1; } ;;
    date)
      # also accept 01.12.2026
      [[ $v =~ ^([0-9]{1,2})\.([0-9]{1,2})\.([0-9]{4})$ ]] && v="${BASH_REMATCH[3]}-${BASH_REMATCH[2]}-${BASH_REMATCH[1]}"
      [[ $v =~ ^[0-9]{4}-[0-9]{1,2}-[0-9]{1,2}$ ]] && ANS=$(date -d "$v" +%F 2>/dev/null) ||
        { ERR=$(L "Bitte ein Datum wie 2026-12-01." "Please a date such as 2026-12-01."); return 1; }
      ;;
    url)
      [[ $v == *://* ]] || v="http://$v"
      [[ $v =~ ^https?://[^[:space:]/]+ ]] || { ERR=$(L "Bitte eine Adresse wie http://192.168.1.100" "Please an address such as http://192.168.1.100"); return 1; }
      ANS=${v%/}
      ;;
    urls)
      IFS=, read -ra list <<<"$v"
      for item in "${list[@]}"; do
        item=${item//[[:space:]]/}
        [[ -z $item ]] && continue
        validate url "$item" || return 1
        out+="${out:+,}$ANS"
      done
      ANS=$out
      ;;
    color | optcolor)
      [[ $v == \#* ]] || v="#$v"
      [[ $v =~ ^#[0-9A-Fa-f]{6}$ ]] || { ERR=$(L "Bitte eine Farbe wie #FFFFFF." "Please a colour such as #FFFFFF."); return 1; }
      ANS=${v^^}
      ;;
    volume)
      if [[ $v != *=* ]]; then validate percent "$v"; return; fi
      IFS=, read -ra list <<<"$v"
      for item in "${list[@]}"; do
        item=${item//[[:space:]]/}
        if ! [[ $item =~ ^([0-9:.]+)(-([0-9:.]+))?=([0-9]{1,3})%?$ ]] || ((10#${BASH_REMATCH[4]} > 100)) ||
          ! valid_time "${item%%[-=]*}"; then
          ERR=$(L "Bitte z. B. 16:00-18:00=90,18:00-21:00=60." "Please e.g. 16:00-18:00=90,18:00-21:00=60.")
          return 1
        fi
        out+="${out:+,}$item"
      done
      ANS=$out
      ;;
    schedule)
      [[ $v == \[* ]] && { ANS=$v; return 0; }
      IFS=, read -ra list <<<"${v//;/,}"
      for item in "${list[@]}"; do
        item="${item#"${item%%[![:space:]]*}"}"
        if [[ $item != *=?* ]] || ! valid_time "${item%%=*}"; then
          ERR=$(L "Bitte z. B. 17:00=playlist2,19:00=playlist1." "Please e.g. 17:00=playlist2,19:00=playlist1.")
          return 1
        fi
        out+="${out:+,}$ANS=${item#*=}"
      done
      ANS=$out
      ;;
    email) [[ $v =~ ^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$ ]] || { ERR=$(L "Das ist keine E-Mail-Adresse." "That is not an email address."); return 1; } ;;
    topic) [[ $v =~ ^[A-Za-z0-9_-]{1,64}$ ]] || { ERR=$(L "Nur Buchstaben, Ziffern, - und _." "Only letters, digits, - and _."); return 1; } ;;
    tz) [[ $v =~ ^[A-Za-z0-9_+/-]+$ && -f /usr/share/zoneinfo/$v ]] || [[ ! -d /usr/share/zoneinfo && $v =~ ^[A-Za-z0-9_+/-]+$ ]] ||
      { ERR=$(L "Unbekannte Zeitzone. Beispiel: Europe/Berlin" "Unknown time zone. Example: Europe/Berlin"); return 1; } ;;
    json) [[ $v == \{*\} ]] || { ERR=$(L 'Bitte JSON in { }.' 'Please JSON in { }.'); return 1; } ;;
  esac
  return 0
}

# What the user typed for KEY, cleaned up beyond its type
normalize_setting() {
  local key=$1 v=$2
  case $key in
    DONATION_POOL_ID)
      if [[ $v == *paypal.*/pool* ]]; then v=${v##*/pool}; v=${v#s}; v=${v#/}; v=${v#c/}; fi
      ;;
    CONTROL_TOKEN) [[ ${v,,} == neu || ${v,,} == new ]] && v=$(random_token) ;;
  esac
  printf '%s' "$v"
}

random_token() { od -An -N16 -tx1 /dev/urandom | tr -d ' \n'; }

# Value of KEY for people
display_value() {
  local key=$1 v
  if [[ -z ${CFG[$key]+x} ]]; then
    v=${K_DEF[$key]}
    printf '%s%s%s' "$C_D" "${v:-–} ($(L Standard default))" "$C_0"
    return
  fi
  v=${CFG[$key]}
  if [[ -z $v ]]; then printf '%s' "$(L "(leer)" "(empty)")"; return; fi
  case ${K_TYPE[$key]} in
    secret) printf '••••••' ;;
    bool) if [[ ${v,,} =~ ^(true|1|yes|on)$ ]]; then L ja yes; else L nein no; fi ;;
    *) printf '%s' "${v//$'\n'/\\n}" ;;
  esac
}

set_cfg() {
  [[ -n ${CFG[$1]+x} && ${CFG[$1]} == "$2" ]] && return
  CFG[$1]=$2
  CFG_DIRTY=1
}

unset_cfg() {
  [[ -n ${CFG[$1]+x} ]] || return 0
  unset "CFG[$1]"
  CFG_DIRTY=1
}

# Asks for one setting, with the input that fits its type
ask_setting() {
  local key=$1 type=${K_TYPE[$1]} cur items=()
  if [[ -n ${CFG[$key]+x} ]]; then cur=${CFG[$key]}; else cur=${2-${K_DEF[$key]}}; fi
  cur=${cur//$'\n'/\\n}
  [[ -n ${K_HELP[$key]} ]] && hint "${K_HELP[$key]}"
  while :; do
    case $type in
      bool)
        if yesno "${K_LABEL[$key]}?" "${K_LABEL[$key]}?" "$([[ ${cur,,} =~ ^(true|1|yes|on)$ ]] && echo j || echo n)"; then ANS=true; else ANS=false; fi
        ;;
      playlist) load_playlists; pick "${K_LABEL[$key]}" "${K_LABEL[$key]}" "$cur" "${FPP_PLAYLISTS[@]}" ;;
      effect) load_effects; pick "${K_LABEL[$key]}" "${K_LABEL[$key]}" "$cur" "${FPP_EFFECTS[@]}" ;;
      model) load_models; pick "${K_LABEL[$key]}" "${K_LABEL[$key]}" "$cur" "${FPP_MODELS[@]}" ;;
      enum:*)
        IFS=, read -ra items <<<"${type#*:}"
        ask "${K_LABEL[$key]} (${items[*]})" "${K_LABEL[$key]} (${items[*]})" "$cur"
        ;;
      *) ask "${K_LABEL[$key]}" "${K_LABEL[$key]}" "$cur" ;;
    esac
    validate "$type" "$(normalize_setting "$key" "$ANS")" && break
    warn "$ERR"
  done
  set_cfg "$key" "$ANS"
  printf '\n'
}

# ───────────────────────────── the FPP ─────────────────────────────

FPP_PLAYLISTS=() FPP_EFFECTS=() FPP_MODELS=()
FPP_LOADED=""

fpp_get() { curl -gfsS --connect-timeout 4 -m 8 "${CFG[FPP_BASE_URL]:-http://fpp.local}$1" 2>/dev/null; }

# Text of a JSON string: \uXXXX (also pairs), \/ and \"
json_decode() {
  local s=$1 out="" hex low code ch
  while [[ $s == *\\* ]]; do
    out+=${s%%\\*}
    s=${s#*\\}
    case ${s:0:1} in
      u)
        hex=${s:1:4} s=${s:5} code=$((16#$hex))
        if ((code >= 0xD800 && code < 0xDC00)) && [[ ${s:0:2} == '\u' ]]; then
          low=$((16#${s:2:4})) s=${s:6}
          code=$((0x10000 + ((code - 0xD800) << 10) + (low - 0xDC00)))
        fi
        printf -v hex '%08x' "$code"
        printf -v ch '%b' "\\U$hex"
        out+=$ch
        ;;
      n | t | r | b | f) out+=" "; s=${s:1} ;;
      *) out+=${s:0:1}; s=${s:1} ;;
    esac
  done
  printf '%s' "$out$s"
}

# json_list ARRAY [KEY]: strings of a flat JSON list on stdin, or all values of KEY
json_list() {
  local -n _list=$1
  local key=${2-} item pattern='"([^"\\]|\\.)*"'
  _list=()
  while IFS= read -r item; do
    [[ -n $key ]] && item=${item#*:}
    item=${item#*\"}
    item=$(json_decode "${item%\"}")
    [[ -n $item ]] && _list+=("$item")
  done < <(grep -oE "${key:+\"$key\"[[:space:]]*:[[:space:]]*}$pattern")
}

load_fpp_list() { # name path array [key]
  [[ $FPP_LOADED == *"|$1|"* || ${CFG[PREVIEW_MODE]:-false} == true ]] && return
  FPP_LOADED+="|$1|"
  json_list "$3" "${4-}" < <(fpp_get "$2")
}
load_playlists() { load_fpp_list playlists /api/playlists FPP_PLAYLISTS; }
load_effects() { load_fpp_list effects /api/effects FPP_EFFECTS; }
load_models() { load_fpp_list models /api/overlays/models FPP_MODELS Name; }

url_host() { local h=${1#*://}; h=${h%%/*}; h=${h##*@}; printf '%s' "${h%%:*}"; }

lan_ip() {
  local ip=""
  have ip && ip=$(ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p' | head -1)
  [[ -z $ip ]] && ip=$(hostname -I 2>/dev/null | awk '{print $1}')
  printf '%s' "${ip:-127.0.0.1}"
}

# Inside a container "localhost" is the container and names such as fpp.local
# (mDNS) are unknown: replace both by an address that works there.
fix_fpp_url_for_docker() {
  local url=${CFG[FPP_BASE_URL]} host ip=""
  [[ ${ST[MODE]:-} == docker ]] || return 0
  host=$(url_host "$url")
  case $host in
    localhost | 127.*) ip=$(lan_ip) ;;
    *.local) ip=$(getent ahostsv4 "$host" 2>/dev/null | awk '{print $1; exit}') ;;
    *) return 0 ;;
  esac
  if [[ -n $ip ]]; then
    set_cfg FPP_BASE_URL "${url/"$host"/$ip}"
    warn "„$host“ ist im Container nicht erreichbar, ich verwende ${CFG[FPP_BASE_URL]}. Gib dem FPP im Router eine feste Adresse." \
      "\"$host\" cannot be reached inside the container, using ${CFG[FPP_BASE_URL]}. Give the FPP a fixed address in your router."
  else
    warn "„$host“ funktioniert im Container meist nicht. Besser die IP-Adresse des FPP eintragen." \
      "\"$host\" usually does not work inside a container. Better enter the IP address of the FPP."
  fi
}

# ───────────────────────────── guided sections ─────────────────────────────

wiz_site() {
  title "Deine Seite" "Your page"
  local tz=""
  tz=$(timedatectl show -p Timezone --value 2>/dev/null) || tz=""
  [[ -z $tz && -r /etc/timezone ]] && tz=$(</etc/timezone)
  [[ -z $tz || $tz == Etc/UTC || $tz == UTC ]] && [[ $UI == de ]] && tz=Europe/Berlin
  ask_setting SITE_NAME "$(L "🎄 Meine Lichtershow 🎄" "🎄 My Light Show 🎄")"
  ask_setting APP_LANGUAGE
  ask_setting APP_DEFAULT_LANGUAGE "$UI"
  ask_setting TZ "$tz"
}

wiz_fpp() {
  title "Falcon Player (FPP)" "Falcon Player (FPP)"
  say "Die App steuert deinen Falcon Player über das Heimnetz." "The app controls your Falcon Player over your home network."
  while :; do
    ask_setting FPP_BASE_URL
    fix_fpp_url_for_docker
    FPP_LOADED=""
    if [[ $(fpp_get /api/fppd/status) == *'"status'* ]]; then
      ok "FPP gefunden." "FPP found."
      set_cfg PREVIEW_MODE false
      break
    fi
    warn "Unter ${CFG[FPP_BASE_URL]} antwortet kein FPP." "No FPP answers at ${CFG[FPP_BASE_URL]}."
    choose "Wie weiter?" "What next?" 1 \
      "$(L "Adresse noch einmal eingeben" "Enter the address again")" \
      "$(L "Trotzdem verwenden (der FPP ist gerade aus)" "Use it anyway (the FPP is switched off right now)")" \
      "$(L "Erst einmal ohne FPP ausprobieren (Vorschau mit Beispieldaten)" "Try it without an FPP first (preview with sample data)")"
    case $ANS in
      2) set_cfg PREVIEW_MODE false; break ;;
      3) set_cfg PREVIEW_MODE true; break ;;
    esac
  done
  printf '\n'
  wiz_shows
  ask_setting FPP_PLAYLIST_REQUESTS "$(first_match "${CFG[FPP_PLAYLIST_REQUESTS]:-wishlist}" wishlist "all songs" wunschliste)"
  load_effects
  # Suggest "background" unless the FPP is known not to have it.
  if ((${#FPP_EFFECTS[@]} == 0)) || printf '%s\n' "${FPP_EFFECTS[@]}" | grep -x background >/dev/null; then
    ask_setting FPP_BACKGROUND_EFFECT background
  else
    ask_setting FPP_BACKGROUND_EFFECT ""
  fi
}

# First of the given names that exists as a playlist, else the first name
first_match() {
  local want p
  load_playlists
  for want in "$@"; do
    for p in "${FPP_PLAYLISTS[@]}"; do [[ ${p,,} == "${want,,}" ]] && { printf '%s' "$p"; return; }; done
  done
  printf '%s' "$1"
}

wiz_shows() {
  local shows="" playlist label n=1
  load_playlists
  if [[ -n ${CFG[FPP_SHOWS]:-} ]]; then
    say "Show-Knöpfe bisher: ${CFG[FPP_SHOWS]}" "Show buttons so far: ${CFG[FPP_SHOWS]}"
    yesno "So lassen?" "Keep them?" j && { printf '\n'; return; }
  fi
  hint "Jeder Show-Knopf auf der Seite startet eine Playlist auf dem FPP." "Each show button on the page starts one playlist on the FPP."
  while :; do
    pick "Playlist für Knopf $n (leer = fertig)" "Playlist for button $n (empty = done)" \
      "$([[ $n == 1 ]] && first_match show "show 1")" "${FPP_PLAYLISTS[@]}"
    playlist=$ANS
    [[ -z $playlist ]] && break
    if [[ $playlist == *[\|=]* ]]; then
      warn "Playlist-Namen mit | oder = gehen hier nicht." "Playlist names with | or = do not work here."
      continue
    fi
    ask "Beschriftung des Knopfs" "Label of the button" \
      "$([[ $n == 1 ]] && L "Show starten" "Start the show" || L "$playlist starten" "Start $playlist")"
    label=${ANS//|/ }
    shows+="${shows:+|}$playlist${label:+=$label}"
    n=$((n + 1))
    printf '\n'
  done
  [[ -n $shows ]] && set_cfg FPP_SHOWS "$shows"
  printf '\n'
}

# Labels of the show buttons, one per line, in order (short form only)
show_labels() {
  local part
  [[ ${CFG[FPP_SHOWS]:-} == \[* ]] && return
  while IFS= read -r part; do [[ -n $part ]] && printf '%s\n' "${part#*=}"; done <<<"${CFG[FPP_SHOWS]//|/$'\n'}"
}

wiz_times() {
  title "Saison und Showzeiten" "Season and show times"
  local y m schedule="" time labels=()
  y=$(date +%Y) m=$(date +%-m)
  ((m == 1)) && y=$((y - 1))
  hint "Außerhalb dieser Zeiten sind die Knöpfe für Besucher gesperrt." "Outside these times the buttons are locked for visitors."
  while :; do
    ask_setting FPP_SHOW_START_DATE "$y-12-01"
    ask_setting FPP_SHOW_END_DATE "$((y + 1))-01-06"
    [[ -z ${CFG[FPP_SHOW_START_DATE]} || -z ${CFG[FPP_SHOW_END_DATE]} || ! ${CFG[FPP_SHOW_END_DATE]} < ${CFG[FPP_SHOW_START_DATE]} ]] && break
    warn "Der letzte Tag liegt vor dem ersten." "The last day is before the first."
  done
  ask_setting FPP_SHOW_START_TIME
  ask_setting FPP_SHOW_END_TIME 21:00

  hint "Die App kann Shows auch von selbst zu festen Uhrzeiten starten." "The app can also start shows by itself at fixed times."
  if ! yesno "Automatische Shows einrichten?" "Set up automatic shows?" "$([[ ${CFG[SCHEDULED_SHOWS_ENABLED]:-true} == true ]] && echo j || echo n)"; then
    set_cfg SCHEDULED_SHOWS_ENABLED false
    return
  fi
  if [[ -n ${CFG[FPP_SHOW_SCHEDULE]:-} ]]; then
    say "Zeitplan bisher: ${CFG[FPP_SHOW_SCHEDULE]}" "Schedule so far: ${CFG[FPP_SHOW_SCHEDULE]}"
    yesno "So lassen?" "Keep it?" j && { set_cfg SCHEDULED_SHOWS_ENABLED true; return; }
  fi
  mapfile -t labels < <(show_labels)
  while :; do
    ask "Uhrzeit der Show (leer = fertig)" "Time of the show (empty = done)"
    [[ -z $ANS ]] && break
    valid_time "$ANS" || { warn "Bitte eine Uhrzeit wie 18:00." "Please a time such as 18:00."; continue; }
    time=$ANS
    ANS=1
    ((${#labels[@]} > 1)) && choose "Welche Show um $time?" "Which show at $time?" 1 "${labels[@]}"
    schedule+="${schedule:+,}$time=playlist$ANS"
  done
  if [[ -n $schedule ]]; then
    set_cfg SCHEDULED_SHOWS_ENABLED true
    set_cfg FPP_SHOW_SCHEDULE "$schedule"
  else
    set_cfg SCHEDULED_SHOWS_ENABLED false
    hint "Keine Uhrzeiten, also keine automatischen Shows." "No times, so no automatic shows."
  fi
}

wiz_subtitle() {
  title "Untertitel" "Subtitle"
  local text="" d1=${CFG[FPP_SHOW_START_DATE]:-} d2=${CFG[FPP_SHOW_END_DATE]:-} fmt
  local t1=${CFG[FPP_SHOW_START_TIME]:-16:30} t2=${CFG[FPP_SHOW_END_TIME]:-22:00}
  if [[ -n ${CFG[SITE_SUBTITLE]:-} ]]; then
    printf '%s\n' "${CFG[SITE_SUBTITLE]}"
    yesno "So lassen?" "Keep it?" j && return
  fi
  fmt=$(L "%d.%m.%Y" "%F")
  [[ -n $d1 && -n $d2 ]] && text="📅 $(date -d "$d1" "+$fmt") – $(date -d "$d2" "+$fmt") 📅"$'\n'
  text+="⏰ $(L "Täglich $t1–$t2 Uhr" "Daily $t1–$t2") ⏰"
  ask "Adresse der Lichtershow für Besucher (leer = nicht anzeigen)" "Address of the light show for visitors (empty = do not show)"
  [[ -n $ANS ]] && text+=$'\n'"🏠 $ANS 🏠"
  say "Unter dem Namen steht dann:" "Below the name it will say:"
  printf '\n%s\n\n' "$text"
  if yesno "Übernehmen?" "Use it?" j; then
    set_cfg SITE_SUBTITLE "$text"
  else
    ask_setting SITE_SUBTITLE "$text"
  fi
}

wiz_access() {
  title "Zugangsschutz" "Access protection"
  local def=1
  say "Ohne Schutz kann jeder, der die Adresse kennt, Shows starten, auch von weit weg." \
    "Without protection anyone who knows the address can start shows, even from far away."
  [[ -n ${CFG[ACCESS_CODE]:-} ]] && def=2
  [[ -n ${CFG[CODE_MATRIX_MODEL]:-} ]] && def=3
  choose "Welcher Schutz?" "Which protection?" "$def" \
    "$(L "Kein Code" "No code")" \
    "$(L "Fester Code (z. B. auf einem Schild am Haus)" "Fixed code (e.g. on a sign at the house)")" \
    "$(L "Tagescode an einer Pixel-Matrix (wechselt jeden Tag)" "Daily code on a pixel matrix (changes every day)")"
  printf '\n'
  case $ANS in
    1) set_cfg ACCESS_CODE ""; set_cfg CODE_MATRIX_MODEL "" ;;
    2)
      set_cfg CODE_MATRIX_MODEL ""
      while :; do
        ask_setting ACCESS_CODE
        [[ -n ${CFG[ACCESS_CODE]} ]] && break
        warn "Bitte einen Code eingeben." "Please enter a code."
      done
      ;;
    3)
      set_cfg ACCESS_CODE ""
      ask_setting CODE_MATRIX_MODEL
      if [[ -n ${CFG[CODE_MATRIX_MODEL]} ]]; then
        ask_setting CODE_MATRIX_DIGITS
        ask_setting CODE_MATRIX_COLOR
        hint "Falls die Ziffern falsch aussehen: Verkabelung unter „Einstellungen → Zugangsschutz“ angeben." \
          "If the digits look wrong: enter the wiring under \"Settings → Access protection\"."
      fi
      ;;
  esac
}

wiz_audio() {
  title "Musik am Handy (FalconBeat)" "Music on the phone (FalconBeat)"
  local addr=${ST[FALCONBEAT]:-}
  hint "Besucher hören die Musik synchron am Handy. Dafür brauchst du das FPP-Plugin FalconBeat, einen FalconBeat-Server und einen Reverse Proxy oder Tunnel." \
    "Visitors hear the music in sync on their phone. This needs the FPP plugin FalconBeat, a FalconBeat server and a reverse proxy or tunnel."
  if [[ ${ST[PROXY]:-none} == none ]]; then
    warn "Ohne Reverse Proxy geht das nicht, ich lasse es aus." "This does not work without a reverse proxy, leaving it off."
    set_cfg FALCONBEAT_MODE off
    ST[FALCONBEAT]=""
    return
  fi
  if ! yesno "FalconBeat verwenden?" "Use FalconBeat?" "$([[ -n $addr ]] && echo j || echo n)"; then
    set_cfg FALCONBEAT_MODE off
    ST[FALCONBEAT]=""
    return
  fi
  if [[ -z $addr && ${CFG[PREVIEW_MODE]:-false} != true ]]; then
    addr=$(fpp_get /api/plugin/fpp-plugin-FalconBeat/settings/serverAddr | sed -n 's/.*"serverAddr" *: *"\([^"]*\)".*/\1/p')
    addr=${addr//\\/}
    addr=${addr#*://}
  fi
  while :; do
    ask "Adresse des FalconBeat-Servers, z. B. 192.168.1.10:8000" "Address of the FalconBeat server, e.g. 192.168.1.10:8000" "${addr%/}"
    ANS=${ANS#*://}
    ANS=${ANS%/}
    [[ $ANS =~ ^[A-Za-z0-9._-]+(:[0-9]+)?$ ]] && break
    warn "Bitte Name oder IP-Adresse, wenn nötig mit :Port." "Please a name or IP address, with :port if needed."
  done
  [[ $ANS == *:* ]] || ANS+=":80"
  ST[FALCONBEAT]=$ANS
  set_cfg FALCONBEAT_MODE auto
  set_cfg FALCONBEAT_SERVER_URL "http://$ANS"
  set_cfg FALCONBEAT_CLIENT_BASE /falconbeat
}

wiz_donate() {
  title "Spenden" "Donations"
  hint "Ohne PayPal-Pool und Buy me a Coffee bleibt der Spenden-Knopf ausgeblendet." "Without a PayPal pool and Buy me a Coffee the donation button stays hidden."
  ask_setting DONATION_POOL_ID
  ask_setting BUYMEACOFFEE_USERNAME
  if [[ -n ${CFG[DONATION_POOL_ID]}${CFG[BUYMEACOFFEE_USERNAME]} ]]; then
    ask_setting DONATION_CAMPAIGN_NAME
    ask_setting DONATION_SUBTITLE
    ask_setting DONATION_TEXT
  fi
}

wiz_social() {
  title "Kanäle im Fußbereich" "Channels in the footer"
  hint "Alles leer lassen, was du nicht hast." "Leave empty whatever you do not have."
  local k
  for k in "${KEYS[@]}"; do [[ ${K_GROUP[$k]} == social ]] && ask_setting "$k"; done
}

wiz_notify() {
  title "Benachrichtigungen" "Notifications"
  hint "Du bekommst eine Nachricht, wenn Besucher eine Show starten oder ein Lied wünschen." "You get a message when visitors start a show or request a song."
  choose "Auf welchem Weg?" "Which way?" 1 \
    "$(L "ntfy (kostenlose App für Android und iPhone, am einfachsten)" "ntfy (free app for Android and iPhone, the easiest)")" \
    "MQTT" "Home Assistant (Webhook)" \
    "$(L "Eigener Webhook" "Own webhook")" \
    "$(L "Keine Benachrichtigungen" "No notifications")"
  printf '\n'
  local way=$ANS
  if ((way == 5)); then set_cfg NOTIFY_ENABLED false; return; fi
  set_cfg NOTIFY_ENABLED true
  case $way in
    1)
      set_cfg NOTIFY_NTFY_ENABLED true
      ask_setting NOTIFY_NTFY_URL
      ask_setting NOTIFY_NTFY_TOPIC "lichtershow-$(random_token | cut -c1-10)"
      ask_setting NOTIFY_NTFY_TOKEN
      say "In der ntfy-App dieses Thema abonnieren: ${CFG[NOTIFY_NTFY_TOPIC]}" "Subscribe to this topic in the ntfy app: ${CFG[NOTIFY_NTFY_TOPIC]}"
      ;;
    2)
      set_cfg NOTIFY_MQTT_ENABLED true
      for way in BROKER PORT USERNAME PASSWORD TOPIC USE_TLS; do ask_setting "NOTIFY_MQTT_$way"; done
      ;;
    3)
      set_cfg NOTIFY_HOMEASSISTANT_ENABLED true
      ask_setting NOTIFY_HOMEASSISTANT_URL
      ask_setting NOTIFY_HOMEASSISTANT_TOKEN
      ;;
    4)
      set_cfg NOTIFY_WEBHOOK_ENABLED true
      for way in URL METHOD HEADERS; do ask_setting "NOTIFY_WEBHOOK_$way"; done
      ;;
  esac
}

wiz_modes() {
  title "Betriebsarten" "Modes"
  hint "Mit geheimen Links schaltest du Handbetrieb, Testmodus und Veranstaltungsmodus um, z. B. per Lesezeichen am Handy." \
    "Secret links switch manual, test and event mode, e.g. from a bookmark on your phone."
  if [[ -z ${CFG[CONTROL_TOKEN]:-} ]]; then set_cfg CONTROL_TOKEN "$(random_token)"; fi
  ok "Geheimnis ist gesetzt. Die Links zeigt „fpp-control links“." "The secret is set. \"fpp-control links\" shows the links."
  printf '\n'
  ask_setting TEST_MODE_MINUTES
  if yesno "Veranstaltungsmodus einrichten (Musik und Zufallslieder, z. B. Hoffest)?" "Set up the event mode (music and random songs, e.g. for a party)?" n; then
    ask_setting FPP_EVENT_MUSIC_PLAYLIST
    ask_setting EVENT_RANDOM_INTERVAL_MINUTES
    ask_setting EVENT_RANDOM_COUNT
    ask_setting FPP_EVENT_MUSIC_VOLUME
  fi
}

wiz_wishes() {
  title "Liedwünsche und Lautstärke" "Song requests and volume"
  local k
  for k in MAX_WISHES_PER_DEVICE MAX_QUEUE_LENGTH GENRE_DETECTION ACOUSTID_API_KEY FPP_SHOW_VOLUME FPP_IDLE_VOLUME STATISTICS_RETENTION_DAYS; do ask_setting "$k"; done
}

wiz_optional() {
  title "Optionale Funktionen" "Optional features"
  say "Alles hier kannst du auch später einrichten: sudo fpp-control" "You can also set up all of this later: sudo fpp-control"
  local choice
  while :; do
    printf '\n'
    choose "Was möchtest du jetzt einrichten?" "What do you want to set up now?" 1 \
      "$(L "Nichts weiter, zur Zusammenfassung" "Nothing else, go to the summary")" \
      "$(L "Liedwünsche und Lautstärke" "Song requests and volume")" \
      "$(L "Musik am Handy (FalconBeat)" "Music on the phone (FalconBeat)")" \
      "$(L "Spenden (PayPal, Buy me a Coffee)" "Donations (PayPal, Buy me a Coffee)")" \
      "$(L "Kanäle im Fußbereich (Instagram usw.)" "Channels in the footer (Instagram etc.)")" \
      "$(L "Benachrichtigungen an mich" "Notifications to me")" \
      "$(L "Betriebsarten (Handbetrieb, Test, Veranstaltung)" "Modes (manual, test, event)")"
    choice=$ANS
    case $choice in
      1) return ;;
      2) wiz_wishes ;;
      3) wiz_audio ;;
      4) wiz_donate ;;
      5) wiz_social ;;
      6) wiz_notify ;;
      7) wiz_modes ;;
    esac
  done
}

port_in_use() {
  if have ss; then
    grep -qE "[:.]$1\$" <<<"$(ss -Hltn 2>/dev/null | awk '{print $4}')"
  else
    (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null
  fi
}

ask_domain() {
  while :; do
    ask "Adresse der Seite, z. B. lichtershow.example.de" "Address of the page, e.g. lightshow.example.com" "${ST[DOMAIN]:-}"
    ANS=${ANS#*://}
    ANS=${ANS%%/*}
    [[ $ANS =~ ^([A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?\.)+[A-Za-z]{2,}$ ]] && break
    warn "Bitte einen vollständigen Namen wie lichtershow.example.de." "Please a full name such as lightshow.example.com."
  done
  ST[DOMAIN]=${ANS,,}
}

ask_docker_network() {
  local nets=()
  mapfile -t nets < <(docker network ls --format '{{.Name}}' 2>/dev/null | grep -vxE 'bridge|host|none|docker_gwbridge|ingress')
  while :; do
    pick "In welchem Docker-Netzwerk ist dein Proxy?" "Which Docker network is your proxy in?" "${ST[DOCKER_NETWORK]:-}" "${nets[@]}"
    if [[ $ANS =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*$ ]] && docker network inspect "$ANS" >/dev/null 2>&1; then break; fi
    warn "Dieses Netzwerk gibt es nicht." "There is no such network."
  done
  ST[DOCKER_NETWORK]=$ANS
}

wiz_network() {
  title "Erreichbarkeit, Port und Reverse Proxy" "Access, port and reverse proxy"
  local old_port=${ST[PORT]:-} old_proxy=${ST[PROXY]:-none} def=1 opts choice p
  say "Besucher vor deinem Haus nutzen mobile Daten, nicht dein WLAN. Für sie muss die Seite aus dem Internet erreichbar sein, mit HTTPS über einen Tunnel oder Reverse Proxy." \
    "Visitors in front of your house use mobile data, not your WiFi. For them the page has to be reachable from the internet, with HTTPS through a tunnel or reverse proxy."
  printf '\n'
  case $old_proxy in cloudflare) def=2 ;; caddy) def=3 ;; traefik | existing) def=4 ;; esac
  opts=(
    "$(L "Nur im Heimnetz (kein Reverse Proxy, zum Ausprobieren)" "Home network only (no reverse proxy, to try it out)")"
    "$(L "Cloudflare Tunnel mitinstallieren (keine Portfreigabe am Router; eigene Domain bei Cloudflare nötig)" "Install a Cloudflare Tunnel too (no open ports at the router; needs your own domain at Cloudflare)")"
    "$(L "Reverse Proxy Caddy mitinstallieren (HTTPS automatisch; Domain oder DynDNS und Portfreigabe 80/443 nötig)" "Install the reverse proxy Caddy too (automatic HTTPS; needs a domain or dynamic DNS and ports 80/443 forwarded)")"
    "$(L "Ich habe schon einen Reverse Proxy (Traefik, nginx, Caddy, Nginx Proxy Manager …)" "I already have a reverse proxy (Traefik, nginx, Caddy, Nginx Proxy Manager …)")"
  )
  while :; do
    choose "Wie soll die Seite erreichbar sein?" "How should the page be reachable?" "$def" "${opts[@]}"
    choice=$ANS
    printf '\n'
    if ((choice == 2)) && [[ ${ST[MODE]} != docker ]]; then
      warn "Den Tunnel richtet dieses Programm nur mit Docker ein. Ohne Docker: Punkt 1 wählen und cloudflared selbst installieren." \
        "This tool sets up the tunnel only with Docker. Without Docker: choose 1 and install cloudflared yourself."
      continue
    fi
    if ((choice == 3)) && [[ $old_proxy != caddy ]]; then
      for p in 80 443; do
        if port_in_use "$p"; then
          warn "Port $p ist auf diesem Rechner schon belegt. Caddy braucht 80 und 443." "Port $p is already in use on this machine. Caddy needs 80 and 443."
          continue 2
        fi
      done
    fi
    break
  done

  ST[DOCKER_NETWORK]=${ST[DOCKER_NETWORK]:-}
  ST[BIND]=0.0.0.0
  case $choice in
    1) ST[PROXY]=none ST[DOMAIN]="" ;;
    2)
      ST[PROXY]=cloudflare
      say "So kommst du an den Tunnel-Token:" "How to get the tunnel token:"
      say "  1. https://one.dash.cloudflare.com öffnen → Networks → Tunnels → Create a tunnel → Cloudflared" \
        "  1. Open https://one.dash.cloudflare.com → Networks → Tunnels → Create a tunnel → Cloudflared"
      say "  2. Als Umgebung „Docker“ wählen und den langen Text hinter --token kopieren." \
        "  2. Choose \"Docker\" as the environment and copy the long text after --token."
      printf '\n'
      ask_domain
      while :; do
        ask "Tunnel-Token" "Tunnel token" "${ST[TUNNEL_TOKEN]:+$(L "bisherigen behalten" "keep the current one")}"
        [[ -n ${ST[TUNNEL_TOKEN]:-} && $ANS == *" "* && $ANS != *--token* ]] && break
        ANS=${ANS##*--token }
        ANS=${ANS%% *}
        if [[ $ANS =~ ^[A-Za-z0-9+/=_-]{40,}$ ]]; then ST[TUNNEL_TOKEN]=$ANS; break; fi
        warn "Das sieht nicht wie ein Tunnel-Token aus." "That does not look like a tunnel token."
      done
      ;;
    3)
      ST[PROXY]=caddy
      ask_domain
      while :; do
        ask "E-Mail für das HTTPS-Zertifikat (Let's Encrypt, darf leer sein)" "Email for the HTTPS certificate (Let's Encrypt, may be empty)" "${ST[ACME_EMAIL]:-}"
        validate email "$ANS" && break
        warn "$ERR"
      done
      ST[ACME_EMAIL]=$ANS
      getent ahosts "${ST[DOMAIN]}" >/dev/null 2>&1 ||
        warn "${ST[DOMAIN]} ist im DNS noch nicht bekannt. Das Zertifikat kommt erst, wenn der Name auf deinen Anschluss zeigt." \
          "${ST[DOMAIN]} is not known in DNS yet. The certificate only arrives once the name points to your connection."
      ;;
    4) wiz_existing_proxy ;;
  esac
  printf '\n'

  hint "Der Port, unter dem die App auf diesem Rechner antwortet." "The port at which the app answers on this machine."
  while :; do
    ask "Port" "Port" "${old_port:-8080}"
    if ! validate int:1:65535 "$ANS"; then warn "$ERR"; continue; fi
    if ! { [[ $ANS == "$old_port" && -n ${ST[VERSION]:-} ]] && is_running; } && port_in_use "$ANS"; then
      warn "Port $ANS ist schon belegt. Bitte einen anderen nehmen." "Port $ANS is already in use. Please take another one."
      [[ $ANS == "${old_port:-8080}" ]] && old_port=$((ANS + 1))
      continue
    fi
    if [[ ${ST[PROXY]} == caddy && ( $ANS == 80 || $ANS == 443 ) ]]; then
      warn "80 und 443 braucht Caddy." "Caddy needs 80 and 443."
      continue
    fi
    break
  done
  ST[PORT]=$ANS
  if [[ ${ST[PROXY]} == cloudflare || ${ST[PROXY]} == caddy || ${ST[PROXY]} == traefik ]]; then
    yesno "Soll die App im Heimnetz zusätzlich direkt über Port ${ST[PORT]} erreichbar sein?" \
      "Should the app also be reachable directly at port ${ST[PORT]} in the home network?" j || ST[BIND]=127.0.0.1
  fi
}

wiz_existing_proxy() {
  local opts=() where
  opts=("$(L "Direkt auf diesem Rechner" "Directly on this machine")" "$(L "Auf einem anderen Rechner" "On another machine")")
  [[ ${ST[MODE]} == docker ]] && opts+=(
    "$(L "In Docker auf diesem Rechner: Traefik" "In Docker on this machine: Traefik")"
    "$(L "In Docker auf diesem Rechner: ein anderer (Nginx Proxy Manager, Caddy …)" "In Docker on this machine: another one (Nginx Proxy Manager, Caddy …)")"
  )
  choose "Wo läuft dein Reverse Proxy?" "Where does your reverse proxy run?" 1 "${opts[@]}"
  where=$ANS
  printf '\n'
  ST[PROXY]=existing ST[DOCKER_NETWORK]=""
  ask_domain
  case $where in
    1) ST[BIND]=127.0.0.1 ;;
    3)
      ST[PROXY]=traefik
      ask_docker_network
      while :; do
        ask "Traefik-Entrypoint für HTTPS" "Traefik entrypoint for HTTPS" "${ST[TRAEFIK_ENTRYPOINT]:-websecure}"
        [[ $ANS =~ ^[A-Za-z0-9_-]+$ ]] && break
      done
      ST[TRAEFIK_ENTRYPOINT]=$ANS
      while :; do
        ask "Traefik-Zertifikats-Resolver (- = keiner)" "Traefik certificate resolver (- = none)" "${ST[TRAEFIK_RESOLVER]:-le}"
        [[ $ANS =~ ^[A-Za-z0-9_-]*$ ]] && break
      done
      ST[TRAEFIK_RESOLVER]=$ANS
      ;;
    4)
      ask_docker_network
      ST[BIND]=127.0.0.1
      ;;
  esac
}

# ───────────────────────────── state ─────────────────────────────

load_state() { ST=(); parse_env "$STATE_FILE" ST; UI=${ST[UI]:-$UI}; }

save_state() {
  local k
  {
    echo "# FPP Web Control: written by fpp-control"
    for k in $(printf '%s\n' "${!ST[@]}" | sort); do
      [[ $k == TUNNEL_TOKEN ]] || printf '%s=%s\n' "$k" "$(env_quote "${ST[$k]}")"
    done
  } >"$STATE_FILE.new" && chmod 600 "$STATE_FILE.new" && mv "$STATE_FILE.new" "$STATE_FILE"
}

installed() { [[ ${ST[INSTALLED]:-0} == 1 && -n ${ST[DIR]:-} && -f ${ST[DIR]}/.env ]]; }

load_cfg() { CFG=(); parse_env "${ST[DIR]}/.env" CFG; CFG_DIRTY=0; }

# A fresh .env with every setting, unused ones commented out
create_env_file() {
  local file=$1 g k
  {
    printf '# FPP Web Control – %s\n' "$(L "Einstellungen der App" "settings of the app")"
    printf '# %s\n' "$(L "Zeilen mit # davor sind nicht gesetzt und zeigen den Standard." "Lines starting with # are not set and show the default.")"
    printf '# %s\n' "$(L "Ändern: sudo fpp-control  (oder hier von Hand, danach: sudo fpp-control restart)" \
      "Change: sudo fpp-control  (or here by hand, then: sudo fpp-control restart)")"
    for g in "${GROUPS_[@]}"; do
      printf '\n# ── %s ──\n' "${G_LABEL[$g]}"
      for k in "${KEYS[@]}"; do
        [[ ${K_GROUP[$k]} == "$g" ]] || continue
        printf '# %s\n#%s=%s\n' "${K_LABEL[$k]}" "$k" "$(env_quote "${K_DEF[$k]}")"
      done
    done
  } >"$file"
}

save_cfg() {
  local file=${ST[DIR]}/.env k
  local -A old=()
  [[ -f $file ]] || { (umask 077; create_env_file "$file"); }
  parse_env "$file" old
  for k in "${!CFG[@]}"; do
    [[ -n ${old[$k]+x} && ${old[$k]} == "${CFG[$k]}" ]] || env_write "$file" "$k" "${CFG[$k]}"
  done
  for k in "${!old[@]}"; do [[ -n ${CFG[$k]+x} ]] || env_write "$file" "$k"; done
  fix_permissions
  CFG_DIRTY=0
}

fix_permissions() {
  chmod 600 "${ST[DIR]}/.env"
  if [[ ${ST[MODE]} == native ]] && id "$SERVICE_USER" >/dev/null 2>&1; then
    chown "root:$SERVICE_USER" "${ST[DIR]}/.env"
    chmod 640 "${ST[DIR]}/.env"
    chown -R "$SERVICE_USER:$SERVICE_USER" "${ST[DIR]}/data"
  fi
}

# config.json beats .env: say so when a setting is overridden there
warn_config_json() {
  local file=${ST[DIR]}/config/config.json k=${K_JSON[$1]:-}
  [[ -n $k && -f $file ]] && grep -q "\"$k\"[[:space:]]*:" "$file" &&
    warn "Achtung: „$k“ steht auch in $file. Der Wert dort hat Vorrang." "Note: \"$k\" is also set in $file. The value there wins."
  return 0
}

# ───────────────────────────── packages and downloads ─────────────────────────────

APT_UPDATED=0
apt_install() {
  have apt-get || return 1
  if ((!APT_UPDATED)); then
    say "Paketlisten werden aktualisiert …" "Updating package lists …"
    apt-get update -qq || return 1
    APT_UPDATED=1
  fi
  LC_ALL=C.UTF-8 DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends "$@" >/dev/null
}

need_command() { # command package
  have "$1" && return
  say "Installiere $2 …" "Installing $2 …"
  apt_install "$2" && have "$1" || die "„$1“ fehlt. Bitte installieren und noch einmal starten." "\"$1\" is missing. Please install it and start again."
}

# Newest release, read from the redirect (the API has a request limit)
latest_version() {
  local url
  url=$(curl -fsSLI --connect-timeout 10 -m 30 -o /dev/null -w '%{url_effective}' "https://github.com/$REPO/releases/latest") || return 1
  [[ $url =~ /tag/(v[0-9][A-Za-z0-9.-]*)$ ]] || return 1
  printf '%s' "${BASH_REMATCH[1]}"
}

download_source() { # version target
  local tmp
  tmp=$(mktemp -d) || return 1
  if ! curl -fsSL --connect-timeout 10 --retry 2 -o "$tmp/src.tar.gz" "https://github.com/$REPO/archive/refs/tags/$1.tar.gz" ||
    ! mkdir "$tmp/src" || ! tar -xzf "$tmp/src.tar.gz" -C "$tmp/src" --strip-components=1 --no-same-owner || [[ ! -f $tmp/src/app.py ]]; then
    rm -rf "$tmp"
    return 1
  fi
  rm -rf "$2" && mkdir -p "$(dirname "$2")" && mv "$tmp/src" "$2" && chmod 755 "$2"
  local rc=$?
  rm -rf "$tmp"
  return $rc
}

install_tool() {
  local tmp
  tmp=$(mktemp) || return 1
  if [[ -f ${BASH_SOURCE[0]:-} ]] && grep -q "$SCRIPT_MARKER" "${BASH_SOURCE[0]}"; then
    cat "${BASH_SOURCE[0]}" >"$tmp"
  else
    curl -fsSL --connect-timeout 10 -o "$tmp" "$SCRIPT_URL" || { rm -f "$tmp"; return 1; }
  fi
  check_tool "$tmp" && install -m 755 "$tmp" "$TOOL.new" && mv "$TOOL.new" "$TOOL"
  local rc=$?
  rm -f "$tmp"
  return $rc
}

check_tool() { grep -q "$SCRIPT_MARKER" "$1" && bash -n "$1" 2>/dev/null; }

# Returns 0 when a newer version of this tool was put in place
update_tool() {
  local tmp rc=1
  tmp=$(mktemp) || return 1
  if curl -fsSL --connect-timeout 10 -m 60 -o "$tmp" "$SCRIPT_URL" && check_tool "$tmp" && ! cmp -s "$tmp" "$TOOL"; then
    install -m 755 "$tmp" "$TOOL.new" && mv "$TOOL.new" "$TOOL" && rc=0
  fi
  rm -f "$tmp"
  return $rc
}

# ───────────────────────────── Docker ─────────────────────────────

ensure_docker() {
  if ! have docker; then
    say "Docker ist noch nicht installiert." "Docker is not installed yet."
    yesno "Docker jetzt mit dem offiziellen Skript von get.docker.com installieren?" "Install Docker now with the official script from get.docker.com?" j || return 1
    local tmp
    tmp=$(mktemp) || return 1
    curl -fsSL -o "$tmp" https://get.docker.com && sh "$tmp"
    rm -f "$tmp"
    have docker || { err "Docker ließ sich nicht installieren." "Docker could not be installed."; return 1; }
  fi
  if ! docker info >/dev/null 2>&1; then
    have systemctl && systemctl enable --now docker >/dev/null 2>&1
    docker info >/dev/null 2>&1 || { err "Docker läuft nicht (docker info schlägt fehl)." "Docker is not running (docker info fails)."; return 1; }
  fi
  if ! docker compose version >/dev/null 2>&1; then
    say "Docker Compose fehlt und wird installiert …" "Docker Compose is missing and will be installed …"
    apt_install docker-compose-plugin 2>/dev/null || apt_install docker-compose-v2 2>/dev/null
    docker compose version >/dev/null 2>&1 || {
      err "Docker Compose fehlt. Anleitung: https://docs.docker.com/compose/install/linux/" "Docker Compose is missing. Guide: https://docs.docker.com/compose/install/linux/"
      return 1
    }
  fi
}

dc() { (cd "${ST[DIR]}" && docker compose "$@"); }

caddy_in_docker() { [[ ${ST[PROXY]} == caddy || (${ST[PROXY]} == cloudflare && -n ${ST[FALCONBEAT]:-}) ]]; }

# Site block for Caddy; $1 = address of the app
caddy_site() {
  local site=${ST[DOMAIN]} xff=""
  if [[ ${ST[PROXY]} == cloudflare ]]; then
    # Cloudflare ends HTTPS and names the visitor in its own header.
    site=":80"
    xff=$' {\n        header_up X-Forwarded-For {header.CF-Connecting-IP}\n    }'
  fi
  printf '%s {\n' "$site"
  [[ ${ST[PROXY]} == caddy && -n ${ST[ACME_EMAIL]:-} ]] && printf '    tls %s\n' "${ST[ACME_EMAIL]}"
  printf '    encode gzip\n'
  if [[ -n ${ST[FALCONBEAT]:-} ]]; then
    cat <<EOF
    handle_path /falconbeat/* {
        @allowed path /ws /media/*
        handle @allowed {
            reverse_proxy ${ST[FALCONBEAT]}
        }
        respond 404
    }
EOF
  fi
  printf '    reverse_proxy %s%s\n}\n' "$1" "$xff"
}

app_image() { if [[ ${ST[IMAGE_MODE]} == build ]]; then printf 'fpp-web-control:local-%s' "${ST[VERSION]}"; else printf '%s:%s' "$IMAGE" "${ST[VERSION]}"; fi; }

write_compose() {
  local dir=${ST[DIR]} image publish extra_net=0
  image=$(app_image)
  publish="${ST[PORT]}:8000"
  [[ ${ST[BIND]} == 0.0.0.0 ]] || publish="${ST[BIND]}:$publish"
  [[ -n ${ST[DOCKER_NETWORK]:-} && (${ST[PROXY]} == traefik || ${ST[PROXY]} == existing) ]] && extra_net=1
  {
    cat <<EOF
# $(L "Erzeugt von fpp-control und bei jeder Änderung überschrieben." "Written by fpp-control and overwritten with every change.")
# $(L "Eigene Ergänzungen gehören in docker-compose.override.yml." "Put your own additions into docker-compose.override.yml.")
name: $PROJECT

services:
  fpp-control:
    image: $image
EOF
    [[ ${ST[IMAGE_MODE]} == build ]] && printf '    build: ./source\n'
    cat <<EOF
    restart: unless-stopped
    env_file: .env
    ports:
      - "$publish"
    volumes:
      - ./config:/app/config
      - ./data:/app/data
EOF
    if ((extra_net)); then printf '    networks:\n      - default\n      - proxy\n'; fi
    if [[ ${ST[PROXY]} == traefik ]]; then
      cat <<EOF
    labels:
      - traefik.enable=true
      - traefik.docker.network=${ST[DOCKER_NETWORK]}
      - traefik.http.routers.fpp-control.rule=Host(\`${ST[DOMAIN]}\`)
      - traefik.http.routers.fpp-control.entrypoints=${ST[TRAEFIK_ENTRYPOINT]}
      - traefik.http.routers.fpp-control.tls=true
EOF
      [[ -n ${ST[TRAEFIK_RESOLVER]:-} ]] && printf '      - traefik.http.routers.fpp-control.tls.certresolver=%s\n' "${ST[TRAEFIK_RESOLVER]}"
      cat <<EOF
      - traefik.http.routers.fpp-control.middlewares=fpp-control-ratelimit,fpp-control-compress
      - traefik.http.middlewares.fpp-control-ratelimit.ratelimit.average=1200
      - traefik.http.middlewares.fpp-control-ratelimit.ratelimit.period=1m
      - traefik.http.middlewares.fpp-control-ratelimit.ratelimit.burst=300
      - traefik.http.middlewares.fpp-control-compress.compress=true
      - traefik.http.services.fpp-control.loadbalancer.server.port=8000
EOF
    fi
    if caddy_in_docker; then
      cat <<EOF

  caddy:
    image: caddy:2
    restart: unless-stopped
    volumes:
      - ./caddy:/etc/caddy:ro
      - caddy_data:/data
      - caddy_config:/config
EOF
      [[ ${ST[PROXY]} == caddy ]] && printf '    ports:\n      - "80:80"\n      - "443:443"\n      - "443:443/udp"\n'
    fi
    if [[ ${ST[PROXY]} == cloudflare ]]; then
      cat <<EOF

  cloudflared:
    image: cloudflare/cloudflared:latest
    restart: unless-stopped
    command: tunnel --no-autoupdate run
    env_file: .env.tunnel
EOF
    fi
    ((extra_net)) && printf '\nnetworks:\n  proxy:\n    name: %s\n    external: true\n' "${ST[DOCKER_NETWORK]}"
    caddy_in_docker && printf '\nvolumes:\n  caddy_data:\n  caddy_config:\n'
  } >"$dir/docker-compose.yml"

  if [[ ${ST[PROXY]} == cloudflare && -n ${ST[TUNNEL_TOKEN]:-} ]]; then
    (umask 077; printf 'TUNNEL_TOKEN=%s\n' "${ST[TUNNEL_TOKEN]}" >"$dir/.env.tunnel")
  fi
  if caddy_in_docker; then
    mkdir -p "$dir/caddy"
    caddy_site fpp-control:8000 >"$dir/caddy/Caddyfile"
  fi
  return 0
}

# Gets the image of ST[VERSION]: ready-made if there is one for this CPU, else built here
fetch_image() {
  local want got out
  case $(uname -m) in
    x86_64) want=amd64 ;; aarch64 | arm64) want=arm64 ;; armv7* | armv6*) want=arm ;; *) want=$(uname -m) ;;
  esac
  ST[IMAGE_MODE]=pull
  say "Lade das Image $IMAGE:${ST[VERSION]} …" "Downloading the image $IMAGE:${ST[VERSION]} …"
  if out=$(docker pull -q "$IMAGE:${ST[VERSION]}" 2>&1); then
    got=$(docker image inspect --format '{{.Architecture}}' "$IMAGE:${ST[VERSION]}" 2>/dev/null)
    [[ $got == "$want" ]] && return 0
  elif [[ $out != *"no matching manifest"* ]]; then
    printf '%s\n' "$out" | tail -3
    err "Das Image ließ sich nicht laden." "The image could not be downloaded."
    return 1
  fi
  ST[IMAGE_MODE]=build
  say "Für diesen Rechner ($want) gibt es kein fertiges Image. Es wird hier gebaut, das kann einige Minuten dauern." \
    "There is no ready-made image for this machine ($want). It is built here, which can take a few minutes."
  download_source "${ST[VERSION]}" "${ST[DIR]}/source" || { err "Der Quellcode ließ sich nicht laden." "The source code could not be downloaded."; return 1; }
}

start_docker() {
  write_compose
  # Building needs the internet, so only when the image is not there yet.
  if [[ ${ST[IMAGE_MODE]} == build ]] && ! docker image inspect "$(app_image)" >/dev/null 2>&1; then
    dc build || return 1
  fi
  dc up -d --remove-orphans "$@" || return 1
  if caddy_in_docker; then # a changed Caddyfile alone does not restart Caddy
    dc restart caddy >/dev/null 2>&1
  fi
  return 0
}

# ───────────────────────────── systemd ─────────────────────────────

python_ok() { have "$1" && "$1" -c 'import sys; sys.exit(sys.version_info < (3, 11))' 2>/dev/null; }

find_python() {
  local p
  for p in python3 python3.14 python3.13 python3.12 python3.11; do python_ok "$p" && { command -v "$p"; return 0; }; done
  return 1
}

ensure_native() {
  if [[ ! -d /run/systemd/system ]]; then
    err "Die Installation ohne Docker braucht systemd." "The installation without Docker needs systemd."
    return 1
  fi
  local python
  if have apt-get; then
    say "Installiere Python und Hilfsprogramme …" "Installing Python and helpers …"
    apt_install python3 python3-venv libchromaprint-tools ca-certificates || return 1
  fi
  if ! python=$(find_python); then
    err "Python 3.11 oder neuer fehlt (gefunden: $(python3 --version 2>&1)). Nimm die Variante mit Docker oder ein neueres System." \
      "Python 3.11 or newer is missing (found: $(python3 --version 2>&1)). Use the variant with Docker or a newer system."
    return 1
  fi
  ST[PYTHON]=$python
  if ! id "$SERVICE_USER" >/dev/null 2>&1; then
    useradd --system --home-dir "${ST[DIR]}" --no-create-home --shell /usr/sbin/nologin "$SERVICE_USER" || return 1
  fi
}

# releases/<version> with its own venv; "current" points to the one in use
fetch_release() {
  local dir=${ST[DIR]} rel=${ST[DIR]}/releases/${ST[VERSION]}
  [[ -f $rel/.complete ]] && return 0
  say "Lade FPP Web Control ${ST[VERSION]} …" "Downloading FPP Web Control ${ST[VERSION]} …"
  download_source "${ST[VERSION]}" "$rel" || { err "Der Quellcode ließ sich nicht laden." "The source code could not be downloaded."; return 1; }
  say "Richte die Python-Umgebung ein …" "Setting up the Python environment …"
  if ! "${ST[PYTHON]}" -m venv "$rel/venv" || ! "$rel/venv/bin/pip" install -q --disable-pip-version-check -r "$rel/requirements.txt"; then
    rm -rf "$rel"
    err "Die Python-Pakete ließen sich nicht installieren." "The Python packages could not be installed."
    return 1
  fi
  rm -rf "$rel/data" "$rel/config"
  ln -s "$dir/data" "$rel/data"
  ln -s "$dir/config" "$rel/config"
  # docker-entrypoint.sh writes this file at every start; the rest stays read-only
  : >"$rel/config.js"
  chown "$SERVICE_USER:$SERVICE_USER" "$rel/config.js"
  : >"$rel/.complete"
}

write_launcher() {
  cat >"${ST[DIR]}/start.py" <<'PY'
"""Starts FPP Web Control without Docker (written by fpp-control).

Reads .env with the rules of Docker Compose, so both variants understand the
same file, and hands over to docker-entrypoint.sh of the release in use.
"""
import os
import re
import sys
from pathlib import Path

BASE = Path(__file__).resolve().parent
ESCAPES = {"n": "\n", "r": "\r", "t": "\t", "\\": "\\", '"': '"', "$": "$"}


def read_env(text):
    values = {}
    pattern = re.compile(
        r"""^[ \t]*(?:export[ \t]+)?([A-Za-z_]\w*)[ \t]*=[ \t]*"""
        r"""(?:'((?:\\'|[^'])*)'|"((?:\\.|[^"\\])*)"|([^\n]*))""",
        re.M | re.S | re.A,
    )
    for match in pattern.finditer(text.replace("\r\n", "\n")):
        key, single, double, plain = match.groups()
        if single is not None:
            value = single.replace("\\'", "'")
        elif double is not None:
            value = re.sub(r"\\(.)", lambda m: ESCAPES.get(m[1], m[0]), double, flags=re.S)
        else:
            value = re.split(r"(?:^|\s)#", plain, maxsplit=1)[0].strip()
        values[key] = value
    return values


env = dict(os.environ)
env.update(read_env((BASE / ".env").read_text(encoding="utf-8")))
release = (BASE / "current").resolve()
env["APP_CONFIG_PATH"] = str(BASE / "config" / "config.json")
env["PATH"] = f"{release / 'venv' / 'bin'}:{env.get('PATH', '/usr/bin:/bin')}"
env["PYTHONDONTWRITEBYTECODE"] = "1"
env["PYTHONUNBUFFERED"] = "1"
os.chdir(release)
# One worker on purpose: queue, scheduler and status live in process memory.
os.execvpe("sh", ["sh", "docker-entrypoint.sh", "gunicorn", "-b", sys.argv[1],
                  "--workers", "1", "--threads", "8", "app:app"], env)
PY
}

write_unit() {
  local caps=""
  ((ST[PORT] < 1024)) && caps="AmbientCapabilities=CAP_NET_BIND_SERVICE"
  cat >"$UNIT_FILE" <<EOF
# Written by fpp-control
[Unit]
Description=FPP Web Control
Documentation=https://github.com/$REPO
Wants=network-online.target
After=network-online.target

[Service]
User=$SERVICE_USER
Group=$SERVICE_USER
ExecStart=${ST[PYTHON]} "${ST[DIR]}/start.py" ${ST[BIND]}:${ST[PORT]}
Restart=always
RestartSec=5
UMask=0027
# gunicorn puts its control socket here
RuntimeDirectory=$UNIT_NAME
Environment=XDG_RUNTIME_DIR=/run/$UNIT_NAME
$caps
NoNewPrivileges=yes
PrivateTmp=yes
ProtectSystem=strict
ProtectHome=read-only
ReadWritePaths="${ST[DIR]}/data" "${ST[DIR]}/releases"

[Install]
WantedBy=multi-user.target
EOF
}

native_caddy() {
  local main=/etc/caddy/Caddyfile site=/etc/caddy/fpp-control.caddy fresh=0
  if [[ ${ST[PROXY]} != caddy ]]; then
    if [[ -f $site ]]; then # was used before, now switched off
      rm -f "$site"
      [[ -f $main ]] && sed -i '/^import fpp-control\.caddy$/d' "$main"
      systemctl reload-or-restart caddy >/dev/null 2>&1
    fi
    return 0
  fi
  if ! have caddy; then
    say "Installiere Caddy …" "Installing Caddy …"
    apt_install caddy || { err "Caddy ließ sich nicht installieren. Anleitung: https://caddyserver.com/docs/install" "Caddy could not be installed. Guide: https://caddyserver.com/docs/install"; return 1; }
    fresh=1
  fi
  mkdir -p /etc/caddy
  caddy_site "127.0.0.1:${ST[PORT]}" >"$site"
  if ((fresh)); then
    [[ -f $main ]] && mv "$main" "$main.orig" # only the welcome page of the package
    echo "import fpp-control.caddy" >"$main"
  elif ! grep -qx 'import fpp-control.caddy' "$main" 2>/dev/null; then
    printf '\nimport fpp-control.caddy\n' >>"$main"
  fi
  if ! caddy validate --config "$main" --adapter caddyfile >/dev/null 2>&1; then
    caddy validate --config "$main" --adapter caddyfile 2>&1 | tail -3
    err "Caddy meldet einen Fehler in seiner Konfiguration." "Caddy reports an error in its configuration."
    return 1
  fi
  systemctl enable caddy >/dev/null 2>&1
  systemctl reload-or-restart caddy
}

native_firewall() {
  have ufw && [[ $(LC_ALL=C ufw status 2>/dev/null) == *'Status: active'* ]] || return 0
  local ports=() p
  [[ ${ST[BIND]} == 0.0.0.0 ]] && ports+=("${ST[PORT]}")
  [[ ${ST[PROXY]} == caddy ]] && ports+=(80 443)
  for p in "${ports[@]}"; do
    grep -qE "^$p(/tcp)?[[:space:]]" <<<"$(ufw status)" && continue
    yesno "Die Firewall ufw ist aktiv. Port $p öffnen?" "The firewall ufw is active. Open port $p?" j && ufw allow "$p/tcp" >/dev/null
  done
  return 0
}

start_native() {
  ln -sfn "releases/${ST[VERSION]}" "${ST[DIR]}/current"
  write_launcher
  write_unit
  fix_permissions # files copied into data/ by hand belong to root
  native_caddy || return 1
  systemctl daemon-reload
  systemctl enable "$UNIT_NAME" >/dev/null 2>&1
  systemctl restart "$UNIT_NAME"
}

# ───────────────────────────── running the app ─────────────────────────────

fetch_app() { if [[ ${ST[MODE]} == docker ]]; then fetch_image; else fetch_release; fi; }
# start_app [compose options]: also applies changed settings
start_app() { if [[ ${ST[MODE]} == docker ]]; then start_docker "$@"; else start_native; fi; }

app_url() { printf 'http://127.0.0.1:%s' "${ST[PORT]}"; }
app_state() { curl -fsS -m 10 "$(app_url)/api/state" 2>/dev/null; }

wait_healthy() {
  local i
  printf '%s' "$(L "Warte auf die App " "Waiting for the app ")"
  for ((i = 0; i < 45; i++)); do
    if curl -fsS -m 3 "$(app_url)/health" >/dev/null 2>&1; then printf ' '; ok "läuft." "running."; return 0; fi
    printf '.'
    sleep 2
  done
  printf '\n'
  err "Die App antwortet nicht." "The app does not answer."
  return 1
}

# The app may see less than this machine does (names inside a container)
check_fpp() {
  local i
  [[ ${CFG[PREVIEW_MODE]:-false} == true ]] && return 0
  for ((i = 0; i < 8; i++)); do
    [[ $(app_state) =~ \"fppReachable\":\ ?true ]] && { ok "Die App erreicht den FPP." "The app reaches the FPP."; return 0; }
    sleep 2
  done
  warn "Die App erreicht den FPP unter ${CFG[FPP_BASE_URL]:-http://fpp.local} nicht. Ist er an? Sonst seine IP-Adresse eintragen: sudo fpp-control set FPP_BASE_URL http://…" \
    "The app cannot reach the FPP at ${CFG[FPP_BASE_URL]:-http://fpp.local}. Is it on? Otherwise enter its IP address: sudo fpp-control set FPP_BASE_URL http://…"
}

# Caddy and the tunnel run beside the app and can fail on their own
check_companions() {
  local name wanted=()
  [[ ${ST[MODE]} == docker ]] || return 0
  caddy_in_docker && wanted+=(caddy)
  [[ ${ST[PROXY]} == cloudflare ]] && wanted+=(cloudflared)
  for name in "${wanted[@]}"; do
    if [[ $(dc ps --format '{{.State}}' "$name" 2>/dev/null) == running ]]; then
      ok "$name läuft." "$name is running."
    else
      warn "$name läuft nicht richtig. Letzte Meldung:" "$name is not running properly. Last message:"
      dc logs --no-log-prefix --tail 2 "$name" 2>&1 | cut -c1-300
    fi
  done
}

show_logs() { # lines [follow]
  if [[ ${ST[MODE]} == docker ]]; then
    dc logs --no-log-prefix --tail "$1" ${2:+-f} fpp-control
  else
    journalctl -u "$UNIT_NAME" -n "$1" --no-pager -o cat ${2:+-f}
  fi
}

# A restart ends the queue, so ask first while something is playing
confirm_interrupt() {
  local state
  ((ASSUME_YES)) && return 0
  state=$(app_state) || return 0
  if ! grep -qE '"nowPlaying": ?null' <<<"$state" || ! grep -qE '"queue": ?\[\]' <<<"$state"; then
    warn "Gerade läuft etwas oder es warten Wünsche. Ein Neustart leert die Warteschlange." \
      "Something is playing or requests are waiting. A restart empties the queue."
    yesno "Trotzdem weitermachen?" "Continue anyway?" n
    return
  fi
}

apply_changes() {
  confirm_interrupt || return 1
  save_state
  start_app && wait_healthy && return 0
  show_logs 15
  return 1
}

do_restart() {
  confirm_interrupt || return 1
  say "Starte neu …" "Restarting …"
  # Recreate the container: "docker compose restart" would not read .env again.
  start_app --force-recreate && wait_healthy
}

do_stop() {
  confirm_interrupt || return 1
  if [[ ${ST[MODE]} == docker ]]; then dc stop; else systemctl stop "$UNIT_NAME"; fi && ok "App gestoppt." "App stopped."
}

is_running() {
  if [[ ${ST[MODE]} == docker ]]; then
    [[ -n $(dc ps -q --status running fpp-control 2>/dev/null) ]]
  else
    systemctl is-active -q "$UNIT_NAME"
  fi
}

public_url() {
  case ${ST[PROXY]} in
    none) printf 'http://%s:%s' "$(lan_ip)" "${ST[PORT]}" ;;
    *) printf 'https://%s' "${ST[DOMAIN]}" ;;
  esac
}

mode_name() { if [[ ${ST[MODE]} == docker ]]; then printf 'Docker'; else L "ohne Container (systemd)" "without container (systemd)"; fi; }

proxy_name() {
  case ${ST[PROXY]} in
    none) L "keiner" "none" ;;
    caddy) printf 'Caddy' ;;
    cloudflare) printf 'Cloudflare Tunnel' ;;
    traefik) printf 'Traefik (%s)' "$(L vorhanden existing)" ;;
    existing) L "vorhandener" "existing one" ;;
  esac
}

show_status() {
  local state
  title "Status" "Status"
  row 14 "$(L Version version)" "${ST[VERSION]}"
  row 14 "$(L Variante variant)" "$(mode_name)"
  row 14 "$(L Ordner folder)" "${ST[DIR]}"
  row 14 "Reverse Proxy" "$(proxy_name)"
  row 14 "$(L Adresse address)" "$(public_url)"
  [[ ${ST[PROXY]} != none && ${ST[BIND]} == 0.0.0.0 ]] && row 14 "$(L Heimnetz "home network")" "http://$(lan_ip):${ST[PORT]}"
  printf '\n'
  if ! is_running; then err "Die App läuft nicht." "The app is not running."; return 1; fi
  if ! state=$(app_state); then err "Die App läuft, antwortet aber nicht." "The app is running but does not answer."; return 1; fi
  ok "Die App läuft." "The app is running."
  if [[ ${CFG[PREVIEW_MODE]:-false} == true ]]; then
    warn "Vorschau mit Beispieldaten, es wird kein FPP gesteuert." "Preview with sample data, no FPP is controlled."
  elif grep -qE '"fppReachable": ?true' <<<"$state"; then
    ok "Der FPP ist erreichbar (${CFG[FPP_BASE_URL]:-http://fpp.local})." "The FPP can be reached (${CFG[FPP_BASE_URL]:-http://fpp.local})."
  else
    warn "Der FPP ist nicht erreichbar (${CFG[FPP_BASE_URL]:-http://fpp.local})." "The FPP cannot be reached (${CFG[FPP_BASE_URL]:-http://fpp.local})."
  fi
  if grep -qE '"nowPlaying": ?null' <<<"$state"; then say "  Gerade läuft nichts." "  Nothing is playing."; else say "  Gerade läuft eine Show oder ein Wunsch." "  A show or request is playing."; fi
  if grep -qE '"manualMode": ?true' <<<"$state"; then warn "Handbetrieb ist an: Die App startet nichts." "Manual mode is on: the app starts nothing."; fi
  check_companions
  return 0
}

show_links() {
  local base token=${CFG[CONTROL_TOKEN]:-}
  if [[ -z $token ]]; then
    say "Die Links sind aus. Einrichten: Einstellungen → Betriebsarten." "The links are off. Set them up: Settings → Modes."
    return
  fi
  base="$(public_url)/api/control"
  title "Umschalt-Links (geheim halten)" "Switch links (keep them secret)"
  printf '%-28s %s\n' \
    "$(L "Handbetrieb an" "Manual mode on")" "$base/off?token=$token" \
    "$(L "Handbetrieb aus" "Manual mode off")" "$base/on?token=$token" \
    "$(L "Testmodus an" "Test mode on")" "$base/test/on?token=$token" \
    "$(L "Testmodus aus" "Test mode off")" "$base/test/off?token=$token" \
    "$(L "Veranstaltung an" "Event mode on")" "$base/event/on?token=$token" \
    "$(L "Veranstaltung aus" "Event mode off")" "$base/event/off?token=$token"
}

# What is left to do outside this machine
proxy_notes() {
  local target
  case ${ST[PROXY]} in
    none)
      say "Die Seite ist nur im Heimnetz erreichbar. Wege ins Internet: sudo fpp-control → Netzwerk, oder" "The page is only reachable in your home network. Ways to the internet: sudo fpp-control → Network, or"
      say "  https://github.com/$REPO/blob/main/docs/internet-access.de.md" "  https://github.com/$REPO/blob/main/docs/internet-access.md"
      ;;
    caddy)
      say "Am Router noch nötig: TCP 80 und 443 an diesen Rechner ($(lan_ip)) freigeben. ${ST[DOMAIN]} muss auf deinen Anschluss zeigen." \
        "Still needed at the router: forward TCP 80 and 443 to this machine ($(lan_ip)). ${ST[DOMAIN]} must point to your connection."
      say "Das HTTPS-Zertifikat holt Caddy dann von selbst." "Caddy then gets the HTTPS certificate by itself."
      ;;
    cloudflare)
      target="fpp-control:8000"
      caddy_in_docker && target="caddy:80"
      say "Bei Cloudflare noch nötig: im Tunnel einen „Public Hostname“ anlegen:" "Still needed at Cloudflare: add a \"Public Hostname\" to the tunnel:"
      printf '  Hostname: %s\n  Service:  HTTP  %s\n' "${ST[DOMAIN]}" "$target"
      ;;
    traefik)
      say "Traefik findet die App über ihre Labels im Netzwerk ${ST[DOCKER_NETWORK]}." "Traefik finds the app by its labels in the network ${ST[DOCKER_NETWORK]}."
      [[ -n ${ST[FALCONBEAT]:-} ]] && say "FalconBeat braucht einen eigenen Router: https://github.com/$REPO/blob/main/deploy/README.de.md" "FalconBeat needs its own router: https://github.com/$REPO/blob/main/deploy/README.md"
      ;;
    existing)
      if [[ -n ${ST[DOCKER_NETWORK]:-} ]]; then target="fpp-control:8000"
      elif [[ ${ST[BIND]} == 127.0.0.1 ]]; then target="127.0.0.1:${ST[PORT]}"
      else target="$(lan_ip):${ST[PORT]}"; fi
      say "In deinem Reverse Proxy ${ST[DOMAIN]} an dieses Ziel weiterleiten: http://$target" "In your reverse proxy forward ${ST[DOMAIN]} to this target: http://$target"
      say "Er muss den Header X-Forwarded-For setzen. Beispiele (Caddy und nginx) stehen in ${ST[DIR]}/proxy-example.txt" \
        "It has to set the header X-Forwarded-For. Examples (Caddy and nginx) are in ${ST[DIR]}/proxy-example.txt"
      {
        printf '# Caddy\n'
        caddy_site "$target"
        printf '\n# nginx (server { ... })\n'
        [[ -n ${ST[FALCONBEAT]:-} ]] && cat <<EOF
location /falconbeat/ws {
    proxy_pass http://${ST[FALCONBEAT]}/ws;
    proxy_http_version 1.1;
    proxy_set_header Upgrade \$http_upgrade;
    proxy_set_header Connection "upgrade";
    proxy_read_timeout 1h;
}
location /falconbeat/media/ {
    limit_except GET { deny all; }
    proxy_pass http://${ST[FALCONBEAT]}/media/;
}
EOF
        cat <<EOF
location / {
    proxy_pass http://$target;
    proxy_set_header Host \$host;
    proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto \$scheme;
}
EOF
      } >"${ST[DIR]}/proxy-example.txt"
      ;;
  esac
}

# ───────────────────────────── backup ─────────────────────────────

backup() {
  local dir=${ST[DIR]} file files=(.env config data) old
  file="$dir/backups/fpp-control-$(date +%Y%m%d-%H%M%S).tar.gz"
  mkdir -p "$dir/backups" && chmod 700 "$dir/backups"
  [[ -f $dir/.env.tunnel ]] && files+=(.env.tunnel)
  [[ -f $dir/docker-compose.override.yml ]] && files+=(docker-compose.override.yml)
  (umask 077; tar -czf "$file" -C "$dir" "${files[@]}") || { rm -f "$file"; err "Die Sicherung ist fehlgeschlagen." "The backup failed."; return 1; }
  while IFS= read -r old; do rm -f "$old"; done < <(ls -1t "$dir"/backups/fpp-control-*.tar.gz | tail -n +$((KEEP_BACKUPS + 1)))
  ok "Sicherung: $file" "Backup: $file"
}

restore() {
  local dir=${ST[DIR]} file=${1-} files=() names=()
  if [[ -z $file ]]; then
    mapfile -t files < <(ls -1t "$dir"/backups/fpp-control-*.tar.gz 2>/dev/null)
    ((${#files[@]})) || { say "Es gibt noch keine Sicherung." "There is no backup yet."; return 0; }
    names=("$(L Abbrechen Cancel)" "${files[@]##*/}")
    choose "Welche Sicherung zurückspielen?" "Which backup do you want to restore?" 1 "${names[@]}"
    ((ANS == 1)) && return 0
    file=${files[ANS - 2]}
  fi
  tar -tzf "$file" .env >/dev/null 2>&1 || { err "Das ist keine Sicherung von fpp-control: $file" "This is not a backup of fpp-control: $file"; return 1; }
  yesno "Einstellungen und Statistik durch den Stand aus der Sicherung ersetzen?" "Replace settings and statistics by the state in the backup?" n || return 0
  confirm_interrupt || return 1
  backup || return 1
  if [[ ${ST[MODE]} == docker ]]; then dc stop >/dev/null 2>&1; else systemctl stop "$UNIT_NAME"; fi
  rm -rf "$dir/data" "$dir/config"
  if ! tar -xzf "$file" -C "$dir"; then err "Das Zurückspielen ist fehlgeschlagen." "Restoring failed."; return 1; fi
  load_cfg
  fix_permissions
  start_app --force-recreate && wait_healthy && ok "Sicherung zurückgespielt." "Backup restored."
}

# ───────────────────────────── update ─────────────────────────────

do_update() { # [version] [--no-self]
  local version="" old=${ST[VERSION]} old_image=${ST[IMAGE_MODE]:-} arg newest d
  local self=1
  for arg in "$@"; do if [[ $arg == --no-self ]]; then self=0; else version=$arg; fi; done
  if ((self)) && update_tool; then
    ok "fpp-control selbst wurde aktualisiert." "fpp-control itself was updated."
    ((ASSUME_YES)) && set -- "$@" --yes
    exec "$TOOL" update "$@" --no-self
  fi
  say "Suche nach Updates …" "Looking for updates …"
  if [[ -z $version ]]; then
    version=$(latest_version) || { err "GitHub ist nicht erreichbar." "GitHub cannot be reached."; return 1; }
    if [[ $version == "$old" ]]; then ok "$old ist aktuell." "$old is up to date."; return 0; fi
    newest=$(printf '%s\n%s\n' "$old" "$version" | sort -V | tail -1)
    if [[ $newest == "$old" ]]; then ok "$old ist neuer als das letzte Release $version." "$old is newer than the latest release $version."; return 0; fi
  else
    [[ $version == v* ]] || version="v$version"
    [[ $version =~ ^v[0-9]+(\.[0-9]+)*([.-][A-Za-z0-9]+)*$ ]] || { err "Ungültige Version: $version" "Invalid version: $version"; return 1; }
    [[ $version == "$old" ]] && { ok "$old ist schon installiert." "$old is already installed."; return 0; }
  fi
  printf '\n  %s → %s%s%s\n  https://github.com/%s/releases/tag/%s\n\n' "$old" "$C_B" "$version" "$C_0" "$REPO" "$version"
  yesno "Jetzt auf $version wechseln?" "Switch to $version now?" j || return 0

  # The image in use stays for going back, the one before it can go.
  local old_name=""
  [[ ${ST[MODE]} == docker ]] && old_name=$(app_image)

  # Get everything first, so the running app is only interrupted briefly.
  ST[VERSION]=$version
  if [[ ${ST[MODE]} == native ]] && ! ensure_native || ! fetch_app; then
    ST[VERSION]=$old ST[IMAGE_MODE]=$old_image
    err "Update abgebrochen, $old läuft unverändert weiter." "Update cancelled, $old keeps running."
    return 1
  fi
  if ! confirm_interrupt || ! backup; then
    ST[VERSION]=$old ST[IMAGE_MODE]=$old_image
    return 1
  fi
  if start_app && wait_healthy; then
    if [[ ${ST[MODE]} == native ]]; then # keep the new and the previous release
      for d in "${ST[DIR]}"/releases/*; do [[ ${d##*/} == "$version" || ${d##*/} == "$old" ]] || rm -rf "$d"; done
    else
      [[ -n ${ST[PREVIOUS_IMAGE]:-} && ${ST[PREVIOUS_IMAGE]} != "$(app_image)" ]] && docker image rm "${ST[PREVIOUS_IMAGE]}" >/dev/null 2>&1
      ST[PREVIOUS_IMAGE]=$old_name
    fi
    save_state
    ok "FPP Web Control läuft jetzt in Version $version." "FPP Web Control is now running version $version."
    return 0
  fi
  show_logs 15
  warn "Mit $version startet die App nicht. Ich gehe zurück auf $old." "The app does not start with $version. Going back to $old."
  ST[VERSION]=$old ST[IMAGE_MODE]=$old_image
  start_app && wait_healthy
  return 1
}

# ───────────────────────────── uninstall ─────────────────────────────

do_uninstall() {
  local dir=${ST[DIR]} word
  title "Deinstallieren" "Uninstall"
  yesno "FPP Web Control wirklich von diesem Rechner entfernen?" "Really remove FPP Web Control from this machine?" n || return 1
  if [[ ${ST[MODE]} == docker ]]; then
    dc down --remove-orphans || return 1
  else
    systemctl disable --now "$UNIT_NAME" >/dev/null 2>&1
    rm -f "$UNIT_FILE"
    systemctl daemon-reload
    ST[PROXY]=none
    native_caddy
    rm -rf "$dir/releases" "$dir/current" "$dir/start.py"
  fi
  ok "Die App ist entfernt." "The app is removed."
  word=$(L löschen delete)
  say "Einstellungen, Statistik und Sicherungen liegen noch in $dir." "Settings, statistics and backups are still in $dir."
  ANS=""
  if [[ -t 0 ]]; then
    ask "Auch diese endgültig löschen? Dann „$word“ eingeben, sonst Enter." "Delete them for good as well? Then enter \"$word\", otherwise Enter."
  fi
  if [[ $ANS == "$word" && -f $dir/.fpp-control ]]; then
    rm -rf "$dir"
    ok "$dir ist gelöscht." "$dir is deleted."
  fi
  id "$SERVICE_USER" >/dev/null 2>&1 && userdel "$SERVICE_USER" 2>/dev/null
  rm -f "$STATE_FILE" "$TOOL"
  ok "Fertig. Docker, Python und Caddy selbst bleiben installiert." "Done. Docker, Python and Caddy themselves stay installed."
}

# ───────────────────────────── installation ─────────────────────────────

wiz_variant() {
  title "Variante" "Variant"
  local def=1
  [[ ${ST[MODE]:-} == native ]] && def=2
  choose "Wie soll die App laufen?" "How should the app run?" "$def" \
    "$(L "Mit Docker (empfohlen): in einem Container, getrennt vom übrigen System" "With Docker (recommended): in a container, separate from the rest of the system")" \
    "$(L "Ohne Container: direkt als Systemdienst (braucht Python 3.11 oder neuer)" "Without a container: directly as a system service (needs Python 3.11 or newer)")"
  if ((ANS == 1)); then ST[MODE]=docker; else ST[MODE]=native; fi
  printf '\n'
  while :; do
    ask "Ordner für App, Einstellungen und Daten" "Folder for the app, settings and data" "${ST[DIR]:-/opt/fpp-web-control}"
    ANS=${ANS%/}
    if ! [[ $ANS =~ ^/[A-Za-z0-9._/-]+/[A-Za-z0-9._-]+$ && $ANS != *..* ]]; then
      warn "Bitte einen vollständigen Pfad ohne Leerzeichen, z. B. /opt/fpp-web-control." "Please a full path without spaces, e.g. /opt/fpp-web-control."
    elif [[ -d $ANS && ! -f $ANS/.fpp-control && -n $(ls -A "$ANS" 2>/dev/null) ]]; then
      warn "$ANS gibt es schon und ist nicht leer. Bitte einen anderen Ordner nehmen." "$ANS already exists and is not empty. Please take another folder."
    else
      break
    fi
  done
  ST[DIR]=$ANS
}

summary() {
  title "Zusammenfassung" "Summary"
  local k
  row 34 "$(L Variante Variant)" "$(mode_name)"
  row 34 "$(L Ordner Folder)" "${ST[DIR]}"
  row 34 "Reverse Proxy" "$(proxy_name)"
  row 34 "$(L Adresse Address)" "$(public_url)"
  row 34 "Port" "${ST[PORT]}"
  printf '\n'
  for k in "${KEYS[@]}"; do
    [[ -n ${CFG[$k]:-} ]] && row 34 "${K_LABEL[$k]}" "$(display_value "$k")"
  done
  printf '\n'
}

# Two instances would both switch the same FPP
warn_other_instance() {
  have docker || return 0
  local others
  others=$(docker ps --format '{{.Names}} {{.Image}} {{.Label "com.docker.compose.project"}}' 2>/dev/null | grep fpp-web-control | grep -v " $PROJECT\$" | cut -d' ' -f1)
  [[ -z $others ]] && return 0
  warn "Hier läuft schon FPP Web Control, das nicht von fpp-control verwaltet wird: ${others//$'\n'/, }" \
    "FPP Web Control is already running here but not managed by fpp-control: ${others//$'\n'/, }"
  say "Zwei Instanzen würden denselben FPP steuern. Beende die alte, bevor du die neue benutzt." \
    "Two instances would control the same FPP. Stop the old one before you use the new one."
  yesno "Trotzdem fortfahren?" "Continue anyway?" n
}

do_install() {
  local step
  case ${LC_ALL:-${LC_MESSAGES:-${LANG:-}}} in de*) UI=de; step=1 ;; "" | C* | POSIX) step=1 ;; *) UI=en; step=2 ;; esac
  [[ -n ${ST[UI]:-} ]] && { UI=${ST[UI]}; [[ $UI == en ]] && step=2; }
  printf '\n%s%s🎄 FPP Web Control%s\n\n' "$C_B" "$C_G" "$C_0"
  choose "Sprache / Language" "Sprache / Language" "$step" Deutsch English
  if ((ANS == 1)); then UI=de; else UI=en; fi
  ST[UI]=$UI
  define_settings
  printf '\n'
  say "Willkommen! Ich stelle dir jetzt ein paar Fragen und richte dann alles ein." "Welcome! I will ask you a few questions and then set everything up."
  hint "Enter übernimmt den Vorschlag in [Klammern], ein einzelnes - leert ihn. Die App wird erst nach deiner Bestätigung am Ende eingerichtet." \
    "Enter takes the suggestion in [brackets], a single - empties it. The app is only set up after you confirm at the end."

  need_command curl curl
  warn_other_instance || exit 1

  if [[ -n ${ST[DIR]:-} && -f ${ST[DIR]}/.env ]]; then
    load_cfg # an earlier attempt: its answers become the suggestions
  elif [[ -f $PWD/.env ]] && grep -q '^FPP_BASE_URL=' "$PWD/.env"; then
    say "In $PWD liegt eine .env einer früheren Installation." "There is an .env of an earlier installation in $PWD."
    yesno "Ihre Einstellungen als Vorschläge übernehmen?" "Use its settings as suggestions?" j && parse_env "$PWD/.env" CFG
  fi

  wiz_variant
  if ((${#CFG[@]} == 0)) && [[ -f ${ST[DIR]}/.env ]]; then
    load_cfg # left over from an uninstall that kept the settings
    ok "Frühere Einstellungen in ${ST[DIR]} gefunden, sie dienen als Vorschläge." "Found earlier settings in ${ST[DIR]}, they serve as suggestions."
  fi
  if [[ ${ST[MODE]} == docker ]]; then
    ensure_docker || die "Ohne Docker geht diese Variante nicht. Du kannst neu starten und die Variante ohne Container wählen." \
      "This variant needs Docker. You can start again and choose the variant without a container."
  elif [[ ! -d /run/systemd/system ]]; then
    die "Die Variante ohne Container braucht systemd." "The variant without a container needs systemd."
  fi
  wiz_site
  wiz_fpp
  wiz_times
  wiz_subtitle
  wiz_access
  wiz_network
  wiz_optional

  while :; do
    summary
    choose "Alles richtig?" "Everything correct?" 1 \
      "$(L "Ja, jetzt installieren" "Yes, install now")" \
      "$(L "Seite ändern" "Change the page")" \
      "$(L "FPP und Shows ändern" "Change FPP and shows")" \
      "$(L "Showzeiten ändern" "Change the show times")" \
      "$(L "Untertitel ändern" "Change the subtitle")" \
      "$(L "Zugangsschutz ändern" "Change the access protection")" \
      "$(L "Port und Reverse Proxy ändern" "Change port and reverse proxy")" \
      "$(L "Optionale Funktionen ändern" "Change optional features")" \
      "$(L "Abbrechen, nichts installieren" "Cancel, install nothing")"
    case $ANS in
      1) break ;;
      2) wiz_site ;; 3) wiz_fpp ;; 4) wiz_times ;; 5) wiz_subtitle ;; 6) wiz_access ;; 7) wiz_network ;; 8) wiz_optional ;;
      9) say "Abgebrochen, es wurde nichts eingerichtet." "Cancelled, nothing was set up."; exit 0 ;;
    esac
  done

  title "Installation" "Installation"
  ST[VERSION]=$(latest_version) || die "GitHub ist nicht erreichbar. Bitte die Internetverbindung prüfen." "GitHub cannot be reached. Please check the internet connection."
  mkdir -p "${ST[DIR]}/config" "${ST[DIR]}/data" && : >"${ST[DIR]}/.fpp-control" || die "Der Ordner ${ST[DIR]} lässt sich nicht anlegen." "The folder ${ST[DIR]} cannot be created."
  if [[ ${ST[MODE]} == native ]]; then ensure_native || exit 1; fi
  save_cfg
  ST[INSTALLED]=0
  save_state
  if ! install_tool; then warn "Der Befehl fpp-control ließ sich nicht einrichten." "The command fpp-control could not be set up."; fi
  if ! fetch_app || ! start_app; then
    die "Die Installation ist fehlgeschlagen. Deine Antworten sind gespeichert: einfach noch einmal starten." \
      "The installation failed. Your answers are saved: just start it again."
  fi
  ST[INSTALLED]=1
  save_state
  [[ ${ST[MODE]} == native ]] && native_firewall
  if ! wait_healthy; then
    show_logs 20
    die "Die App ist installiert, startet aber nicht richtig. Hilfe: sudo fpp-control" "The app is installed but does not start properly. Help: sudo fpp-control"
  fi

  check_fpp
  check_companions

  title "🎄 Fertig!" "🎄 Done!"
  say "Deine Seite:  $(public_url)" "Your page:  $(public_url)"
  [[ ${ST[PROXY]} != none && ${ST[BIND]} == 0.0.0.0 ]] && say "Im Heimnetz:  http://$(lan_ip):${ST[PORT]}" "At home:  http://$(lan_ip):${ST[PORT]}"
  printf '\n'
  proxy_notes
  printf '\n'
  say "Verwalten (Einstellungen, Updates, Neustart):  ${C_B}sudo fpp-control${C_0}" "Manage it (settings, updates, restart):  ${C_B}sudo fpp-control${C_0}"
}

# ───────────────────────────── admin menu ─────────────────────────────

offer_apply() {
  ((CFG_DIRTY)) || return 0
  save_cfg
  ok "Gespeichert." "Saved."
  if yesno "Jetzt übernehmen? Die App startet dafür kurz neu." "Apply now? The app restarts briefly." j; then
    apply_changes
  else
    say "Die Änderungen gelten nach dem nächsten Neustart." "The changes apply after the next restart."
  fi
}

menu_group() {
  local g=$1 keys=() k i wizard=""
  for k in "${KEYS[@]}"; do [[ ${K_GROUP[$k]} == "$g" ]] && keys+=("$k"); done
  case $g in access | donate | social | notify | modes | audio) wizard=wiz_$g ;; esac
  while :; do
    printf '\n%s%s── %s ──%s\n\n' "$C_B" "$C_C" "${G_LABEL[$g]}" "$C_0"
    for ((i = 0; i < ${#keys[@]}; i++)); do
      printf '  %s%2d)%s ' "$C_C" $((i + 1)) "$C_0"
      row 36 "${K_LABEL[${keys[i]}]}" "$(display_value "${keys[i]}")"
    done
    printf '\n'
    [[ -n $wizard ]] && printf '  %s a)%s %s\n' "$C_C" "$C_0" "$(L "Geführt einrichten" "Guided setup")"
    printf '  %s 0)%s %s\n' "$C_C" "$C_0" "$(L Zurück Back)"
    read_line "  > "
    case ${ANS,,} in
      0 | "" | q) return ;;
      a) [[ -n $wizard ]] && { $wizard; [[ $g == audio ]] && { save_state; CFG_DIRTY=1; }; } ;;
      *)
        if [[ $ANS =~ ^[0-9]{1,2}$ ]] && ((10#$ANS <= ${#keys[@]})); then
          k=${keys[10#$ANS - 1]}
          printf '\n'
          hint "$k. Enter = so lassen, - = leeren, standard = zurücksetzen" "$k. Enter = keep, - = empty, default = reset"
          edit_setting "$k"
        fi
        ;;
    esac
  done
}

# ask_setting plus "standard" to go back to the default
edit_setting() {
  local key=$1 had=${CFG[$1]+x} old=${CFG[$1]-} dirty=$CFG_DIRTY
  warn_config_json "$key"
  case ${K_TYPE[$key]} in
    bool | playlist | effect | model) ask_setting "$key" ;;
    *)
      [[ -n ${K_HELP[$key]} ]] && hint "${K_HELP[$key]}"
      while :; do
        ask "${K_LABEL[$key]}" "${K_LABEL[$key]}" "$(if [[ -n $had ]]; then printf '%s' "${old//$'\n'/\\n}"; else printf '%s' "${K_DEF[$key]}"; fi)"
        if [[ ${ANS,,} == standard || ${ANS,,} == default ]] || { [[ -z $ANS ]] && ! may_be_empty "$key"; }; then
          unset_cfg "$key"
          return
        fi
        [[ -z $had && $ANS == "${K_DEF[$key]}" ]] && return # Enter on a default changes nothing
        validate "${K_TYPE[$key]}" "$(normalize_setting "$key" "$ANS")" && break
        warn "$ERR"
      done
      set_cfg "$key" "$ANS"
      ;;
  esac
  # Enter on the shown default is not a change.
  if [[ -z $had && ${CFG[$key]-} == "${K_DEF[$key]}" ]]; then unset "CFG[$key]"; CFG_DIRTY=$dirty; fi
  [[ $key == FPP_BASE_URL ]] && { fix_fpp_url_for_docker; FPP_LOADED=""; }
  return 0
}

menu_settings() {
  local opts=() g
  load_cfg
  while :; do
    title "Einstellungen" "Settings"
    opts=()
    for g in "${GROUPS_[@]}"; do opts+=("${G_LABEL[$g]}"); done
    opts+=("$(L "Fertig" "Done")")
    choose "Was möchtest du ändern?" "What do you want to change?" "${#opts[@]}" "${opts[@]}"
    ((ANS == ${#opts[@]})) && break
    menu_group "${GROUPS_[ANS - 1]}"
  done
  offer_apply
}

menu_network() {
  local k
  local -A before=()
  for k in "${!ST[@]}"; do before[$k]=${ST[$k]}; done
  load_cfg
  if [[ ${ST[PROXY]} == cloudflare && -f ${ST[DIR]}/.env.tunnel ]]; then
    local -A tunnel=()
    parse_env "${ST[DIR]}/.env.tunnel" tunnel
    ST[TUNNEL_TOKEN]=${tunnel[TUNNEL_TOKEN]:-}
  fi
  wiz_network
  [[ ${ST[PROXY]} == none && -n ${ST[FALCONBEAT]:-} ]] && wiz_audio
  printf '\n'
  if yesno "Jetzt übernehmen? Die App startet dafür kurz neu." "Apply now? The app restarts briefly." j; then
    save_cfg
    if apply_changes; then
      [[ ${ST[MODE]} == native ]] && native_firewall
      printf '\n'
      check_companions
      ok "Die Seite: $(public_url)" "The page: $(public_url)"
      proxy_notes
      return 0
    fi
  fi
  ST=()
  for k in "${!before[@]}"; do ST[$k]=${before[$k]}; done
  load_cfg
  save_state
  say "Netzwerk-Einstellungen bleiben wie bisher." "The network settings stay as they were."
}

follow_logs() {
  hint "Beenden mit Strg+C." "Stop with Ctrl+C."
  trap : INT
  show_logs 100 follow
  trap on_interrupt INT
  return 0
}

main_menu() {
  local state
  while :; do
    if is_running; then state="${C_G}$(L läuft running)${C_0}"; else state="${C_R}$(L gestoppt stopped)${C_0}"; fi
    printf '\n%s%s🎄 FPP Web Control%s  %s · %s · %s\n   %s\n\n' "$C_B" "$C_G" "$C_0" "${ST[VERSION]}" "$(mode_name)" "$state" "$(public_url)"
    choose "Was möchtest du tun?" "What do you want to do?" 1 \
      "$(L "Status anzeigen" "Show the status")" \
      "$(L "Einstellungen ändern" "Change settings")" \
      "$(L "App neu starten" "Restart the app")" \
      "$(L "Nach Updates suchen und einspielen" "Look for updates and install them")" \
      "$(L "Protokoll ansehen (Fehlersuche)" "View the log (troubleshooting)")" \
      "$(L "Netzwerk: Port, Domain, Reverse Proxy" "Network: port, domain, reverse proxy")" \
      "$(L "Umschalt-Links für die Betriebsarten" "Switch links for the modes")" \
      "$(L "Sicherung erstellen" "Create a backup")" \
      "$(L "Sicherung zurückspielen" "Restore a backup")" \
      "$(L "App stoppen" "Stop the app")" \
      "$(L "Deinstallieren" "Uninstall")" \
      "$(L "Beenden" "Quit")"
    printf '\n'
    case $ANS in
      1) show_status; pause ;;
      2) menu_settings ;;
      3) do_restart; pause ;;
      4) do_update; pause ;;
      5) follow_logs ;;
      6) menu_network; pause ;;
      7) show_links; pause ;;
      8) backup; pause ;;
      9) restore; pause ;;
      10) do_stop; pause ;;
      11) do_uninstall && exit 0 ;;
      12) exit 0 ;;
    esac
    load_state
    load_cfg
  done
}

# ───────────────────────────── command line ─────────────────────────────

usage() {
  if [[ $UI == de ]]; then
    cat <<'EOF'
FPP Web Control – Installation und Verwaltung

  sudo fpp-control                       Menü (beim ersten Mal: Installation)
  sudo fpp-control status                Zustand der App und des FPP
  sudo fpp-control config                Einstellungen ändern
  sudo fpp-control get [NAME]            eine oder alle Einstellungen zeigen
  sudo fpp-control set NAME WERT         eine Einstellung ändern und übernehmen
  sudo fpp-control unset NAME            eine Einstellung auf den Standard setzen
  sudo fpp-control network               Port, Domain und Reverse Proxy
  sudo fpp-control update [VERSION]      Update einspielen (oder eine bestimmte Version)
  sudo fpp-control start | stop | restart
  sudo fpp-control logs [-f]             Protokoll zeigen (-f = fortlaufend)
  sudo fpp-control links                 Umschalt-Links der Betriebsarten
  sudo fpp-control backup                Sicherung erstellen
  sudo fpp-control restore [DATEI]       Sicherung zurückspielen
  sudo fpp-control uninstall             App entfernen

  -y, --yes   Rückfragen mit Ja beantworten

Anleitung: https://github.com/TimUx/fpp-web-control/blob/main/docs/installation.de.md
EOF
  else
    cat <<'EOF'
FPP Web Control – installation and administration

  sudo fpp-control                       menu (first time: installation)
  sudo fpp-control status                state of the app and the FPP
  sudo fpp-control config                change settings
  sudo fpp-control get [NAME]            show one or all settings
  sudo fpp-control set NAME VALUE        change a setting and apply it
  sudo fpp-control unset NAME            set a setting back to its default
  sudo fpp-control network               port, domain and reverse proxy
  sudo fpp-control update [VERSION]      install the update (or a certain version)
  sudo fpp-control start | stop | restart
  sudo fpp-control logs [-f]             show the log (-f = keep following)
  sudo fpp-control links                 switch links of the modes
  sudo fpp-control backup                create a backup
  sudo fpp-control restore [FILE]        restore a backup
  sudo fpp-control uninstall             remove the app

  -y, --yes   answer questions with yes

Guide: https://github.com/TimUx/fpp-web-control/blob/main/docs/installation.md
EOF
  fi
}

cmd_get() {
  local k
  if (($#)); then
    [[ -n ${K_TYPE[$1]:-} ]] || die "Unbekannte Einstellung: $1" "Unknown setting: $1"
    printf '%s\n' "${CFG[$1]-${K_DEF[$1]}}"
    return
  fi
  for k in "${KEYS[@]}"; do printf '%-32s %s\n' "$k" "$(display_value "$k")"; done
}

cmd_set() {
  local key=$1
  [[ -n ${K_TYPE[$key]:-} ]] || die "Unbekannte Einstellung: $key (Liste: fpp-control get)" "Unknown setting: $key (list: fpp-control get)"
  warn_config_json "$key"
  if (($# < 2)); then
    unset_cfg "$key"
  else
    validate "${K_TYPE[$key]}" "$(normalize_setting "$key" "$2")" || die "$ERR"
    set_cfg "$key" "$ANS"
  fi
  ((CFG_DIRTY)) || { say "Keine Änderung." "No change."; return 0; }
  save_cfg
  ok "$key: $(display_value "$key")"
  apply_changes
}

on_interrupt() { printf '\n'; say "Abgebrochen." "Cancelled."; exit 130; }

# Runs this script again as root; a piped script is downloaded for that
become_root() {
  local self=${BASH_SOURCE[0]:-} tmp
  have sudo || die "Bitte als root starten." "Please run this as root."
  if [[ ! -f $self ]]; then
    tmp=$(mktemp) && curl -fsSL "$SCRIPT_URL" -o "$tmp" && check_tool "$tmp" || die "Download fehlgeschlagen." "Download failed."
    self=$tmp
  fi
  exec sudo bash "$self" "$@"
}

main() {
  local args=() arg cmd
  for arg in "$@"; do case $arg in -y | --yes) ASSUME_YES=1 ;; *) args+=("$arg") ;; esac; done
  set -- "${args[@]}"
  cmd=${1-}
  (($#)) && shift
  case ${LC_ALL:-${LC_MESSAGES:-${LANG:-}}} in de* | "" | C* | POSIX) UI=de ;; *) UI=en ;; esac
  # Umlauts and emoji in names need a UTF-8 locale, which sudo and cron may lack.
  [[ $(locale charmap 2>/dev/null) == UTF-8 ]] || export LC_ALL=C.UTF-8

  case $cmd in help | -h | --help) usage; return 0 ;; esac
  [[ $(uname -s) == Linux ]] || die "Dieses Programm läuft nur unter Linux." "This program only runs on Linux."
  ((EUID == 0)) || become_root ${cmd:+"$cmd"} "$@"
  trap on_interrupt INT
  load_state

  if ! installed; then
    case $cmd in
      "" | install) do_install; return ;;
      *) die "FPP Web Control ist noch nicht installiert. Starten mit: sudo bash install.sh" "FPP Web Control is not installed yet. Start with: sudo bash install.sh" ;;
    esac
  fi
  define_settings
  load_cfg
  case $cmd in
    "" | menu | install) main_menu ;;
    status) show_status ;;
    config) menu_settings ;;
    get) cmd_get "$@" ;;
    set) (($# == 2)) || die "Aufruf: fpp-control set NAME WERT" "Usage: fpp-control set NAME VALUE"; cmd_set "$@" ;;
    unset) (($# == 1)) || die "Aufruf: fpp-control unset NAME" "Usage: fpp-control unset NAME"; cmd_set "$1" ;;
    network) menu_network ;;
    update) do_update "$@" ;;
    start) start_app && wait_healthy ;;
    stop) do_stop ;;
    restart) do_restart ;;
    logs) if [[ ${1-} == -f ]]; then follow_logs; else show_logs 100; fi ;;
    links) show_links ;;
    backup) backup ;;
    restore) restore "$@" ;;
    uninstall) do_uninstall ;;
    *) usage; return 1 ;;
  esac
}

# With "curl … | bash" stdin is this script, so questions read the terminal.
# In braces, so bash has read everything before it starts.
{
  if [[ ! -t 0 ]] && (: </dev/tty) 2>/dev/null; then main "$@" </dev/tty; else main "$@"; fi
  exit
}
