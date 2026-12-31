# How ad blocking works

Forgetube has two layers. All four clients carry the same lists.

## 1. Request blocking

A request is an ad when its address contains one of these:

- **Hosts:** `doubleclick.net`, `googlesyndication.com`, `googleadservices.com`,
  `adservice.google.`, `pagead.google.com`, `youtube-ui.com`, and the trackers
  `google-analytics.com` and `googletagmanager.com`
- **Parts of an address:** such as `/pagead/`, `/ads/`, `ad_break`, `ad_pattern`,
  `get_ads` and `youtubei/v1/ad`

| Client | How it blocks |
|---|---|
| Android | `shouldInterceptRequest` in the `WebView` returns an empty response |
| macOS | a `WKContentRuleList`, applied by WebKit itself |
| Windows | WebView2's `WebResourceRequested` answers with an empty 204 |
| Linux | a `UserContentFilter`, applied by WebKit itself |

## 2. The script in the page

Some ads come from the same servers as the videos, so blocking requests isn't
enough. A script runs in every page and:

- hides known ad elements, such as `ytd-ad-slot-renderer`, `#masthead-ad` and `.video-ads`;
- clicks visible skip buttons;
- does this again on every change to the page, and once a second to be sure.

On macOS, Windows and Linux the script is injected before the page loads; on Android
when the page has finished loading.

!!! note
    The script only clicks YouTube's own skip buttons and buttons that say "skip ad".
    Don't widen that to "skip": YouTube also has a "Skip navigation" button, which
    takes the cursor out of the search box.

## Add an entry

There is no shared list: add the entry for every client.

| Client | Requests | Page elements |
|---|---|---|
| Android | `AdBlocker.kt` | `AdScript.kt` |
| macOS | `AdBlocker` in `main.swift` | `AdScript` in `main.swift` |
| Windows | `AdBlocker.cs` | `AdScript.cs` |
| Linux | `adblock.py` | `adblock.py` |

Add a host to `blockedHosts`, a part of an address to `blockedKeywords`
(`BLOCKED_HOSTS` and `BLOCKED_KEYWORDS` on Linux), or a CSS
selector to `AD_SELECTORS`. Write hosts and keywords in lower case; a short
keyword quickly matches too much. The [tests](ad-blocking-tests.md) check that all
clients have the same entries.
