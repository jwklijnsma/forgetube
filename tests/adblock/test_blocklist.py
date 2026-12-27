"""The blocklist stops ads, leaves YouTube itself alone, and is the same in every client."""

import pytest
from clients import SOURCES, load

ADS = [
    "https://googleads.g.doubleclick.net/pagead/id",
    "https://static.doubleclick.net/instream/ad_status.js",
    "https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js",
    "https://www.googleadservices.com/pagead/conversion/1/",
    "https://adservice.google.com/adsid/integrator.js",
    "https://www.youtube.com/pagead/viewthroughconversion/1/",
    "https://www.youtube.com/get_midroll_info?ad_break=1",
    "https://WWW.YOUTUBE.COM/PAGEAD/adview",
]
NOT_ADS = [
    "https://www.youtube.com/",
    "https://www.youtube.com/watch?v=aqz-KE-bpKQ&autoplay=1",
    "https://www.youtube.com/results?search_query=big+buck+bunny",
    "https://www.youtube.com/youtubei/v1/player?prettyPrint=false",
    "https://www.youtube.com/youtubei/v1/next?prettyPrint=false",
    "https://www.youtube.com/youtubei/v1/browse?prettyPrint=false",
    "https://www.youtube.com/s/player/0123abcd/player_ias.vflset/en_US/base.js",
    "https://rr3---sn-5hne6nsz.googlevideo.com/videoplayback?expire=1&itag=248",
    "https://i.ytimg.com/vi/aqz-KE-bpKQ/hqdefault.jpg",
    "https://yt3.ggpht.com/ytc/avatar=s88-c-k",
    "https://m.youtube.com/watch?v=aqz-KE-bpKQ",
]


@pytest.mark.parametrize("client", SOURCES)
@pytest.mark.parametrize("url", ADS)
def test_ads_are_blocked(client, url):
    assert load(client).is_ad(url)


@pytest.mark.parametrize("client", SOURCES)
@pytest.mark.parametrize("url", NOT_ADS)
def test_youtube_itself_is_not_blocked(client, url):
    assert not load(client).is_ad(url)


@pytest.mark.parametrize("client", ["macos", "linux", "windows"])
def test_clients_carry_the_same_lists(client):
    android, other = load("android"), load(client)
    assert set(other.hosts) == set(android.hosts)
    assert set(other.keywords) == set(android.keywords)
    assert other.script == android.script


@pytest.mark.parametrize("client", SOURCES)
def test_entries_are_lower_case(client):
    # Addresses are lower-cased before matching, so an upper-case entry never matches.
    loaded = load(client)
    assert [e for e in loaded.hosts + loaded.keywords if e != e.lower()] == []
