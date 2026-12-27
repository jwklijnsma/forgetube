#!/usr/bin/env python3
"""Checks ad blocking against the real YouTube.

Every page is opened twice: plain, and with the blocklist and script of a client.
The plain visit shows whether YouTube works at all here and whether it offers ads.
The result is one of:

  ok            YouTube offered ads and none were left with blocking on
  broken        an ad stayed visible or kept playing, or blocking broke the page (twice in a row)
  inconclusive  YouTube refused this machine, or offered no ads, so nothing was proven

Usage: live.py [report.md]      Exit code 1 only when broken.
"""

import os
import re
import sys
from dataclasses import dataclass, field

from clients import load
from playwright.sync_api import Error, sync_playwright

SECONDS = 25          # how long a page is watched
LONGEST_AD = 7        # a skippable ad shows its button after 5 seconds; longer means it wasn't skipped
STILL_THERE = 3       # an ad element must be visible in this many samples in a row
VIDEOS = ("9bZkp7q19f0", "kJQP7kiw5Fk")

# Does not use the clients' own lists: it has to notice ads that those miss.
SAMPLE = """() => {
  const visible = e => e.checkVisibility({visibilityProperty: true, opacityProperty: true})
    && e.getBoundingClientRect().height > 1 && e.getBoundingClientRect().width > 1;
  const isAd = e => /(^|-)(ad|ads|promoted)(-|$)/.test(e.localName);
  const ads = [...document.querySelectorAll('*')].filter(e => isAd(e) && visible(e)).map(e => e.localName);
  const player = document.querySelector('.html5-video-player');
  const video = document.querySelector('video');
  const wall = document.querySelector('ytd-enforcement-message-view-model');
  return {
    ads: [...new Set(ads)],
    adPlaying: !!player && player.classList.contains('ad-showing'),
    time: video ? video.currentTime : 0,
    results: document.querySelectorAll('ytd-video-renderer, ytm-video-with-context-renderer').length,
    wall: !!wall && visible(wall),
    refusal: (({status, reason} = {}) => status && status !== 'OK' ? `${status}: ${reason || ''}` : '')(
      window.ytInitialPlayerResponse?.playabilityStatus),
  };
}"""

# WebKit runs a document-start script once <html> exists; Chromium runs it before that.
AT_DOCUMENT_START = """(() => {
  const run = () => { %s };
  if (document.documentElement) return run();
  new MutationObserver((_, observer) => {
    if (document.documentElement) { observer.disconnect(); run(); }
  }).observe(document, {childList: true});
})()"""


@dataclass
class Visit:
    ads: set = field(default_factory=set)   # ad elements that stayed visible
    ad_seconds: int = 0                     # longest stretch of a playing video ad
    works: bool = False                     # the video played, or there were search results
    wall: bool = False                      # "ad blockers are not allowed"
    error: str = ""
    refusal: str = ""                       # why YouTube says it won't play the video; only for the log

    @property
    def saw_ads(self):
        return bool(self.ads or self.ad_seconds)


def visit(browser, options, url, client=None, late=False):
    result = Visit()
    context = browser.new_context(locale="en-US", service_workers="block", **options)
    try:
        page = context.new_page()
        if client:
            # Android answers with an empty response, macOS cancels the request.
            page.route(
                lambda address: client.is_ad(address),
                lambda route: route.fulfill(status=200, content_type="text/plain", body="") if late else route.abort(),
            )
            if late:    # Android injects the script when the page has finished loading
                page.on("load", lambda p: p.evaluate(client.script))
            else:
                page.add_init_script(AT_DOCUMENT_START % client.script)
        page.goto(url, wait_until="domcontentloaded", timeout=45000)
        streak, playing, first = {}, 0, None
        for _ in range(SECONDS):
            page.wait_for_timeout(1000)
            now = page.evaluate(SAMPLE)
            streak = {ad: streak.get(ad, 0) + 1 for ad in now["ads"]}
            result.ads |= {ad for ad, count in streak.items() if count >= STILL_THERE}
            playing = playing + 1 if now["adPlaying"] else 0
            result.ad_seconds = max(result.ad_seconds, playing)
            result.wall |= now["wall"]
            result.refusal = result.refusal or now["refusal"][:200]
            if "/results" in url:
                result.works |= now["results"] > 0
            elif not now["adPlaying"] and now["time"] > 0:
                first = now["time"] if first is None else min(first, now["time"])
                result.works |= now["time"] - first >= 3
    except Error as error:
        result.error = str(error).splitlines()[0][:200]
    finally:
        context.close()
    return result


def judge(plain, blocked):
    """Problems with blocking on. None when the plain visit gives nothing to compare with."""
    if plain.error or not plain.works:
        return None
    problems = []
    if blocked.wall:
        problems.append("YouTube shows its message that ad blockers are not allowed")
    if blocked.error or not blocked.works:
        problems.append("the page works without blocking, but not with it")
    if blocked.ad_seconds > LONGEST_AD:
        problems.append(f"a video ad played for {blocked.ad_seconds} seconds or more")
    # Tag names come from a web page and end up in an issue: keep plain names only.
    names = sorted(ad for ad in blocked.ads if re.fullmatch(r"[a-z0-9-]{1,60}", ad))
    if names:
        problems.append("still visible: " + ", ".join(f"`{name}`" for name in names))
    return problems


def scenes(playwright):
    phone = playwright.devices["Pixel 7"]
    for label, name, host, options, late in (
        ("macOS", "macos", "www.youtube.com", {"viewport": {"width": 1280, "height": 900}}, False),
        ("Android", "android", "m.youtube.com", phone, True),
    ):
        client = load(name)
        yield f"{label}, search", client, f"https://{host}/results?search_query=car+insurance", options, late
        for video in VIDEOS:
            yield f"{label}, video {video}", client, f"https://{host}/watch?v={video}&autoplay=1", options, late


def main():
    rows, broken, offered = [], [], False
    with sync_playwright() as p:
        browser = p.chromium.launch(args=["--autoplay-policy=no-user-gesture-required"])
        for name, client, url, options, late in scenes(p):
            for attempt in (1, 2):
                plain = visit(browser, options, url)
                blocked = visit(browser, options, url, client, late)
                print(f"{name} #{attempt}\n  plain:   {plain}\n  blocked: {blocked}", flush=True)
                problems = judge(plain, blocked)
                if not problems:
                    break       # a problem only counts when it happens twice in a row
            if problems is not None:
                offered |= plain.saw_ads
            if problems:
                broken.append(name)
                text = "; ".join(problems)
            elif problems is None:
                text = "no result: YouTube did not work here without blocking either"
            else:
                text = "no ads left" if plain.saw_ads else "no result: YouTube offered no ads"
            rows.append(f"| {name} | {'❌' if problems else '✅' if text == 'no ads left' else '➖'} | {text} |")
        browser.close()

    status = "broken" if broken else "ok" if offered else "inconclusive"
    report = "\n".join([f"**Result: {status}**", "", "| Page | | What happened |", "|---|---|---|", *rows, ""])
    print(report)
    if len(sys.argv) > 1:
        with open(sys.argv[1], "w", encoding="utf-8") as file:
            file.write(report)
    if output := os.environ.get("GITHUB_OUTPUT"):
        with open(output, "a", encoding="utf-8") as file:
            file.write(f"status={status}\n")
    if status == "inconclusive":
        print("::warning title=Ad blocking not proven::YouTube refused this runner or offered no ads.")
    return status == "broken"


if __name__ == "__main__":
    sys.exit(main())
