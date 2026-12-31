import tempfile
import unittest
from unittest import mock

from code_matrix import CodeMatrix, NativeTextUnsupported
from genres import GenreService, classify, title_group


class Genres(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.service = GenreService(lambda: "http://127.0.0.1:9", f"{folder.name}/genres.json")

    def test_everyday_words_are_no_genre(self):
        for title in ("The House That Built Me", "Dance of the Sugar Plum Fairy", "Wrapped in Red"):
            self.assertIsNone(title_group(title), title)
            self.assertEqual(self.service.genre_of({"title": title}), "other")

    def test_clear_words_still_count(self):
        self.assertEqual(self.service.genre_of({"title": "80's Hits Santa Style"}), "pop")
        self.assertEqual(title_group("Techno Bells"), "electronic")
        self.assertEqual(title_group("Weihnachtszeit"), "christmas")

    def test_misspelled_christmas_medley(self):
        self.service._playlist_groups = {"weinachts-medley.mp3": "kids"}
        self.assertEqual(self.service.genre_of({"title": "Medley", "mediaName": "Weinachts-Medley.mp3"}), "christmas")
        self.assertEqual(classify("Weinachtslieder"), "christmas")

    def test_pending_until_everything_is_looked_up(self):
        songs = [{"title": "a", "mediaName": "a.mp3"}]
        self.assertTrue(self.service.pending(songs))
        self.service._playlists_read = True
        self.assertFalse(self.service.pending(songs))
        with mock.patch.object(self.service, "_start"):
            self.service.request(songs)
        self.assertTrue(self.service.pending(songs))
        self.assertFalse(self.service.pending([{"title": "b", "mediaName": "b.mp3"}]))


class NativeTitle(unittest.TestCase):
    INFO = {"ChannelCount": 2700, "StringCount": 3, "StrandsPerString": 1, "Orientation": "H", "StartCorner": "BL"}

    def matrix(self, **wiring):
        matrix = CodeMatrix("http://127.0.0.1:9", "Matrix", **wiring)
        for name, value in (("model_info", self.INFO), ("_overlay_command", mock.Mock(status_code=200, text="Started")),
                            ("hide", None)):
            patcher = mock.patch.object(matrix, name, return_value=value)
            patcher.start()
            self.addCleanup(patcher.stop)
        return matrix

    def test_other_wiring_is_left_to_the_app(self):
        matrix = self.matrix(strands_per_string=12, orientation="V")
        with self.assertRaises(NativeTextUnsupported):
            matrix.scroll_native("Title", 0.01)
        matrix._overlay_command.assert_not_called()

    def test_same_wiring_is_drawn_by_fpp(self):
        self.assertGreater(self.matrix(strings=3).scroll_native("Title", 0.01), 0)


if __name__ == "__main__":
    unittest.main()
