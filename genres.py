"""Genre of the songs in the wish playlist.

Sources, in this order:

1. A genre the operator wrote in brackets in the note of the playlist entry:
   "Carol of the Bells ( Classic )", "Christmas Mix ( Electronic )".
2. Another FPP playlist named after a genre ("Rock", "Klassik", "Kids")
   that contains the song.
3. The genre tag (ID3 or similar) of the audio file. FPP reads it with
   ffprobe: ``GET /api/media/<file>/meta``.
4. When none of these says anything: recognition online.
   a) With an AcoustID API key and ``fpcalc`` installed, the app fingerprints
      the audio (downloaded from FPP) and looks the recording up at AcoustID.
   b) Otherwise, or when that finds nothing, it searches MusicBrainz by
      artist and title (from the tags or a file name like "Artist - Title").
   The genres come from MusicBrainz (recording, else artist).

Raw genres are messy ("Miscellaneous", "Weihnachtslieder", "alternative
rock", ...), so they are mapped onto a small set of groups with fixed keys
(``rock``, ``pop``, ...), which the page translates. Christmas is only used
when nothing else is known: in a Christmas show nearly every song is one.

Results are kept in ``data/genres.json``; the lookups run in a background
thread so the song list never waits for them.
"""

import json
import logging
import os
import re
import shutil
import subprocess
import tempfile
import threading
import time
import unicodedata
from typing import Any, Callable, Dict, Iterable, List, Optional, Tuple

import requests

logger = logging.getLogger(__name__)

USER_AGENT = "fpp-web-control-genres/1.0"
MUSICBRAINZ_URL = "https://musicbrainz.org/ws/2"
ACOUSTID_URL = "https://api.acoustid.org/v2/lookup"
# MusicBrainz allows one request per second.
MUSICBRAINZ_INTERVAL_SECONDS = 1.1
# Songs nothing was found for are tried again after this time.
RETRY_UNKNOWN_SECONDS = 14 * 24 * 3600
# Network problems: try again sooner.
RETRY_ERROR_SECONDS = 3600
MAX_DOWNLOAD_BYTES = 80 * 1024 * 1024
# How often the genre playlists ("Rock", "Klassik", ...) are read again.
PLAYLIST_REFRESH_SECONDS = 600

GROUPS = (
    "rock", "pop", "hiphop", "electronic", "schlager", "classical",
    "soundtrack", "kids", "gospel", "folk", "jazz", "christmas", "other",
)
# Songs no source knows a genre for (also while they are still looked up).
OTHER = "other"

# Checked in this order: "classic rock" is rock, "synthpop" electronic.
_RULES: List[Tuple[str, Tuple[str, ...]]] = [
    ("kids", ("children", "kinder", "kids")),
    ("soundtrack", ("soundtrack", "film", "movie", "musical", "disney", "show tune", "score", "stage")),
    ("hiphop", ("hip hop", "hip-hop", "hiphop", "rap", "trap", "grime")),
    ("rock", ("rock", "metal", "punk", "grunge", "glam", "hardcore", "alternative", "indie", "emo")),
    # Not "mashup": that is how a song is made, any genre can be mashed up.
    ("electronic", ("electro", "edm", "dance", "house", "techno", "trance", "dubstep", "drum and bass",
                    "synth", "eurodance", "club", "disco", "big room")),
    ("schlager", ("schlager", "volksmusik", "volkstümlich", "neue deutsche welle")),
    ("gospel", ("gospel", "christian", "worship", "religious", "spiritual", "praise", "ccm")),
    ("classical", ("classical", "klassik", "orchestr", "baroque", "opera", "symphon", "epic", "trailer",
                   "instrumental", "neoclassical", "choral", "chamber", "classic")),
    ("folk", ("folk", "country", "celtic", "irish", "bluegrass", "americana")),
    ("jazz", ("jazz", "swing", "blues", "soul", "funk", "r&b", "rhythm and blues", "motown", "big band", "crooner")),
    ("pop", ("pop", "a cappella", "acappella", "singer-songwriter", "adult contemporary", "easy listening", "ballad",
             "hits", "charts")),
    ("christmas", ("christmas", "xmas", "weihnacht", "weinacht", "holiday", "carol", "noel", "advent", "winter",
                   "traditionell", "traditional")),
]

_JUNK = {"", "other", "others", "misc", "miscellaneous", "unknown", "genre", "none", "various", "music",
         "general", "default", "blank", "(12)", "255"}


def classify(raw: Any) -> Optional[str]:
    """Group key for one raw genre text, None when it says nothing."""
    text = str(raw or "").strip().lower()
    # ID3v1 numbers in brackets: "(17)" = Rock, a few common ones.
    numeric = {"(0)": "jazz", "(1)": "rock", "(2)": "folk", "(7)": "hiphop", "(8)": "jazz", "(13)": "pop",
               "(17)": "rock", "(24)": "soundtrack", "(32)": "classical", "(52)": "electronic"}
    if text in numeric:
        return numeric[text]
    if text in _JUNK:
        return None
    for group, words in _RULES:
        if any(word in text for word in words):
            return group
    return None


def pick_group(genres: Iterable[Any]) -> Optional[str]:
    """Best group of several genres (strongest first): Christmas only if nothing else fits."""
    christmas = False
    for raw in genres:
        for part in re.split(r"[;,/|]+", str(raw or "")):
            group = classify(part)
            if group == "christmas":
                christmas = True
            elif group:
                return group
    return "christmas" if christmas else None


# Words that name a genre even in the middle of a title. Everyday words are left
# out: "The House That Built Me", "Dance of the Sugar Plum Fairy", "Jingle Bell Rock".
_TITLE_WORDS: List[Tuple[str, str]] = [
    ("kids", r"kinderlied(er)?"),
    ("soundtrack", r"soundtrack"),
    ("hiphop", r"hip[ -]?hop"),
    ("rock", r"(heavy|death|hard) ?(metal|rock)|punk ?rock|rock ?(['’]?n['’]?|and|&) ?roll"),
    ("electronic", r"techno|dubstep|eurodance|edm|drum (and|&|n) bass"),
    ("schlager", r"schlager|volksmusik"),
    ("gospel", r"gospel"),
    ("classical", r"klassik|symphon(y|ie)|sinfonie"),
    ("folk", r"bluegrass"),
    ("jazz", r"jazz|big ?band"),
    ("pop", r"hits|charts|synth ?pop|k-?pop"),
    ("christmas", r"christmas|xmas|x-mas|wei(h)?nacht\w*|carols?|noel|noël|advent\w*|winter\w*|holidays?"),
]
_TITLE_RULES = [(group, re.compile(rf"(?<!\w)(?:{words})(?!\w)", re.I)) for group, words in _TITLE_WORDS]


def title_group(title: Any) -> Optional[str]:
    """Genre from the words of a title: whole words that can hardly mean anything else."""
    return next((group for group, rule in _TITLE_RULES if rule.search(str(title or ""))), None)


def note_group(title: Any, artists: Iterable[Any] = ()) -> Optional[str]:
    """Genre in brackets in a playlist note: 'Carol of the Bells ( Classic )' -> classical.
    Brackets with something else ('( Coldplay )', '(Original)') say nothing, and
    neither do brackets that name the artist of the song, even when the name
    holds a genre word ('( For King & Country )')."""
    known = [k for k in (_simple(a) for a in artists) if len(k) >= 3]
    for bracket in re.findall(r"[(\[]([^)\]]*)[)\]]", str(title or "")):
        # "( Sophia / Pop )": the artist is skipped, the genre counts.
        parts = []
        for part in re.split(r"[;,/|]+", bracket):
            key = _simple(part)
            if key and any(key == k or (len(key) >= 4 and len(k) >= 4 and (key in k or k in key)) for k in known):
                continue
            parts.append(part)
        group = pick_group(parts)
        if group:
            return group
    return None


_REFERENCE = re.compile(r"\b(parod(y|ie|ies)|cover|tribute|style|stil|remake|à la|a la)\b", re.I)
# Words before "Parody" that describe the song, not a band: '( Mashup Parody )'.
_NOT_ARTISTS = {"mashup", "medley", "mix", "remix", "megamix", "christmas", "xmas", "weihnachts", "santa", "song"}


def referenced_artists(title: Any) -> List[str]:
    """Artists a note refers to: '( AC/DC Parody )' -> ['AC/DC'], '( Queen Style )' -> ['Queen']."""
    names = []
    for part in re.findall(r"[(\[]([^)\]]*)[)\]]", str(title or "")):
        if not _REFERENCE.search(part):
            continue
        name = re.sub(r"\s+", " ", _REFERENCE.sub(" ", part)).strip(" -–,:")
        if len(_simple(name)) >= 2 and _simple(name) not in _NOT_ARTISTS:
            names.append(name)
    return names


def _file_key(name: Any) -> str:
    return str(name or "").strip().lower()


def _tags_of(meta: Any) -> Dict[str, str]:
    """Tags of a ffprobe result (format first, then the streams), keys in lower case."""
    tags: Dict[str, str] = {}
    if not isinstance(meta, dict):
        return tags
    sources = [meta.get("format") or {}] + [s for s in (meta.get("streams") or []) if isinstance(s, dict)]
    for source in sources:
        for key, value in (source.get("tags") or {}).items():
            if isinstance(value, str) and value.strip():
                tags.setdefault(str(key).lower(), value.strip())
    return tags


def search_text(text: Any) -> str:
    """'01 - Danger Zone (From _Top Gun_).mp3' -> 'Danger Zone From Top Gun'."""
    name = re.sub(r"\.[A-Za-z0-9]{2,5}$", "", str(text or ""))
    name = name.replace("_", " ")
    name = re.sub(r"^\s*\d{1,3}([-.]\d{1,3})?\s*[-.)]?\s+", "", name)  # track numbers
    name = re.sub(r"[()\[\]{}|]", " ", name)
    name = re.sub(r"\b(hq|hd|lyrics?|official|video|audio|prepped|master|edit|short|original|"
                  r"remix|version|cover|feat|ft|mp3)\b", " ", name, flags=re.I)
    name = re.sub(r"\b(19|20)\d\d\b", " ", name)
    return re.sub(r"\s+", " ", name).strip(" -")


def _simple(text: Any) -> str:
    """Letters and digits only, umlauts as in 'ae': for comparing names."""
    text = str(text or "").lower()
    for a, b in (("ä", "ae"), ("ö", "oe"), ("ü", "ue"), ("ß", "ss"), ("&", "and")):
        text = text.replace(a, b)
    text = unicodedata.normalize("NFKD", text)
    return re.sub(r"[^a-z0-9]+", "", text)


def matches(text: str, title: str, artists: List[str]) -> bool:
    """A search hit counts only if its title and one of its artists are both
    in the text, at different places ("Anthem" by "Anthem" needs both)."""
    have = _simple(text)
    core = _simple(re.sub(r"\([^)]*\)|\[[^\]]*\]", " ", title or ""))
    if len(core) < 4 or core not in have:
        return False
    without_title = have.replace(core, "|", 1)
    for artist in artists:
        name = _simple(artist)
        # Title and artist must make up a good part of the text: "Rock" by
        # "Anthem" is not what "Jingle Bell Rock Anthem Party Rock Parody" means.
        if len(name) >= 2 and name in without_title and (len(core) + len(name)) >= 0.4 * len(have):
            return True
    return False


class GenreService:
    """Keeps the genre of every media file of the wish playlist."""

    def __init__(self, fpp_base_url: Callable[[], str], cache_file: str, mode: str = "auto",
                 acoustid_key: str = "", timeout: float = 8.0, wish_playlist: str = ""):
        self._base_url = fpp_base_url
        self.wish_playlist = wish_playlist
        self.cache_file = cache_file
        self.mode = mode
        self.acoustid_key = acoustid_key.strip()
        self.timeout = timeout
        self.fpcalc = shutil.which("fpcalc") if self.acoustid_key else None
        self._lock = threading.Lock()
        self._wake = threading.Event()
        self._pending: List[str] = []
        self._hints: Dict[str, Dict[str, Any]] = {}
        # File name (lower case) -> group, from playlists named after a genre.
        self._playlist_groups: Dict[str, str] = {}
        self._playlists_at = 0.0
        self._playlists_read = False  # True after the first attempt
        # Files in a playlist named "Traditionell"/"Traditional": always carols.
        self._traditional_files: set = set()
        self._last_mb = 0.0
        self._cache: Dict[str, Dict[str, Any]] = self._load()
        self._thread: Optional[threading.Thread] = None
        if self.acoustid_key and not self.fpcalc:
            logger.warning("Genres: AcoustID key set, but fpcalc is not installed. Using the MusicBrainz search only.")

    # ── cache ───────────────────────────────────────────────────────────
    def _load(self) -> Dict[str, Dict[str, Any]]:
        try:
            with open(self.cache_file, "r", encoding="utf-8") as fh:
                data = json.load(fh)
            return {k: v for k, v in data.items() if isinstance(v, dict)} if isinstance(data, dict) else {}
        except (OSError, ValueError):
            return {}

    def _save(self) -> None:
        with self._lock:
            data = dict(self._cache)
        tmp = f"{self.cache_file}.tmp"
        try:
            with open(tmp, "w", encoding="utf-8") as fh:
                json.dump(data, fh, ensure_ascii=False, indent=1, sort_keys=True)
            os.replace(tmp, self.cache_file)
        except OSError as exc:
            logger.warning("Genres could not be saved: %s", exc)

    # ── public ──────────────────────────────────────────────────────────
    def genre_of(self, song: Dict[str, Any]) -> Optional[str]:
        """Group of a song of the wish playlist (dict with title, sequenceName, mediaName)."""
        if self.mode == "off":
            return None
        with self._lock:
            entry = self._cache.get(song.get("mediaName") or "") or {}
            groups = [self._playlist_groups.get(_file_key(song.get(k))) for k in ("sequenceName", "mediaName")]
            traditional = any(_file_key(song.get(k)) in self._traditional_files for k in ("sequenceName", "mediaName")
                              if song.get(k))
        # '( AC/DC Parody )': the genre of the band the song makes fun of,
        # before genre words in the note ('( LMFAO Party Rock Parody )').
        referenced = entry.get("refs") or {}
        for name in referenced_artists(song.get("title")):
            if referenced.get(_simple(name)):
                return referenced[_simple(name)]
        noted = note_group(song.get("title"), entry.get("artists") or ())
        if noted:
            return noted
        # A traditional carol stays one, whoever sings it; so does a song in a
        # playlist like "Traditionell".
        if entry.get("traditional") or traditional:
            return "christmas"
        # Title and file name say more than the singer's usual genre:
        # '...-Der-König-der-Löwen-Deutscher-Original-Film.mp3' is film music,
        # a 'Weihnachts-Medley' a medley of carols, even in a "Kids" playlist.
        named = " ".join([re.sub(r"[(\[][^)\]]*[)\]]", " ", str(song.get("title") or ""))]
                         + [str(song.get(k) or "") for k in ("mediaName", "sequenceName")])
        named = re.sub(r"[_\-.]+", " ", named).lower()
        if classify(named) == "soundtrack":
            return "soundtrack"
        if re.search(r"\b(medley|potpourri)\b", named) and any(
                word in named for word in ("weihnacht", "weinacht", "christmas", "xmas")):
            return "christmas"
        # Last hint: words of the title itself ('80's Hits Santa Style' = pop).
        titled = title_group(re.sub(r"[(\[][^)\]]*[)\]]", " ", str(song.get("title") or "")))
        candidates: List[Optional[str]] = groups + [entry.get("genre"), titled]
        for group in candidates:
            if group and group != "christmas":
                return group
        return "christmas" if "christmas" in candidates else OTHER

    def pending(self, songs: Iterable[Dict[str, Any]]) -> bool:
        """Is the genre of one of these songs still being looked up?"""
        if self.mode == "off":
            return False
        with self._lock:
            waiting = set(self._pending)
            return not self._playlists_read or any(song.get("mediaName") in waiting for song in songs)

    def request(self, songs: Iterable[Dict[str, Any]]) -> None:
        """Look up the songs whose genre is not known yet (in the background).

        Each song is a dict with ``mediaName`` and, as a search hint, ``title``
        (the note of the playlist entry often names the artist)."""
        if self.mode == "off":
            return
        now = time.time()
        added = False
        with self._lock:
            for song in songs:
                name = song.get("mediaName")
                if not name:
                    continue
                self._hints[name] = dict(song)
                if name in self._pending:
                    continue
                entry = self._cache.get(name)
                new_reference = self.mode == "auto" and entry is not None and any(
                    _simple(a) not in (entry.get("refs") or {}) for a in referenced_artists(song.get("title")))
                # Final results have no retry time; the others wait for theirs.
                if entry and not new_reference and (not entry.get("retry_at") or now < float(entry["retry_at"])):
                    continue
                self._pending.append(name)
                added = True
        self._start()  # also reads the genre playlists
        if added:
            self._wake.set()

    # ── worker ──────────────────────────────────────────────────────────
    def _start(self) -> None:
        if self._thread is None or not self._thread.is_alive():
            self._thread = threading.Thread(target=self._worker, daemon=True, name="genres")
            self._thread.start()

    def _worker(self) -> None:
        while True:
            if not self._playlists_read or time.monotonic() - self._playlists_at > PLAYLIST_REFRESH_SECONDS:
                try:
                    self._refresh_playlists()
                except Exception as exc:  # the lookups must go on
                    logger.warning("Playlists could not be read for genres: %s", exc)
                self._playlists_read = True
            while True:
                with self._lock:
                    if not self._pending:
                        break
                    name = self._pending[0]
                try:
                    entry = self.detect(name)
                except Exception as exc:  # never let one file stop the others
                    logger.warning("Genre of '%s' failed: %s", name, exc)
                    entry = {"genre": None, "source": "error", "retry_at": time.time() + RETRY_ERROR_SECONDS}
                with self._lock:
                    self._cache[name] = entry
                    if self._pending and self._pending[0] == name:
                        self._pending.pop(0)
                self._save()
                logger.info("Genre of '%s': %s (%s)", name, entry.get("genre") or "unknown", entry.get("source"))
            self._wake.wait(timeout=PLAYLIST_REFRESH_SECONDS)
            self._wake.clear()

    def _refresh_playlists(self) -> None:
        """Read the FPP playlists named after a genre ("Rock", "Klassik", ...)."""
        self._playlists_at = time.monotonic()
        try:
            resp = requests.get(f"{self._base_url()}/api/playlists", timeout=self.timeout)
            resp.raise_for_status()
            names = [n if isinstance(n, str) else (n or {}).get("name", "") for n in resp.json() or []]
        except (requests.RequestException, ValueError, AttributeError) as exc:
            logger.debug("Playlists not available for genres: %s", exc)
            return
        groups: Dict[str, str] = {}
        traditional: set = set()
        for name in sorted(n for n in names if isinstance(n, str) and n):
            group = classify(name)
            if not group or name.strip().lower() == self.wish_playlist.strip().lower():
                continue
            try:
                slug = requests.utils.quote(name, safe="")
                data = requests.get(f"{self._base_url()}/api/playlist/{slug}", timeout=self.timeout).json()
            except (requests.RequestException, ValueError) as exc:
                logger.debug("Playlist '%s' not available for genres: %s", name, exc)
                continue
            entries: List[Any] = []
            if isinstance(data, dict):
                for section in ("leadIn", "mainPlaylist", "leadOut"):
                    if isinstance(data.get(section), list):
                        entries.extend(data[section])
            for entry in entries:
                if not isinstance(entry, dict):
                    continue
                for key in ("sequenceName", "mediaName"):
                    file_key = _file_key(entry.get(key))
                    if file_key and "tradition" in name.lower():
                        traditional.add(file_key)
                    # A real genre beats "Christmas" from an "Advent" playlist.
                    if file_key and (file_key not in groups or groups[file_key] == "christmas"):
                        groups[file_key] = group
        with self._lock:
            self._playlist_groups = groups
            self._traditional_files = traditional
        if groups:
            logger.info("Genres from playlists: %d files", len(groups))

    def detect(self, media_name: str, hint: str = "") -> Dict[str, Any]:
        """Find the genre of one file (blocking)."""
        hint = hint or str((self._hints.get(media_name) or {}).get("title") or "")
        entry = self._detect_file(media_name, hint)
        if self.mode == "auto" and entry.get("mbid"):
            try:
                entry["traditional"] = self._is_traditional(entry["mbid"])
            except requests.RequestException as exc:
                logger.debug("Work of '%s' not available: %s", media_name, exc)
        if self.mode == "auto":
            referenced: Dict[str, Optional[str]] = {}
            for name in referenced_artists(hint):
                try:
                    referenced[_simple(name)] = self._reference_group(name)
                except requests.RequestException as exc:
                    logger.debug("Reference '%s' not found: %s", name, exc)
            if referenced:
                entry["refs"] = referenced
        return entry

    def _reference_group(self, name: str) -> Optional[str]:
        """Group of the band '( <name> Parody )' refers to. Only a band: a search
        by song title ('Party Rock') finds covers as often as the original."""
        return self._artist_group(name)

    @staticmethod
    def _phrase(name: str) -> str:
        return '"' + re.sub(r'(["\\/])', r"\\\1", name) + '"'

    def _artist_id_group(self, artist_id: str) -> Optional[str]:
        found = self._mb_get(f"artist/{artist_id}", {"inc": "genres tags"})
        group = pick_group(self._ranked(found))
        return group if group != "christmas" else None

    def _artist_group(self, name: str) -> Optional[str]:
        """Group of an artist known by name only (exact match on MusicBrainz)."""
        data = self._mb_get("artist", {"query": f"artist:{self._phrase(name)}", "limit": "5"})
        want = _simple(name)
        for artist in data.get("artists") or []:
            names = [artist.get("name", "")] + [a.get("name", "") for a in artist.get("aliases") or []]
            if int(artist.get("score") or 0) >= 90 and want in {_simple(n) for n in names} and artist.get("id"):
                return self._artist_id_group(artist["id"])
        return None

    def _detect_file(self, media_name: str, hint: str) -> Dict[str, Any]:
        error = False
        tags: Dict[str, str] = {}
        try:
            tags = self._media_tags(media_name)
        except (requests.RequestException, ValueError) as exc:
            logger.debug("Tags of '%s' not available: %s", media_name, exc)
            error = True
        tag_group = pick_group([tags.get("genre", "")])
        # The artists tell a bracket with a name from one with a genre in the note.
        artists = [a for a in (tags.get("artist"), tags.get("album_artist")) if a]
        if len(artists) == 2 and _simple(artists[0]) == _simple(artists[1]):
            artists.pop()
        result: Dict[str, Any] = {"raw": tags.get("genre") or None, "artists": artists}
        if tag_group and tag_group != "christmas":
            if self.mode == "auto":
                # Only to see whether the song is a traditional one.
                try:
                    first = next(iter(self._recordings(media_name, tags, hint)), None)
                except requests.RequestException as exc:
                    logger.debug("Recording of '%s' not found: %s", media_name, exc)
                    first = None
                if first:
                    result["mbid"] = first[0]
            return {**result, "genre": tag_group, "source": "tag"}

        if self.mode == "auto":
            try:
                found = self._recognize(media_name, tags, hint)
            except requests.RequestException as exc:
                logger.debug("Online recognition of '%s' failed: %s", media_name, exc)
                found, error = None, True
            if found:
                for name in found[3]:
                    if _simple(name) not in {_simple(a) for a in artists}:
                        artists.append(name)
            if found:
                result["mbid"] = found[4]
            if found and found[0] != "christmas":
                return {**result, "genre": found[0], "source": found[1], "online": found[2]}
            if found and not tag_group:
                tag_group = found[0]

        if tag_group:
            return {**result, "genre": tag_group, "source": "tag", "retry_at": time.time() + RETRY_UNKNOWN_SECONDS}
        retry = RETRY_ERROR_SECONDS if error else RETRY_UNKNOWN_SECONDS
        return {**result, "genre": None, "source": "none", "retry_at": time.time() + retry}

    # ── FPP ─────────────────────────────────────────────────────────────
    def _media_tags(self, media_name: str) -> Dict[str, str]:
        slug = requests.utils.quote(media_name, safe="")
        resp = requests.get(f"{self._base_url()}/api/media/{slug}/meta", timeout=self.timeout)
        resp.raise_for_status()
        return _tags_of(resp.json())

    def _download(self, media_name: str, target: str) -> bool:
        slug = requests.utils.quote(media_name, safe="")
        for folder in ("music", "videos"):
            try:
                with requests.get(f"{self._base_url()}/api/file/{folder}/{slug}", stream=True,
                                  timeout=self.timeout * 4) as resp:
                    if resp.status_code != 200:
                        continue
                    size = 0
                    with open(target, "wb") as fh:
                        for chunk in resp.iter_content(64 * 1024):
                            size += len(chunk)
                            if size > MAX_DOWNLOAD_BYTES:
                                break
                            fh.write(chunk)
                    if size > 0:
                        return True
            except requests.RequestException as exc:
                logger.debug("Download of '%s' from %s failed: %s", media_name, folder, exc)
        return False

    # ── online ──────────────────────────────────────────────────────────
    @staticmethod
    def _texts(media_name: str, tags: Dict[str, str], hint: str) -> List[str]:
        """What the file is called: tags, file name, note (for searches and checks)."""
        texts: List[str] = []
        artist = tags.get("artist") or tags.get("album_artist") or ""
        if artist and tags.get("title"):
            texts.append(f"{artist} {search_text(tags['title'])}")
        texts.append(search_text(media_name))
        if hint:
            texts.append(search_text(hint))
            if artist:
                texts.append(f"{artist} {search_text(hint)}")
        return texts

    def _recordings(self, media_name: str, tags: Dict[str, str], hint: str) -> Iterable[Tuple[str, str]]:
        """(MusicBrainz id, source) of the recordings the file may be, best first."""
        texts = self._texts(media_name, tags, hint)
        if self.fpcalc:
            for mbid in self._acoustid(media_name, texts):
                yield mbid, "acoustid"
        seen = set()
        for text in texts:
            key = _simple(text)
            if len(key) < 4 or key in seen:
                continue
            seen.add(key)
            mbid = self._mb_search(text)
            if mbid:
                yield mbid, "musicbrainz"

    def _recognize(self, media_name: str, tags: Dict[str, str],
                   hint: str = "") -> Optional[Tuple[str, str, str, List[str], str]]:
        """(group, source, what was found, its artists, MusicBrainz id) or None."""
        for mbid, source in self._recordings(media_name, tags, hint):
            group, label, names = self._recording_group(mbid)
            if group:
                return group, source, label, names, mbid
        return None

    def _is_traditional(self, mbid: str) -> bool:
        """Is the song itself (the work, whoever sings it) a traditional one?
        MusicBrainz names "[traditional]" as composer or lyricist then."""
        rec = self._mb_get(f"recording/{mbid}", {"inc": "work-rels"})
        for rel in rec.get("relations") or []:
            work = rel.get("work") or {}
            if not work.get("id"):
                continue
            data = self._mb_get(f"work/{work['id']}", {"inc": "artist-rels"})
            for wrel in data.get("relations") or []:
                if "traditional" in ((wrel.get("artist") or {}).get("name") or "").lower():
                    return True
        return False

    def _acoustid(self, media_name: str, texts: Iterable[str] = ()) -> List[str]:
        """MusicBrainz ids of the recordings that sound like the file, best first.

        A fingerprint often fits several recordings (the original and covers,
        or a remix the sequence was made for). The one whose title and artist
        are also in the file name, the note or the tags comes first, then the
        one most people submitted."""
        suffix = os.path.splitext(media_name)[1] or ".mp3"
        fd, path = tempfile.mkstemp(suffix=suffix, prefix="genre-")
        os.close(fd)
        try:
            if not self._download(media_name, path):
                return []
            try:
                out = subprocess.run([self.fpcalc, "-json", path], capture_output=True, text=True, timeout=120)
                data = json.loads(out.stdout or "{}")
            except (OSError, subprocess.SubprocessError, ValueError) as exc:
                logger.debug("fpcalc failed for '%s': %s", media_name, exc)
                return []
        finally:
            try:
                os.remove(path)
            except OSError:
                pass
        fingerprint, duration = data.get("fingerprint"), data.get("duration")
        if not fingerprint or not duration:
            return []
        resp = requests.post(ACOUSTID_URL, data={
            "client": self.acoustid_key, "meta": "recordings sources", "format": "json",
            "duration": str(int(float(duration))), "fingerprint": fingerprint,
        }, headers={"User-Agent": USER_AGENT}, timeout=self.timeout * 2)
        try:
            body = resp.json()  # errors come as JSON too, with status 400
        except ValueError:
            resp.raise_for_status()
            raise
        if body.get("status") != "ok":
            error = body.get("error") or {}
            if error.get("code") == 4:
                # Wrong key: no point downloading and fingerprinting every song.
                logger.warning("AcoustID rejects the key (ACOUSTID_API_KEY): %s. Needed is the key of an "
                               "application (acoustid.org/new-application), not the user key. "
                               "Recognising by name only.", error.get("message"))
                self.fpcalc = None
                return []
            logger.warning("AcoustID: %s", error.get("message") or body)
            resp.raise_for_status()
            return []
        texts = [t for t in texts if t]
        candidates: Dict[str, Tuple[int, float, float]] = {}
        for res in body.get("results") or []:
            score = float(res.get("score") or 0)
            if score < 0.5:
                continue
            for rec in res.get("recordings") or []:
                if not rec.get("id"):
                    continue
                artists = [a.get("name", "") for a in rec.get("artists") or [] if isinstance(a, dict)]
                named = any(matches(text, rec.get("title", ""), artists) for text in texts)
                rank = (0 if named else 1, -float(rec.get("sources") or 0), -score)
                if rec["id"] not in candidates or rank < candidates[rec["id"]]:
                    candidates[rec["id"]] = rank
        return sorted(candidates, key=lambda i: candidates[i])[:3]

    def _mb_get(self, path: str, params: Dict[str, str]) -> Dict[str, Any]:
        for attempt in range(4):
            wait = self._last_mb + MUSICBRAINZ_INTERVAL_SECONDS * (2 ** attempt) - time.monotonic()
            if wait > 0:
                time.sleep(wait)
            self._last_mb = time.monotonic()
            resp = requests.get(f"{MUSICBRAINZ_URL}/{path}", params={**params, "fmt": "json"},
                                headers={"User-Agent": USER_AGENT, "Accept": "application/json"},
                                timeout=self.timeout * 2)
            if resp.status_code != 503:  # 503 = too many requests: wait longer
                break
        if resp.status_code == 404:
            return {}
        resp.raise_for_status()
        return resp.json()

    def _mb_search(self, text: str) -> Optional[str]:
        """MusicBrainz id of the recording that the text names (artist and title in any order)."""
        words = " ".join(re.findall(r"\w+", text))
        if not words:
            return None
        data = self._mb_get("recording", {"query": f"recording:({words}) OR artist:({words})", "limit": "15"})
        for rec in data.get("recordings") or []:
            artists = []
            for credit in rec.get("artist-credit") or []:
                if isinstance(credit, dict):
                    # The artist's own name: a credit like "Santa" (for Tori Amos) is no proof.
                    artists.append((credit.get("artist") or {}).get("name", "") or credit.get("name", ""))
            if rec.get("id") and matches(text, rec.get("title", ""), artists):
                return rec["id"]
        return None

    @staticmethod
    def _ranked(entity: Dict[str, Any]) -> List[str]:
        items = list(entity.get("genres") or []) + list(entity.get("tags") or [])
        items.sort(key=lambda g: -int(g.get("count") or 0))
        return [g.get("name", "") for g in items if isinstance(g, dict)]

    def _recording_group(self, mbid: str) -> Tuple[Optional[str], str, List[str]]:
        """(group, 'Artist - Title', artist names) of a MusicBrainz recording."""
        rec = self._mb_get(f"recording/{mbid}", {"inc": "genres tags artists"})
        if not rec:
            return None, "", []
        artists = [c.get("artist") or {} for c in rec.get("artist-credit") or [] if isinstance(c, dict)]
        names = [a.get("name", "") for a in artists if a.get("name")]
        label = f"{' & '.join(names)} - {rec.get('title', '')}".strip(" -")
        group = pick_group(self._ranked(rec))
        if group and group != "christmas":
            return group, label, names
        for artist in artists[:2]:
            if not artist.get("id"):
                continue
            # The lookup above usually brings the artist's genres along.
            data = artist if (artist.get("genres") or artist.get("tags")) else \
                self._mb_get(f"artist/{artist['id']}", {"inc": "genres tags"})
            artist_group = pick_group(self._ranked(data))
            if artist_group and artist_group != "christmas":
                return artist_group, label, names
            group = group or artist_group
        return group, label, names
