# 🎵 Genre filter in the request list

[Deutsch](genres.de.md) · **English**

Back to the [README](../README.md). Settings: `GENRE_DETECTION` and `ACOUSTID_API_KEY`.

The app finds the genre of every song in the request playlist and shows a select box "All genres" above the list once there are at least two genres. It lists every genre found with the number of its songs, the biggest first; on a phone it opens the system's own picker. The sources, in this order:

1. **Genre in brackets in the note** of the playlist entry: `Carol of the Bells ( Classic )`, `Christmas Mix ( Electronic )`, `Let It Go ( Disney's Frozen )` (→ Film & Musical). Brackets with something else, such as `( Coldplay )`, don't count. Brackets naming the artist are skipped too, even an artist with a genre word in its name such as `( For King & Country )`; the app knows the artist from the tag of the audio file or from the online recognition.
   - Artist and genre go together, separated by `/`: `Ein bisschen Weihnachten ( Sophia / Pop )`.
   - **Parody or cover of a band:** `( AC/DC Parody )`, `( Queen Parody )`, `( Metallica Cover )`, `( ABBA Style )` – the app looks up the genre of the band on MusicBrainz (only with `GENRE_DETECTION=auto`).
   - If "Parody" follows a song title instead of a band (`( Party Rock Parody )`), the genre word in it counts ("Rock"). Better name the band: `( LMFAO Parody )` → Electronic & Dance. A search by song title finds cover versions as often as the original, so the app doesn't do one.
2. **Traditional carols:** if MusicBrainz lists the composer or lyricist of the song as "traditional" (e.g. *O Tannenbaum*, *Silent Night*), it counts as a Christmas carol, whoever sings it. The same goes for songs in an FPP playlist whose name contains "Traditionell" or "Traditional".
   - **Title and file name:** "Film", "Soundtrack", "Musical", "Disney" in the title or file name gives Film & Musical (`…-Der-König-der-Löwen-Deutscher-Original-Film.mp3`), even if the singer usually sings jazz. A medley with "Weihnacht"/"Christmas" in its title or file name is a Christmas carol, even in a playlist called "Kids".
3. **Genre playlists on FPP:** if the song (sequence or audio file) is also in a playlist whose name is a genre (`Rock`, `Klassik`, `Kids`, `Schlager` …), that genre applies. The app reads the playlists again every 10 minutes.
4. **Genre tag of the audio file** (ID3 for MP3, otherwise the tags of MP4/M4A/OGG). FPP reads them (`/api/media/<file>/meta`). Tags that say nothing, such as "Other" or "Miscellaneous", don't count.
5. **Otherwise recognition online** (only with `GENRE_DETECTION=auto`):
   - With an **AcoustID key** (`ACOUSTID_API_KEY`, free at [acoustid.org/new-application](https://acoustid.org/new-application); it must be the key of the *application*, not the personal user key of the account) the app makes an acoustic fingerprint of the audio file (`fpcalc`, included in the Docker image) and recognises the song by it, even without tags and whatever the file is called.
   - Without a key, or when the fingerprint finds nothing, it searches [MusicBrainz](https://musicbrainz.org) for artist and title from the tags, the file name (`Coldplay - Christmas Lights.mp3`) or the note.

   The genre comes from MusicBrainz (of the song, otherwise of the artist). Only the fingerprint or artist and title are sent.
6. **Last, words in the title itself:** `80's Hits Santa Style` → Pop ("Hits"), `Jingle Bell Rock Anthem` → Rock.

"Mashup", "medley" or "mix" are not a genre: `( Mashup Parody )` says nothing, `( 80s Pop Mashup )` gives Pop.

The many genre names (including those from notes and playlist names) are mapped onto fixed groups: Rock & Metal, Pop, Hip-hop, Electronic & Dance, Schlager, Classical & Epic, Film & Musical, Kids, Gospel, Folk & Country, Jazz & Soul. "Christmas carols" is otherwise used only when nothing else is known, because in a Christmas show almost every song is one. Songs without a genre are listed under "Other" (always the last entry).

Recognition runs in the background after the start and for new songs of the playlist. Notes and playlists apply at once and without any request outside; the results of tags and online recognition are kept in `data/genres.json`. To try again, delete an entry there (or the whole file) and restart the app. Songs nothing was found for are tried again after 14 days.
