import unittest
from contextlib import nullcontext
from datetime import date, timedelta
from pathlib import Path
from unittest import mock

import requests

from tests.helpers import app, at, reset_state


class AccessLock(unittest.TestCase):
    def setUp(self):
        reset_state()
        self.client = app.app.test_client()

    def attempt(self, code, peer="203.0.113.5", forwarded=None):
        headers = {"X-Forwarded-For": forwarded} if forwarded else {}
        return self.client.post("/api/access", json={"accessCode": code}, headers=headers,
                                environ_base={"REMOTE_ADDR": peer}).status_code

    def test_header_of_a_direct_client_cannot_avoid_the_lock(self):
        codes = [self.attempt(f"wrong{i}", forwarded=f"198.51.100.{i}") for i in range(7)]
        self.assertEqual(codes, [403] * 6 + [429])

    def test_visitors_behind_a_private_proxy_are_told_apart(self):
        for i in range(7):
            self.attempt(f"wrong{i}", peer="172.18.0.2", forwarded="9.9.9.9, 198.51.100.1")
        self.assertEqual(self.attempt("secret", peer="172.18.0.2", forwarded="198.51.100.1"), 429)
        self.assertEqual(self.attempt("secret", peer="172.18.0.2", forwarded="198.51.100.2"), 200)

    def test_header_without_an_address_is_ignored(self):
        codes = [self.attempt(f"wrong{i}", peer="10.0.0.2", forwarded=f"made-up-{i}") for i in range(7)]
        self.assertEqual(codes[-1], 429)

    def test_same_stale_code_counts_once(self):
        self.assertEqual({self.attempt("yesterday") for _ in range(10)}, {403})
        self.assertEqual(self.attempt("secret"), 200)

    def test_trusted_proxies_setting(self):
        self.assertEqual(app._parse_trusted_proxies("none"), [])
        self.assertEqual([str(n) for n in app._parse_trusted_proxies("203.0.113.7, nonsense")], ["203.0.113.7/32"])
        with mock.patch.object(app, "TRUSTED_PROXIES", []):
            codes = [self.attempt(f"wrong{i}", peer="10.0.0.2", forwarded=f"198.51.100.{i}") for i in range(7)]
        self.assertEqual(codes[-1], 429)


class ManualMode(unittest.TestCase):
    """A takeover in the middle of a start: FPP gets no further command."""

    def setUp(self):
        reset_state()
        self.sent = []

    def run_start(self, takeover_at, start):
        def post(url, json=None, **_):
            self.sent.append((json or {}).get("command") or url)
            if self.sent[-1] == takeover_at:
                app.state["control_enabled"] = False
                app.state["playback"] = None
            return mock.Mock(ok=True)

        with mock.patch.object(app.requests, "post", post), \
                mock.patch.object(app, "fpp_takes_post_starts", return_value=True), \
                mock.patch.object(app, "show_volume", return_value=50):
            start()

    def start_show(self):
        with app.playback_start("show", "show 1"):
            app.start_playlist("show 1")

    def test_normal_start(self):
        self.run_start(None, self.start_show)
        self.assertTrue(self.sent[-1].endswith("/api/playlist/show%201/start"))

    def test_takeover_while_stopping(self):
        with self.assertRaises(app.ManualModeActive):
            self.run_start("Stop Now", self.start_show)
        self.assertEqual(self.sent[-1], "Stop Now")

    def test_takeover_right_before_the_start(self):
        with self.assertRaises(app.ManualModeActive):
            self.run_start("Volume Set", self.start_show)
        self.assertEqual(self.sent[-1], "Volume Set")

    def test_no_fallback_start_after_takeover(self):
        def post(*_, **__):
            self.sent.append("start")
            app.state["control_enabled"] = False
            raise requests.Timeout()

        with mock.patch.object(app.requests, "post", post), \
                mock.patch.object(app, "fpp_takes_post_starts", return_value=True), \
                mock.patch.object(app, "set_fpp_volume"), \
                mock.patch.object(app, "_started_anyway", return_value=False), \
                self.assertRaises(app.ManualModeActive):
            app.start_playlist("show 1")
        self.assertEqual(self.sent, ["start"])

    def test_visitor_is_told(self):
        with mock.patch.object(app, "playback_start", side_effect=app.ManualModeActive), \
                mock.patch.object(app, "compute_locks", return_value={}), \
                mock.patch.object(app, "playlist_seconds", return_value=None), \
                mock.patch.object(app, "log_show_start"):
            answer = app.app.test_client().post("/api/show", json={"type": "playlist1"},
                                                headers={"X-Access-Code": "secret"})
        self.assertEqual(answer.status_code, 409)


class SlowStart(unittest.TestCase):
    def started(self, **status):
        with mock.patch.object(app, "fetch_fpp_status", return_value=status), \
                mock.patch.object(app, "START_VERIFY_SECONDS", 0):
            return app._started_anyway("show 1")

    def test_running_without_a_name_is_not_started_again(self):
        self.assertTrue(self.started(is_running=True, playlist_name=""))

    def test_other_answers(self):
        self.assertTrue(self.started(is_running=True, playlist_name="show 1"))
        self.assertFalse(self.started(is_running=True, playlist_name="other"))
        self.assertFalse(self.started(is_running=False, playlist_name=""))


class Times(unittest.TestCase):
    def setUp(self):
        reset_state()

    def test_playlist_length_from_other_fields(self):
        entries = [{"duration": 60}, {"seconds": "30"}, {"length": 20}, {"duration": 0, "time": 10}, {"time": "x"}]
        answer = mock.Mock()
        answer.json.return_value = {"mainPlaylist": entries}
        app._plan_cache.clear()
        with mock.patch.object(app.requests, "get", return_value=answer):
            self.assertEqual(app.playlist_seconds("lengths"), 120)

    def test_show_needs_time_to_start(self):
        now = at("2026-12-10T17:00:00")
        app.state["next_show"] = {"time": now + timedelta(minutes=10)}
        self.assertIsNotNone(app.cut_by_scheduled_show(595, now))
        self.assertIsNone(app.cut_by_scheduled_show(580, now))

    def test_no_show_end_outside_the_season(self):
        now = at("2026-11-10T21:50:00")
        self.assertIsNotNone(app.ends_too_late(3600, now, busy=0))
        with mock.patch.object(app, "SHOW_START", date(2026, 12, 1)):
            self.assertIsNone(app.ends_too_late(3600, now, busy=0))

    def test_default_schedule_knows_only_configured_buttons(self):
        shows = app._parse_shows("Main=Start")
        with mock.patch.object(app, "SHOWS", shows), \
                mock.patch.object(app, "SHOWS_BY_ID", {s["id"]: s for s in shows}):
            self.assertEqual({playlist for _, playlist in app._default_show_schedule()}, {"Main"})
        self.assertEqual(len(app._default_show_schedule()), 5)

    def test_waiting_times_include_the_lead_ins(self):
        queue = [{"title": t, "duration": 100, "mediaName": f"{t}.mp3"} for t in ("a", "b")]
        with mock.patch.object(app, "wish_lead_in_seconds", return_value=10.0):
            public = app._public_queue({"queue": queue}, "dev:x", {"kind": "wish", "secondsRemaining": 50})
        self.assertEqual([e["waitSeconds"] for e in public], [60, 170])

    def test_state_never_waits_for_fpp(self):
        with mock.patch.object(app, "WISH_LEAD_IN_SEQUENCE", "intro"), \
                mock.patch.object(app.requests, "get") as get:
            self.assertGreater(app.wish_lead_in_seconds(ask_fpp=False), 0)
        get.assert_not_called()

    def test_interrupted_wish_counts_its_song_again(self):
        wish = {"title": "a", "duration": 100, "sequenceName": "a.fseq"}
        app.state["current_request"] = wish
        status = {"is_running": True, "playlist_name": "__wish_single__", "seconds_remaining": 5}
        lead_in, song = {**status, "current_sequence": "intro.fseq"}, {**status, "current_sequence": "a.fseq"}
        with mock.patch.object(app, "wish_lead_in_entry", return_value={"type": "pause"}), \
                mock.patch.object(app, "playback_start", return_value=nullcontext()), \
                mock.patch.object(app, "_start_request_song"):
            self.assertEqual(app.build_now_playing(song)["secondsRemaining"], 5)
            app.start_request_song(wish)
            self.assertEqual(app.build_now_playing(lead_in)["secondsRemaining"], 105)


class Files(unittest.TestCase):
    def test_config_path_without_docker(self):
        with mock.patch.dict(app.os.environ):
            del app.os.environ["APP_CONFIG_PATH"]
            self.assertEqual(app._runtime_config_path(), Path(app.APP_DIR) / "config" / "config.json")

    def test_subpages_belong_to_the_build(self):
        for name in ("statistics.html", "static/js/statistics.js", "donation.html", "static/js/donation.js"):
            self.assertIn(name, app._BUILD_FILES)
            self.assertTrue(app._asset_version(name))


if __name__ == "__main__":
    unittest.main()
