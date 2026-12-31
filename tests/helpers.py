"""Import the app without its background threads and far away from any real FPP."""

import os
import threading
from datetime import datetime
from unittest import mock

os.environ["APP_CONFIG_PATH"] = "/nonexistent/config.json"
os.environ["FPP_BASE_URL"] = "http://127.0.0.1:9"  # nothing listens here
os.environ["ACCESS_CODE"] = "secret"
with mock.patch.object(threading.Thread, "start"):
    import app  # noqa: E402

INITIAL_STATE = dict(app.state)


def reset_state(**values):
    with app.state_lock:
        app.state.clear()
        app.state.update(INITIAL_STATE, queue=[], **values)
    app._access_failures.clear()
    app._wish_song_started["entry"] = None


def at(text):
    return datetime.fromisoformat(text).astimezone()
