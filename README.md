# Forgetube

An ad-blocking YouTube client. Plays YouTube with ads stripped — network-level
request blocking plus a JavaScript layer that hides ad containers and
auto-clicks "Skip ad".

Three clients, same behaviour everywhere:

| Platform | Tech | Where |
|----------|------|-------|
| Android  | Kotlin, plain framework views | [`app/`](app/) |
| macOS    | Swift + WebKit (`WKWebView`) | [`desktop/macos/`](desktop/macos/) |
| Windows  | C# WPF + WebView2 | [`desktop/windows/`](desktop/windows/) |

## How ad blocking works

1. **Network level** — requests to known ad hosts (`doubleclick.net`,
   `googlesyndication.com`, `googleadservices.com`, `adservice.google.*`, …)
   and URL patterns (`/pagead/`, `youtubei/v1/ad`, `ad_pattern`, …) are
   cancelled before they are fetched. On macOS this uses a native
   `WKContentRuleList`; on Windows it hooks WebView2's `WebResourceRequested`;
   on Android the `WebView` request interceptor drops them.
2. **Visual level** — the same JavaScript is injected into every page:
   it hides known ad elements (`ytd-ad-slot-renderer`, `.ytp-ad-*`,
   `#masthead-ad`, …) and auto-clicks skip buttons, re-running on every DOM
   mutation plus a 1s safety interval.

YouTube changes its site regularly; if an ad ever slips through, the blocklist
in `AdBlocker` / `AdScript` just needs a new entry.

## Usage

- Paste a YouTube link, a video ID, or plain text:
  - **link / ID** → plays the video (auto-start)
  - **plain text** → searches YouTube
- **Recent** dropdown keeps your last 30 watched videos; **Clear** wipes it.
- History is stored locally (Android: app storage, macOS: `UserDefaults`,
  Windows: `%LOCALAPPDATA%\Forgetube\history.txt`).

## Building

### Android

Requires JDK 17 and the Android SDK (platform 34, build-tools 34.0.0).

```sh
cd app/../..           # repo root
gradle assembleDebug   # or: ./gradlew if you add the wrapper
# APK: app/build/outputs/apk/debug/app-debug.apk
```

Install with `adb install app/build/outputs/apk/debug/app-debug.apk`
(allow "install unknown apps" for adb/your file manager on the phone).

### macOS

```sh
cd desktop/macos
./build.sh             # universal binary (arm64 + x86_64)
open build/Forgetube.app
```

Ad-hoc signed; no Developer ID needed to run locally.

### Windows

Built from any OS with the .NET 8+ SDK (`EnableWindowsTargeting`):

```sh
cd desktop/windows
dotnet publish -c Release -r win-x64 --self-contained true \
  -p:PublishSingleFile=true -p:EnableCompressionInSingleFile=true \
  -p:IncludeNativeLibrariesForSelfExtract=true -o publish
# → publish/Forgetube.exe (self-contained, no .NET install needed)
```

WebView2 runtime is preinstalled on Windows 10/11.

## Project layout

```
app/                    Android app (Kotlin)
  src/main/java/com/forgetube/
    MainActivity.kt     URL bar + recent list
    PlayerActivity.kt   WebView player
    AdBlocker.kt        network blocklist
    AdScript.kt         injected JS ad-hider / auto-skipper
    YouTubeUrl.kt       link → video-id parsing
    History.kt          watch history
desktop/macos/          Swift WebKit client (+ build.sh)
desktop/windows/        C# WPF WebView2 client
```