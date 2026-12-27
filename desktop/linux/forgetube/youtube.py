"""Recognises YouTube links and turns what the user types into an address."""

import re
from itertools import pairwise
from urllib.parse import parse_qs, quote, urlsplit

_ID = re.compile(r"[A-Za-z0-9_-]{11}")


def video_id(text: str) -> str | None:
    """The video ID in a link (watch?v=, youtu.be/, /shorts/, /embed/, /live/, /v/) or a bare ID."""
    text = text.strip()
    if _ID.fullmatch(text):
        return text
    try:
        url = urlsplit(text if "://" in text else "https://" + text)
        host = (url.hostname or "").lower()
    except ValueError:
        return None

    parts = [part for part in url.path.split("/") if part]
    if host == "youtu.be":
        found = parts[0] if parts else ""
    elif host.endswith(("youtube.com", "youtube-nocookie.com")):
        found = parse_qs(url.query).get("v", [""])[0]
        if not _ID.fullmatch(found):
            found = next((b for a, b in pairwise(parts) if a in ("shorts", "embed", "live", "v")), "")
    else:
        return None
    return found if _ID.fullmatch(found) else None


def watch_url(video: str) -> str:
    return f"https://www.youtube.com/watch?v={video}&autoplay=1"


def search_url(query: str) -> str:
    return "https://www.youtube.com/results?search_query=" + quote(query, safe="")


def address_for(text: str) -> str:
    """Where to go for something typed in the input field: a video, another page or a search."""
    text = text.strip()
    if video := video_id(text):
        return watch_url(video)
    if text.startswith(("http://", "https://")):
        return text
    if "." in text and " " not in text:
        return "https://" + text
    return search_url(text)
