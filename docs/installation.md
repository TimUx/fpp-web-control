# 🧰 Installation and administration

[Deutsch](installation.de.md) · **English**

This guide takes you from an empty Linux machine to the running page and then explains everyday tasks: changing settings, installing updates, restarting, backing up. You need no previous knowledge, just a terminal.

---

## 📖 Contents

- [Which way fits?](#-which-way-fits)
- [Preparation](#-preparation)
- [Installation step by step](#-installation-step-by-step)
- [After the installation](#-after-the-installation)
- [Managing it with fpp-control](#-managing-it-with-fpp-control)
- [Files and folders](#-files-and-folders)
- [Switching from a manual installation](#-switching-from-a-manual-installation)
- [Troubleshooting](#-troubleshooting)

---

## 🧭 Which way fits?

| Way | Good for | Managed with |
|---|---|---|
| **Guided, with Docker** (recommended) | most people; the app runs separately from the rest of the system | `sudo fpp-control` |
| **Guided, without a container** | machines without Docker, with Python 3.11 or newer and systemd | `sudo fpp-control` |
| [Docker Compose by hand](../README.md#docker-compose) | people who maintain their own Compose file | `docker compose` |
| [Docker Swarm](../README.md#docker-swarm) | existing Swarm environments | `docker stack deploy` |

This page describes the two guided ways. `fpp-control` only manages installations it created itself.

---

## 📝 Preparation

**What you need:**

- A Linux machine that is always on and can reach the FPP over the network, e.g. a small server or a Raspberry Pi. The script is tested on Debian 12 and meant for Debian, Ubuntu and Raspberry Pi OS.
- A user with `sudo` rights and an internet connection.
- The **IP address of your FPP**. Give it a fixed address in your router, or the app won't find it any more one day.
- **Playlists** on the FPP: at least one show and one playlist with the songs to request.

**Only if you want to use it, have this ready:**

| For | Have ready |
|---|---|
| Access from the internet | a domain or dynamic DNS name, see [Reaching the app from the internet](internet-access.md) |
| Cloudflare Tunnel | the tunnel token from the Cloudflare dashboard |
| Daily code on the matrix | the name of the pixel overlay model in FPP |
| Music on the phone | the address of the FalconBeat server |
| Donations | the link to the PayPal pool or your Buy me a Coffee user name |

No FPP at hand yet? The installation then offers a preview with sample data.

---

## 🚀 Installation step by step

Run this line on the Linux machine:

```bash
curl -fsSL https://raw.githubusercontent.com/TimUx/fpp-web-control/main/install.sh | sudo bash
```

If you want to read the script first, download it:

```bash
curl -fsSLO https://raw.githubusercontent.com/TimUx/fpp-web-control/main/install.sh
```

```bash
sudo bash install.sh
```

**How to answer the questions:**

- **Enter** takes the suggestion in `[square brackets]`.
- In lists you enter the **number**.
- A single **`-`** empties a suggestion.
- **Ctrl+C** cancels.

The app is only set up once you agree at the end. Only if Docker is missing does the script ask earlier whether it should install Docker.

### 1. Variant and folder

Docker or without a container, plus the folder for settings and data (default `/opt/fpp-web-control`). On machines without a ready-made image the script builds it itself, which can take a few minutes.

### 2. Your page

Name of the light show, language of the page and time zone. All show times follow the time zone.

### 3. Falcon Player

You enter the address of the FPP, and the script checks at once whether it answers. Then you pick the **show buttons**, the **request list** and the background effect from what it offers:

```text
Playlist for button 1 (empty = done)
  1) show
  2) kids
  3) wishlist
  Enter a number or a name.
  [show] > 1
Label of the button
  [Start the show] >
```

### 4. Season, show times and subtitle

First and last day, daily start and end time and, if you like, fixed times for automatic shows. From this the script suggests a subtitle for the page with the period, the time and the address.

### 5. Access protection

| Choice | Meaning |
|---|---|
| No code | anyone who knows the address can start shows |
| Fixed code | one code, e.g. on a sign at the house |
| Daily code on the matrix | changes every day and can only be read in front of the house |

If the page can be reached from the internet, choose a protection. More about it: [Access protection](../README.md#-access-protection).

### 6. Port and reverse proxy

Visitors in front of your house use mobile data. For them the page has to be reachable from the internet over HTTPS.

| Choice | What the script sets up | What is left for you |
|---|---|---|
| **Home network only** | the port, 8080 by default | nothing; good for trying it out |
| **Cloudflare Tunnel** (only with Docker) | the tunnel next to the app | add the *Public Hostname* in the Cloudflare dashboard; the script tells you the values |
| **Caddy** | a reverse proxy with automatic HTTPS | forward ports 80 and 443 in your router, point the domain to your connection |
| **Existing reverse proxy** | the labels for Traefik in Docker, an example configuration (Caddy and nginx) for others | add the forwarding to your proxy (not needed for Traefik) |

You can start with "Home network only" and switch later with `sudo fpp-control network`.

### 7. Optional features

Song requests and volume, [music on the phone](../README.md#-music-on-the-visitors-device-falconbeat), donations, channels in the footer, [notifications](../NOTIFICATIONS.md) and [modes](modes.md). All of it also works later.

### 8. Summary

You see all your answers at a glance, can change every section again and then start the installation. At the end you get the address of your page.

If something fails, just start the script again: once the setup had begun, your answers are saved and appear as suggestions.

---

## ✅ After the installation

1. **Open the page:** enter the address you were given in a browser, at home for example `http://192.168.1.50:8080`.
2. **Check the state:**

   ```bash
   sudo fpp-control status
   ```

   Both lines should have a green tick: "The app is running" and "The FPP can be reached".
3. **Start a show.** Outside the show times the buttons are locked. To try things out there is the [test mode](modes.md): in `sudo fpp-control` set a secret under "Change settings → Modes" (`new` generates one), then `sudo fpp-control links` shows the link that switches it on.
4. **Test from outside** if the page is on the internet: switch off WiFi on your phone and open the address. See [Testing from outside](internet-access.md#-testing-from-outside).

---

## 🔧 Managing it with fpp-control

```bash
sudo fpp-control
```

opens the menu:

```text
🎄 FPP Web Control  v1.17.0 · Docker · running
   http://192.168.1.50:8080

What do you want to do?
  1) Show the status
  2) Change settings
  3) Restart the app
  4) Look for updates and install them
  5) View the log (troubleshooting)
  6) Network: port, domain, reverse proxy
  7) Switch links for the modes
  8) Create a backup
  9) Restore a backup
  10) Stop the app
  11) Uninstall
  12) Quit
```

Everything also works as a direct command:

| Command | Purpose |
|---|---|
| `sudo fpp-control status` | Is the app running, can it reach the FPP? |
| `sudo fpp-control config` | Change settings in the menu |
| `sudo fpp-control get [NAME]` | Show one or all settings |
| `sudo fpp-control set NAME VALUE` | Change a setting and apply it |
| `sudo fpp-control unset NAME` | Set a setting back to its default |
| `sudo fpp-control network` | Change port, domain and reverse proxy |
| `sudo fpp-control update [VERSION]` | Install the update or a certain version |
| `sudo fpp-control restart` | Restart the app |
| `sudo fpp-control stop` / `start` | Stop the app and start it again |
| `sudo fpp-control logs [-f]` | Show the log, with `-f` continuously (end with Ctrl+C) |
| `sudo fpp-control links` | Switch links for manual, test and event mode |
| `sudo fpp-control backup` | Create a backup |
| `sudo fpp-control restore [FILE]` | Restore a backup |
| `sudo fpp-control uninstall` | Remove the app |
| `sudo fpp-control help` | This overview in the terminal |

`-y` answers questions with yes, e.g. `sudo fpp-control -y update`.

> **Queue:** a restart empties it. While something is playing or requests are waiting, `fpp-control` therefore asks first. With `-y` it doesn't ask.

### Changing settings

**In the menu:** `sudo fpp-control config`, choose a group, enter the number of the setting. `default` resets it. In some groups `a` starts the guided setup. Everything is applied together when you choose "Done"; the app restarts briefly for that.

**Directly**, for example:

```bash
sudo fpp-control set FPP_SHOW_END_TIME 21:30
```

```bash
sudo fpp-control set SITE_NAME "🎄 Light Show Sampletown 🎄"
```

```bash
sudo fpp-control set FPP_SHOW_SCHEDULE "17:00=playlist2,19:00=playlist1"
```

`fpp-control` rejects invalid values. All names and their meaning are in the [Configuration](../README.md#-configuration).

**By hand:** edit `/opt/fpp-web-control/.env` and then run `sudo fpp-control restart`.

> If there is also a `config/config.json`, the values there win. `fpp-control` points this out when you change a setting.

### Installing updates

```bash
sudo fpp-control update
```

1. Updates `fpp-control` itself first.
2. Looks for the newest release and asks whether you want to switch.
3. Downloads everything while the old version keeps running.
4. Creates a backup and starts the new version.
5. If it doesn't answer, the old one comes back.

To pick a certain version, also an older one:

```bash
sudo fpp-control update v1.17.0
```

There are no automatic updates on purpose, so nothing restarts during show time.

### Changing port, domain or reverse proxy

`sudo fpp-control network` asks the same questions as the installation, with the current values as suggestions. That way you switch, for example, from the home network to Caddy or to the Cloudflare Tunnel.

### Backing up and restoring

`sudo fpp-control backup` packs settings and data (statistics, secret for the daily code) into a file in `/opt/fpp-web-control/backups/`. This happens by itself before every update and every restore. The last 10 backups are kept.

The files also contain the access code and tokens. So keep copies in a safe place, ideally on another machine too. `sudo fpp-control restore` lists the existing backups to choose from.

### Uninstalling

`sudo fpp-control uninstall` removes the app. Settings, statistics and backups stay unless you explicitly confirm that they are to be deleted. Docker, Python and Caddy stay installed.

---

## 📁 Files and folders

Everything is in `/opt/fpp-web-control` (or the folder you chose):

| Path | Content |
|---|---|
| `.env` | all settings of the app |
| `data/` | statistics, genres, secret for the daily code |
| `config/` | optional: `config.json` (wins over `.env`) |
| `backups/` | backups |
| `docker-compose.yml` | Docker only: rewritten with every change |
| `docker-compose.override.yml` | Docker only: the place for your own additions, never overwritten |
| `releases/`, `current` | only without a container: the current and the previous version |
| `proxy-example.txt` | example for an existing reverse proxy |

Outside of it: `/usr/local/bin/fpp-control` (the program), `/etc/fpp-control.conf` (how it was installed) and, without a container, `/etc/systemd/system/fpp-control.service`.

---

## 🔁 Switching from a manual installation

Example for an existing installation with Docker Compose in `~/fpp-web-control`:

1. Go to the old folder and stop the old app. Two instances would control the same FPP:

   ```bash
   cd ~/fpp-web-control
   ```

   ```bash
   docker compose down
   ```

2. Start the installation **in the same folder**. It finds the `.env` and offers its values as suggestions:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/TimUx/fpp-web-control/main/install.sh | sudo bash
   ```

3. Take over the statistics:

   ```bash
   sudo fpp-control stop
   ```

   ```bash
   sudo cp -a data/. /opt/fpp-web-control/data/
   ```

   ```bash
   sudo fpp-control start
   ```

The script does not take over settings from a `config/config.json`. Enter them when asked or with `sudo fpp-control config`. You can delete the old folder once everything works.

---

## 🩺 Troubleshooting

First the state, then the log:

```bash
sudo fpp-control status
```

```bash
sudo fpp-control logs
```

| Problem | What to do |
|---|---|
| "The FPP cannot be reached" | Is it on? With Docker, names such as `fpp.local` often don't work; enter the IP address then: `sudo fpp-control set FPP_BASE_URL http://192.168.1.100` |
| "Port … is already in use" | Enter another port, e.g. 8081 |
| Caddy cannot be chosen | Port 80 or 443 is in use, e.g. by another web server. Choose "I already have a reverse proxy" then |
| Shows start one or more hours off | Check the time zone: `sudo fpp-control set TZ Europe/Berlin` |
| "cloudflared is not running properly" | Usually a wrong tunnel token; enter it again with `sudo fpp-control network` |
| No HTTPS certificate with Caddy | Check the domain and the port forwarding, see [Troubleshooting in the internet guide](internet-access.md#️-troubleshooting) |
| "Python 3.11 or newer is missing" | Use the variant with Docker |
| A change has no effect | Is the value also in `config/config.json`? The one there wins |
| "GitHub cannot be reached" | Check the machine's internet connection and DNS |

If you get stuck, open an [issue on GitHub](https://github.com/TimUx/fpp-web-control/issues) with the output of `sudo fpp-control status` and the last lines of the log. Remove access codes, tokens and private addresses first.
