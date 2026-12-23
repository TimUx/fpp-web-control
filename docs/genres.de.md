# 🎵 Genre-Filter in der Wunschliste

**Deutsch** · [English](genres.md)

Zurück zur [README](../README.de.md). Einstellungen: `GENRE_DETECTION` und `ACOUSTID_API_KEY`.

Die App ermittelt das Genre jedes Wunschlieds und zeigt über der Liste ein Auswahlfeld „Alle Genres“, sobald es mindestens zwei Genres gibt. Es führt alle gefundenen Genres mit der Zahl ihrer Lieder auf, die größten zuerst; auf dem Handy öffnet es die Auswahlliste des Systems. Die Quellen, in dieser Reihenfolge:

1. **Genre in Klammern in der Note** des Playlist-Eintrags: `Carol of the Bells ( Classic )`, `Christmas Mix ( Electronic )`, `Lass jetzt los ( Disneys Eiskönigin )` (→ Film & Musical). Klammern mit anderem Inhalt, z. B. `( Coldplay )`, zählen nicht. Steht in der Klammer der Interpret, auch einer mit Genre-Wort im Namen wie `( For King & Country )`, wird sie übergangen; den Interpreten kennt die App aus dem Tag der Musikdatei oder aus der Online-Erkennung.
   - Interpret und Genre gehen zusammen, mit `/` getrennt: `Ein bisschen Weihnachten ( Sophia / Pop )`.
   - **Parodie oder Cover einer Band:** `( AC/DC Parody )`, `( Queen Parody )`, `( Metallica Cover )`, `( ABBA Style )` – die App schlägt das Genre der Band bei MusicBrainz nach (nur mit `GENRE_DETECTION=auto`).
   - Steht vor „Parody“ ein Liedtitel statt einer Band (`( Party Rock Parody )`), zählt das Genre-Wort darin („Rock“). Besser die Band nennen: `( LMFAO Parody )` → Elektro & Dance. Eine Suche nach dem Liedtitel findet Cover-Versionen genauso oft wie das Original und ist deshalb nicht eingebaut.
2. **Traditionelle Weihnachtslieder:** Führt MusicBrainz Komponist oder Text des Lieds als „traditional“ (z. B. *Lasst uns froh und munter sein*, *O Tannenbaum*), gilt es als Weihnachtslied, egal wer es singt. Dasselbe gilt für Lieder in einer FPP-Playlist, deren Name „Traditionell“ oder „Traditional“ enthält.
   - **Titel und Dateiname:** „Film“, „Soundtrack“, „Musical“, „Disney“ im Titel oder Dateinamen ergibt Film & Musical (`…-Der-König-der-Löwen-Deutscher-Original-Film.mp3`), auch wenn die Sängerin sonst Jazz singt. Ein Medley mit „Weihnacht“/„Christmas“ im Titel oder Dateinamen ist ein Weihnachtslied, auch in einer Playlist „Kids“.
3. **Genre-Playlists auf dem FPP:** Steht das Lied (Sequenz oder Musikdatei) auch in einer Playlist, deren Name ein Genre ist (`Rock`, `Klassik`, `Kids`, `Schlager` …), gilt dieses Genre. Die App liest die Playlists alle 10 Minuten neu.
4. **Genre-Tag der Musikdatei** (ID3 bei MP3, sonst die Tags von MP4/M4A/OGG). Der FPP liest sie aus (`/api/media/<datei>/meta`). Nichtssagende Tags wie „Other“ oder „Miscellaneous“ zählen nicht.
5. **Sonst Erkennung online** (nur mit `GENRE_DETECTION=auto`):
   - Mit einem **AcoustID-Schlüssel** (`ACOUSTID_API_KEY`, kostenlos unter [acoustid.org/new-application](https://acoustid.org/new-application); gebraucht wird der Schlüssel der *Anwendung*, nicht der persönliche Benutzer-Schlüssel aus dem Konto) erzeugt die App einen akustischen Fingerabdruck der Musikdatei (`fpcalc`, im Docker-Image enthalten) und erkennt das Lied daran, auch ohne Tags und mit beliebigem Dateinamen.
   - Ohne Schlüssel, oder wenn der Fingerabdruck nichts findet, sucht sie bei [MusicBrainz](https://musicbrainz.org) nach Interpret und Titel aus den Tags, dem Dateinamen (`Coldplay - Christmas Lights.mp3`) oder der Note.

   Das Genre kommt von MusicBrainz (vom Lied, sonst vom Interpreten). Übertragen werden nur Fingerabdruck bzw. Interpret und Titel.
6. **Zuletzt Wörter im Titel selbst:** `80's Hits Santa Style` → Pop („Hits“), `Jingle Bell Rock Anthem` → Rock.

„Mashup“, „Medley“ oder „Mix“ sind kein Genre: `( Mashup Parody )` sagt nichts, `( 80er Pop Mashup )` ergibt Pop.

Die vielen Genre-Namen (auch die aus Noten und Playlist-Namen) werden auf feste Gruppen abgebildet: Rock & Metal, Pop, Hip-Hop, Elektro & Dance, Schlager, Klassik & Epic, Film & Musical, Kinder, Gospel, Folk & Country, Jazz & Soul. „Weihnachtslieder“ gilt sonst nur, wenn nichts anderes bekannt ist, weil in einer Weihnachtsshow fast jedes Lied eines ist. Lieder ohne erkanntes Genre stehen unter „Sonstiges“ (immer als letzter Eintrag).

Die Erkennung läuft im Hintergrund nach dem Start und für neue Lieder der Playlist. Note und Playlists wirken sofort und ohne Anfrage nach außen; die Ergebnisse von Tag und Online-Erkennung stehen in `data/genres.json`. Für einen neuen Versuch einen Eintrag dort löschen (oder die ganze Datei) und die App neu starten. Nicht gefundene Lieder versucht die App nach 14 Tagen erneut.
