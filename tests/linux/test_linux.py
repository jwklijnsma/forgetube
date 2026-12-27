"""Tests the parts of the Linux client that need no window."""

import json
import re
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "desktop/linux"))

from forgetube import adblock, updates, youtube
from forgetube.history import History

VIDEO = "aqz-KE-bpKQ"


@pytest.mark.parametrize("text", [
    VIDEO,
    f"  https://www.youtube.com/watch?v={VIDEO}&t=10s ",
    f"youtube.com/watch?list=x&v={VIDEO}",
    f"https://youtu.be/{VIDEO}?si=abc",
    f"https://m.youtube.com/shorts/{VIDEO}",
    f"https://www.youtube-nocookie.com/embed/{VIDEO}",
    f"https://www.youtube.com/live/{VIDEO}",
])
def test_finds_the_video(text):
    assert youtube.video_id(text) == VIDEO
    assert youtube.address_for(text) == f"https://www.youtube.com/watch?v={VIDEO}&autoplay=1"


@pytest.mark.parametrize(("text", "address"), [
    ("https://www.youtube.com/feed/library", "https://www.youtube.com/feed/library"),
    ("example.com/x", "https://example.com/x"),
    ("big buck & bunny", "https://www.youtube.com/results?search_query=big%20buck%20%26%20bunny"),
    ("http://[broken", "http://[broken"),
])
def test_other_input(text, address):
    assert youtube.video_id(text) is None
    assert youtube.address_for(text) == address


def test_history(tmp_path):
    history = History(tmp_path / "new" / "history.txt")
    assert history.all() == []
    for number in range(35):
        history.add(f"v{number}")
    history.add("v10")
    assert history.all()[:2] == ["v10", "v34"]
    assert len(history.all()) == 30
    history.clear()
    assert history.all() == []


def test_updates():
    assert updates.is_newer("1.0.10", "1.0.9")
    assert not updates.is_newer("1.0.1", "1.0.1")
    assert not updates.is_newer("9.9.9", "0.0.0")
    base = updates.REPOSITORY + "/releases"
    assert updates.version_from(base + "/tag/v1.2.3") == "1.2.3"
    assert updates.version_from(base) is None
    assert updates.version_from("1.2.3") is None


def test_every_entry_becomes_a_rule():
    filters = [rule["trigger"]["url-filter"] for rule in json.loads(adblock.content_rules())]
    assert len(filters) == len(adblock.BLOCKED_HOSTS + adblock.BLOCKED_KEYWORDS)
    assert any(re.search(f, "https://ad.doubleclick.net/x") for f in filters)
    assert not any(re.search(f, "https://www.youtube.com/watch?v=" + VIDEO) for f in filters)
