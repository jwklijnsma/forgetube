# Forgetube

**YouTube without the ads**, on Android, macOS, Windows and Linux.

Forgetube opens YouTube in the system's own web view, blocks requests to ad
servers and hides or skips the ads that still get through. There is no account
and no server: everything happens on your device.

<div class="grid cards" markdown>

-   :material-download: **[Install](getting-started/install.md)**

    Download the app for your platform and get past the first-start warning.

-   :material-play-circle: **[Use it](getting-started/usage.md)**

    Paste a link or a video ID, or search.

-   :material-shield-check: **[How ad blocking works](reference/ad-blocking.md)**

    The request blocklist, the script in the page, and how to extend them.

-   :material-lifebuoy: **[Troubleshooting](troubleshooting.md)**

    An ad gets through, or an app doesn't start.

</div>

## Features

| Feature | What you get |
|---|---|
| **Request blocking** | Requests to known ad servers are stopped before they leave the device |
| **Ad hiding and skipping** | A script hides ad boxes and clicks "Skip ad" as soon as it appears |
| **One input field** | A link or video ID plays; anything else is a search |
| **Subscriptions** | Subscribe to channels and see their new videos, without an account |
| **Recent list** | The last 30 videos you opened, stored on the device |
| **Updates** | Each app offers a new release when it starts, and installs it when you agree. On Linux, apt or dnf does it |
| **Android link handling** | Open `youtube.com` and `youtu.be` links from other apps |

## The big picture

```mermaid
flowchart LR
    I["Link, video ID<br/>or search"] --> F[Forgetube]
    F --> W[System web view]
    W --> B{On the<br/>blocklist?}
    B -->|yes| X[Dropped]
    B -->|no| Y[youtube.com]
    Y --> S["Injected script:<br/>hide ads, click skip"]
```

!!! note
    Forgetube is not affiliated with YouTube or Google.
