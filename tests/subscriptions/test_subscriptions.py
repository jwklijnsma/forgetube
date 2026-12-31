"""Runs web/subscriptions.js in Chromium, on local copies of the YouTube pages it changes."""

import json
from pathlib import Path

import pytest
from playwright.sync_api import expect, sync_playwright

SCRIPT = (Path(__file__).resolve().parents[2] / "web/subscriptions.js").read_text(encoding="utf-8")
ONE, TWO, GONE = ("UC" + letter * 22 for letter in "abc")
VIDEO = "aqz-KE-bpKQ"

HEAD = "<!doctype html><title>YouTube</title><script>window.ytcfg = {get: () => %s}</script>"
PLAYER = f"""<div id="movie_player"></div><script>
  window.playing = {{videoId: '{VIDEO}', channelId: '{ONE}', author: 'One'}};
  document.getElementById('movie_player').getPlayerResponse = () => ({{videoDetails: window.playing}})</script>"""
BUTTON = '<button onclick="window.askedToSignIn = true">Abonneren</button>'
PAGES = {
    "www": {
        "/watch": f'<ytd-page-manager>{PLAYER}<div id="owner"><ytd-subscribe-button-renderer>{BUTTON}'
                  '</ytd-subscribe-button-renderer></div></ytd-page-manager>',
        "/@two": f"""<link rel="alternate" href="https://www.youtube.com/feeds/videos.xml?channel_id={TWO}">
            <ytd-page-manager><yt-page-header-view-model><yt-flexible-actions-view-model>
            <div class="ytFlexibleActionsViewModelAction">{BUTTON}</div>
            <div class="ytFlexibleActionsViewModelAction"><button>Join</button></div>
            </yt-flexible-actions-view-model></yt-page-header-view-model></ytd-page-manager>""",
        "/feed/subscriptions": "<ytd-page-manager><ytd-browse>Sign in to see updates</ytd-browse></ytd-page-manager>",
    },
    "m": {
        "/watch": f'<div class="page-container">{PLAYER}<yt-compact-channel-bar-view-model>'
                  f"<yt-subscribe-button-view-model>{BUTTON}</yt-subscribe-button-view-model>"
                  "</yt-compact-channel-bar-view-model></div>",
        "/feed/subscriptions": '<div class="page-container"><ytm-browse>Sign in to see updates</ytm-browse></div>',
    },
}


def feed(name, *entries):
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns:yt="http://www.youtube.com/xml/schemas/2015" xmlns="http://www.w3.org/2005/Atom"><title>{name}</title>""" + "".join(
        f"""<entry><yt:videoId>{video}</yt:videoId><title>{title}</title>
<link rel="alternate" href="https://www.youtube.com/{path}{video}"/><published>{date}</published></entry>"""
        for video, title, path, date in entries) + "</feed>"


FEEDS = {
    ONE: feed("One", (VIDEO, "Old &lt;b&gt;video&lt;/b&gt;", "watch?v=", "2026-01-01T10:00:00+00:00"),
              ("bbbbbbbbbbb", "Newest", "watch?v=", "2026-03-01T10:00:00+00:00")),
    TWO: feed("Two", ("ccccccccccc", "A short", "shorts/", "2026-02-01T10:00:00+00:00")),
}


@pytest.fixture(scope="module")
def browser():
    with sync_playwright() as p:
        browser = p.chromium.launch()
        yield browser
        browser.close()


@pytest.fixture
def visit(browser):
    context = browser.new_context()
    context.add_init_script(SCRIPT)

    def handle(route):
        url = route.request.url
        host, _, rest = url.removeprefix("https://").partition("/")
        path, _, query = rest.partition("?")
        if path == "feeds/videos.xml":
            body = FEEDS.get(query.removeprefix("channel_id="))
            return route.fulfill(status=200 if body else 404, content_type="text/xml", body=body or "")
        body = PAGES.get(host.split(".")[0], {}).get("/" + path)
        # YouTube refuses HTML from scripts in the same way.
        headers = {"Content-Security-Policy": "require-trusted-types-for 'script'", "Content-Type": "text/html"}
        signed_in = "true" if "signedin" in query else "false"
        return route.fulfill(status=200 if body else 404, headers=headers, body=HEAD % signed_in + body if body else "")

    context.route("**/*", handle)
    page = context.new_page()

    def go(address):
        page.goto("https://" + address)
        return page

    yield go
    context.close()


def stored(page):
    return json.loads(page.evaluate("localStorage.getItem('forgetube.subscriptions')") or "[]")


@pytest.mark.parametrize("host", ["www", "m"])
def test_subscribe_on_a_video_and_see_it_in_the_feed(visit, host):
    page = visit(f"{host}.youtube.com/watch?v={VIDEO}")
    page.get_by_role("button", name="Subscribe", exact=True).click()
    expect(page.get_by_role("button", name="Subscribed")).to_be_visible()
    expect(page.get_by_text("Abonneren")).to_be_hidden()
    assert stored(page) == [{"id": ONE, "name": "One"}]
    assert page.evaluate("window.askedToSignIn") is None

    page = visit(f"{host}.youtube.com/feed/subscriptions")
    expect(page.locator("#forgetube-feed .title")).to_have_text(["Newest", "Old <b>video</b>"])
    expect(page.get_by_text("Sign in to see updates")).to_be_hidden()


def test_channel_page_and_unsubscribe(visit):
    page = visit("www.youtube.com/@two")
    page.get_by_role("button", name="Subscribe", exact=True).click()
    expect(page.get_by_role("button", name="Join")).to_be_visible()
    assert [channel["id"] for channel in stored(page)] == [TWO]
    page.reload()
    page.get_by_role("button", name="Subscribed").click()
    assert stored(page) == []


def test_feed_merges_channels_and_names_the_one_that_fails(visit):
    page = visit("www.youtube.com/feed/subscriptions")
    expect(page.get_by_text("No subscriptions yet")).to_be_visible()
    channels = [{"id": ONE, "name": ""}, {"id": TWO, "name": ""}, {"id": GONE, "name": "Gone"}, {"id": "../x", "name": "Bad"}]
    page.evaluate("list => localStorage.setItem('forgetube.subscriptions', JSON.stringify(list))", channels)
    page.reload()
    expect(page.locator("#forgetube-feed .title")).to_have_text(["Newest", "A short", "Old <b>video</b>"])
    links = page.locator("#forgetube-feed .videos a").evaluate_all("all => all.map(a => a.getAttribute('href'))")
    assert links == ["/watch?v=bbbbbbbbbbb", "/shorts/ccccccccccc", f"/watch?v={VIDEO}"]
    expect(page.get_by_text("Not loaded: Gone")).to_be_visible()
    assert [channel["name"] for channel in stored(page)] == ["One", "Two", "Gone"]
    page.get_by_text("3 channels").click()
    expect(page.locator("#forgetube-feed li")).to_have_count(3)


def test_another_video_without_loading_a_page(visit):
    page = visit(f"www.youtube.com/watch?v={VIDEO}")
    page.get_by_role("button", name="Subscribe", exact=True).click()
    page.evaluate("history.pushState(null, '', '/watch?v=bbbbbbbbbbb')")
    # The player still has the previous video, so the channel isn't known yet.
    expect(page.get_by_text("Abonneren")).to_be_visible()
    page.evaluate(f"window.playing = {{videoId: 'bbbbbbbbbbb', channelId: '{TWO}', author: 'Two'}}")
    expect(page.get_by_role("button", name="Subscribe", exact=True)).to_be_visible()
    page.evaluate("history.pushState(null, '', '/feed/subscriptions')")
    expect(page.locator("#forgetube-feed .title")).to_have_count(2)
    page.evaluate("history.pushState(null, '', '/')")
    expect(page.locator("#forgetube-feed")).to_have_count(0)


def test_signed_in_keeps_youtubes_own_button(visit):
    page = visit(f"www.youtube.com/watch?v={VIDEO}&signedin")
    page.wait_for_timeout(1500)
    expect(page.get_by_text("Abonneren")).to_be_visible()
    expect(page.locator(".forgetube-button")).to_have_count(0)
