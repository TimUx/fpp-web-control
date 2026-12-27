# 🚦 Modes: manual, test and event mode

[Deutsch](modes.de.md) · **English**

Back to the [README](../README.md).

| Mode | What for | Ends |
|---|---|---|
| [Manual mode](#-manual-mode) | You run FPP yourself, the app keeps out | by hand |
| [Test mode](#-test-mode) | Try shows and requests outside the show times | by itself (default: 60 minutes) |
| [Event mode](#-event-mode) | Music and random songs play on their own, regardless of the show times | by hand |

All three are switched with addresses that carry a secret token. If several are on, manual mode wins.

| Variable | config.json | Description | Default |
|---|---|---|---|
| `CONTROL_TOKEN` | `controlToken` | Secret for `/api/control` (also as `CONTROL_TOKEN_FILE`) | empty (switched off) |
| `TEST_MODE_MINUTES` | `testModeMinutes` | Length of the test mode in minutes (1–720) | `60` |

With the [guided installation](installation.md) `sudo fpp-control set CONTROL_TOKEN new` sets a random secret, and `sudo fpp-control links` shows all addresses ready to copy.

The settings of the event mode are in [its section](#-event-mode).

---

## 🚦 Manual mode

For events where you run FPP by hand, switch the app off: it then leaves FPP alone until you switch it back on. While it is off the app

- starts no shows and no song requests; the buttons are locked and the page says the show is being run by hand,
- drops the waiting requests and skips scheduled shows (they don't start late afterwards),
- doesn't touch the background effect or the volume, and shows no access code on the matrix,
- keeps showing what is playing, and FalconBeat keeps working.

Once you switch it back on, everything runs as usual: when nothing is playing, the app starts the background effect (within show times) and sets the volume again. The switch survives a restart of the app. Notifications report each change.

Set a long random token:

```bash
CONTROL_TOKEN=a-long-random-secret   # e.g. from: openssl rand -hex 16
```

Then call one of these addresses (without `CONTROL_TOKEN` they answer 404):

| Address | Effect |
|---|---|
| `/api/control/off?token=…` | Manual mode on (the app keeps out) |
| `/api/control/on?token=…` | The app takes over again |
| `/api/control?token=…` | Only shows the current state |

The token can also be sent as `Authorization: Bearer …` or `X-Control-Token`; `POST /api/control` with `{"enabled": false}` works too. Wrong tokens count as failed attempts like a wrong access code.

**From FPP itself:** FPP can call such an address with its *URL* command.

1. In FPP under *Content Setup → Command Presets* add two presets, e.g. `WebControl off` and `WebControl on`, each with the command **URL**, method **GET** and the address, e.g. `https://lights.example.com/api/control/off?token=…`. FPP has to reach the app at that address.
2. Use them where it fits:
   - **Scheduler:** for a planned event add a scheduler entry of type *Command* with the command **Trigger Command Preset** running `WebControl off` before it and one running `WebControl on` afterwards.
   - **Playlist:** a *Command* entry (**Trigger Command Preset**) at the start of your event playlist (and `WebControl on` at its end).
   - **By hand:** a playlist that contains only the command, e.g. `WebControl off`; start it on the FPP status page when needed.

**From the phone:** save the addresses as bookmarks. Keep them to yourself: whoever knows the token can switch the app off.

## 🧪 Test mode

With the same token you can switch on a test mode: the show buttons and song wishes then also work outside the show times (quiet hours and outside the show period), so you can try them out live. The access code also appears on the matrix. The page shows a "Test mode until …" notice.

| Address | Effect |
|---|---|
| `/api/control/test/on?token=…` | Test mode on (for `TEST_MODE_MINUTES`, default 60 minutes; calling it again extends it) |
| `/api/control/test/on?token=…&minutes=120` | Test mode for a duration of your choice (1–720 minutes) |
| `/api/control/test/off?token=…` | Test mode off |

- It switches itself off when the time is up, also across a restart of the app.
- Everything else stays as usual: lock while a show runs, wish limits, access code and scheduled shows. The show-end check only applies within the show times.
- Shows and wishes that were only possible because of test mode are kept out of the statistics. Notifications are sent, so you can test those too.
- If test mode ends outside the show times, the app drops wishes still waiting; whatever plays now runs to its end.
- Manual mode wins: while it is on, everything stays locked.

In FPP you can set up test mode as Command Presets just like manual mode (e.g. `WebControl test on` / `WebControl test off`). Don't paste them into chats, since link previews open the address.

## 🎪 Event mode

For an event (e.g. a Christmas market or a yard party) the event mode keeps the display going on its own, without anyone starting shows:

- **Shows and wishes** work as usual, but regardless of the show times (like test mode, just without an end). They count in the statistics as usual.
- **Random pick:** Every `EVENT_RANDOM_INTERVAL_MINUTES` minutes the app plays `EVENT_RANDOM_COUNT` random songs from the request list (only entries with a sequence; recently played ones only come again once all have had their turn). It waits for the end of the current music track, but never interrupts a show or a wish. Wishes made meanwhile play right after it. The pause counts from the end of the last random pick.
- **Music in between:** When no show, wish or random pick plays, the app plays the playlist `FPP_EVENT_MUSIC_PLAYLIST` (default `Musik`, MP3 entries only). The background effect runs with it, and the daily code is on the matrix (with `CODE_MATRIX_MODEL` set). A wish or show stops the music at once; afterwards it starts from the top. To shuffle it, enable *Randomize* in the FPP playlist.

| Address | Effect |
|---|---|
| `/api/control/event/on?token=…` | Event mode on |
| `/api/control/event/off?token=…` | Event mode off (the music stops, a running random pick plays to its end) |

| Variable | `config.json` | Meaning | Default |
|---|---|---|---|
| `FPP_EVENT_MUSIC_PLAYLIST` | `eventMusicPlaylist` | FPP playlist with the music for the time in between (audio only) | `Musik` |
| `EVENT_RANDOM_INTERVAL_MINUTES` | `eventRandomIntervalMinutes` | Minutes of music between two random picks (`0` = none) | `15` |
| `EVENT_RANDOM_COUNT` | `eventRandomCount` | Songs per random pick, fixed (`2`) or a range (`1-2`) | `1-2` |
| `FPP_EVENT_MUSIC_VOLUME` | `eventMusicVolume` | Volume of the music, empty = like `FPP_SHOW_VOLUME` | empty |

- The setting survives a restart of the app; it has no end time. To plan it, use command presets in the FPP scheduler again (`WebControl event on` / `… off`).
- Manual mode wins: while it is on, the event mode rests too.
- The page shows an "Event mode" notice, and "Now playing" names music and random picks as such. During a random pick the show buttons are locked.
- **Scheduled shows** (`FPP_SHOW_SCHEDULE`) stay and start at their times, in event mode also outside the show period and in the quiet hours. They interrupt music and random picks; afterwards the music goes on. In the 5 minutes before a scheduled show no random pick starts, so it isn't cut off.
