"""Runs the injected script of every client in Chromium, on a local copy of an ad-filled page."""

import pytest
from clients import SOURCES, load
from playwright.sync_api import sync_playwright

URL = "https://www.youtube.com/watch?v=aqz-KE-bpKQ"
PAGE = """<!doctype html><title>fixture</title>
<div id="movie_player"><video></video>
  <div class="video-ads">ad <button class="ytp-ad-skip-button-modern" onclick="clicks('modern')">Skip</button></div>
</div>
<div id="masthead-ad">ad</div>
<ytd-ad-slot-renderer style="display:block">ad</ytd-ad-slot-renderer>
<button id="label" aria-label="Skip ad" onclick="clicks('label')">x</button>
<input id="search"><button aria-label="Skip navigation" onclick="clicks('navigation'); this.focus()">Skip navigation</button>
<button id="like" onclick="clicks('like')">Like</button>
<p id="title">A video</p>
<img src="https://pagead2.googlesyndication.com/pagead/banner.png">
<img src="https://i.ytimg.com/vi/x/hqdefault.jpg">
<script>window.clicked = []; function clicks(n) { clicked.push(n) }</script>"""


@pytest.fixture(scope="module")
def browser():
    with sync_playwright() as p:
        browser = p.chromium.launch()
        yield browser
        browser.close()


@pytest.fixture(params=SOURCES)
def opened(request, browser):
    client, fetched = load(request.param), []

    def handle(route):
        url = route.request.url
        if client.is_ad(url):
            return route.abort()
        fetched.append(url)
        body = PAGE if url == URL else ""
        return route.fulfill(status=200, content_type="text/html", body=body)

    page = browser.new_page()
    page.route("**/*", handle)
    page.goto(URL)
    page.evaluate(client.script)
    yield page, fetched
    page.close()


def test_ads_are_hidden_and_the_page_is_not(opened):
    page, _ = opened
    for ad in (".video-ads", "#masthead-ad", "ytd-ad-slot-renderer"):
        assert not page.locator(ad).is_visible(), ad
    assert page.locator("#title").is_visible()
    assert page.locator("#like").is_visible()


def test_an_ad_that_loads_later_is_hidden(opened):
    page, _ = opened
    page.evaluate("document.body.insertAdjacentHTML('beforeend', '<div id=\"player-ads\">late ad</div>')")
    page.locator("#player-ads").wait_for(state="hidden", timeout=3000)


def test_skip_is_clicked_and_other_buttons_are_not(opened):
    page, _ = opened
    clicked = page.evaluate("clicked")
    assert "label" in clicked
    assert "like" not in clicked


def test_the_search_box_keeps_the_cursor(opened):
    # YouTube has a hidden "Skip navigation" button. Clicking it takes the cursor out of the search box.
    page, _ = opened
    page.locator("#search").click()
    page.wait_for_timeout(1500)     # the script runs once a second
    page.keyboard.type("bunny")
    assert page.locator("#search").input_value() == "bunny"
    assert "navigation" not in page.evaluate("clicked")


def test_script_survives_running_before_the_page_exists(browser):
    # WebView2 on Windows runs it before there is an <html> element.
    page, errors = browser.new_page(), []
    page.on("pageerror", lambda error: errors.append(str(error)))
    page.add_init_script(load("windows").script)
    page.goto("data:text/html,<p>x</p>")
    page.evaluate("document.body.insertAdjacentHTML('beforeend', '<div id=\"player-ads\">late ad</div>')")
    page.locator("#player-ads").wait_for(state="hidden", timeout=3000)
    page.close()
    assert errors == []


def test_ad_requests_never_leave(opened):
    _, fetched = opened
    assert not [url for url in fetched if "googlesyndication" in url]
    assert [url for url in fetched if "ytimg" in url]
