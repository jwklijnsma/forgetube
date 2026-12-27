# Forgetube — YouTube without the ads

[![Build](https://github.com/jwklijnsma/forgetube/actions/workflows/build.yml/badge.svg)](https://github.com/jwklijnsma/forgetube/actions/workflows/build.yml)
[![Ad blocking](https://github.com/jwklijnsma/forgetube/actions/workflows/adblock.yml/badge.svg)](https://github.com/jwklijnsma/forgetube/actions/workflows/adblock.yml)
[![Docs](https://github.com/jwklijnsma/forgetube/actions/workflows/docs.yml/badge.svg)](https://jwklijnsma.github.io/forgetube/)
[![Release](https://img.shields.io/github/v/release/jwklijnsma/forgetube?sort=semver)](https://github.com/jwklijnsma/forgetube/releases)

A small YouTube client for **Android**, **macOS** and **Windows**. It opens
YouTube in the system's own web view, blocks requests to ad servers and hides
or skips the ads that still get through.

📖 **Documentation: <https://jwklijnsma.github.io/forgetube/>**

```
link, video ID or search ─► Forgetube ─► web view ─► youtube.com
                                            │
                      request blocklist ────┤  ad servers are never contacted
                      injected script ──────┘  ad boxes hidden, "Skip ad" clicked
```

## Features

- **Two layers of ad blocking** — a network blocklist and a script in the page.
- **One input field** — paste a link or a video ID to play it, or type words to search.
- **Recent list** — the last 30 videos you opened, kept on the device only.
- **Opens YouTube links** — on Android, Forgetube can handle links from other apps.
- **Small** — no account, no server, no third-party libraries except WebView2 on Windows.

| Platform | Built with | Needs | Source |
|---|---|---|---|
| Android | Kotlin, `WebView` | Android 7.0 or later | [`app/`](app/) |
| macOS | Swift, `WKWebView` | macOS 13 or later, Apple silicon or Intel | [`desktop/macos/`](desktop/macos/) |
| Windows | C#, WPF, WebView2 | Windows 10 or 11, x64 | [`desktop/windows/`](desktop/windows/) |

> **Windows:** the client builds, but its window stays empty for now. See
> [Troubleshooting](https://jwklijnsma.github.io/forgetube/troubleshooting/#windows-the-window-stays-empty).

## Install

Download the file for your platform from the
[latest release](https://github.com/jwklijnsma/forgetube/releases/latest). The builds
aren't signed with a store or developer certificate, so each system asks for
confirmation the first time: [Install](https://jwklijnsma.github.io/forgetube/getting-started/install/).

## Build from source

```bash
git clone https://github.com/jwklijnsma/forgetube
cd forgetube

# Android: JDK 17 or later, Android SDK 34, Gradle 9
gradle assembleDebug          # app/build/outputs/apk/debug/app-debug.apk

# macOS: Xcode command line tools
desktop/macos/build.sh        # desktop/macos/build/Forgetube.app

# Windows, from any OS: .NET SDK 8 or later
cd desktop/windows
dotnet publish -c Release -r win-x64 --self-contained true \
  -p:PublishSingleFile=true -p:EnableCompressionInSingleFile=true \
  -p:IncludeNativeLibrariesForSelfExtract=true -o publish    # publish/Forgetube.exe
```

## Documentation

| | |
|---|---|
| [Install](https://jwklijnsma.github.io/forgetube/getting-started/install/) | downloads, first start, updating |
| [Use it](https://jwklijnsma.github.io/forgetube/getting-started/usage/) | playing, searching, the recent list |
| Build: [Android](https://jwklijnsma.github.io/forgetube/build/android/) · [macOS](https://jwklijnsma.github.io/forgetube/build/macos/) · [Windows](https://jwklijnsma.github.io/forgetube/build/windows/) | requirements and commands |
| [Troubleshooting](https://jwklijnsma.github.io/forgetube/troubleshooting/) | an ad gets through, install warnings |
| [How ad blocking works](https://jwklijnsma.github.io/forgetube/reference/ad-blocking/) | both layers, and how to add an entry |
| [Ad blocking tests](https://jwklijnsma.github.io/forgetube/reference/ad-blocking-tests/) | the daily test, and how Copilot fixes what breaks |
| [Releases and updates](https://jwklijnsma.github.io/forgetube/reference/releases/) | automatic releases, labels, Renovate |

The docs are in [`docs/`](docs/), built with [Zensical](https://zensical.org). Preview locally:

```bash
pip install -r requirements-docs.txt && zensical serve
```

## Layout

```text
app/                     Android client (Kotlin)
desktop/macos/           macOS client (Swift) and build.sh
desktop/windows/         Windows client (C#, WPF)
tests/adblock/           ad blocking tests
docs/ zensical.toml      documentation site (Zensical)
.github/workflows/       build, adblock, docs, release, auto-release, automerge, reviewdog, pr-issue
```

> Forgetube is not affiliated with YouTube or Google.
