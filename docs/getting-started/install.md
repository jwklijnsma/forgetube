# Install

Download the file for your platform from the
[latest release](https://github.com/jwklijnsma/forgetube/releases/latest):

| Platform | File | Needs |
|---|---|---|
| Android | `Forgetube-vX.Y.Z-android.apk` | Android 7.0 or later |
| macOS | `Forgetube-vX.Y.Z-macos-universal.zip` | macOS 13 or later, Apple silicon or Intel |
| Windows | `Forgetube-vX.Y.Z-windows-x64.exe` | Windows 10 or 11, x64 |
| Debian, Ubuntu | `Forgetube-vX.Y.Z-linux.deb` | Debian 12 or Ubuntu 24.04, or later |
| Fedora | `Forgetube-vX.Y.Z-linux.rpm` | a supported Fedora release |

`SHA256SUMS.txt` in the same release has the checksums.

## Android

Open the APK on the phone and allow **Install unknown apps** for the app you
opened it with. Or install it from a computer:

```bash
adb install Forgetube-vX.Y.Z-android.apk
```

## macOS

1. Unzip the file and move `Forgetube.app` to **Applications**.
2. Open it. macOS blocks it, because it isn't notarized by Apple.
3. Go to **System Settings › Privacy & Security** and choose **Open Anyway**.

You only do this for the version you download yourself; updates from the app don't ask again.

## Windows

Run the `.exe`; there is nothing to install, and it includes .NET. If SmartScreen
shows a warning, choose **More info › Run anyway**. The app needs the WebView2
runtime, which comes with Windows 11 and most Windows 10 systems. If it is
missing, get it from [Microsoft](https://developer.microsoft.com/microsoft-edge/webview2/).

## Linux

The packages work on x64 and ARM. With the repository you get new versions together
with your other updates.

=== "Debian, Ubuntu"

    ```bash
    sudo install -d -m 0755 /etc/apt/keyrings
    sudo curl -fsSLo /etc/apt/keyrings/forgetube.asc https://jwklijnsma.github.io/forgetube/forgetube.asc
    sudo curl -fsSLo /etc/apt/sources.list.d/forgetube.sources https://jwklijnsma.github.io/forgetube/forgetube.sources
    sudo apt update
    sudo apt install forgetube
    ```

=== "Fedora"

    ```bash
    sudo curl -fsSLo /etc/yum.repos.d/forgetube.repo https://jwklijnsma.github.io/forgetube/forgetube.repo
    sudo dnf install forgetube
    ```

Or install a downloaded package, without the repository:

```bash
sudo apt install ./Forgetube-vX.Y.Z-linux.deb     # Debian, Ubuntu
sudo dnf install ./Forgetube-vX.Y.Z-linux.rpm     # Fedora
```

Start it from the menu, or with `forgetube`, `forgetube <link>` or `forgetube <search words>`.

## Updates

Forgetube looks for a new release every time it starts. If there is one, it asks
whether to update; nothing happens until you agree. On macOS you can also choose
**Forgetube › Check for Updates…**.

| Platform | What happens |
|---|---|
| Android | downloads the APK, then Android asks you to confirm. The first time, also allow Forgetube to install apps |
| macOS | replaces the app and restarts it. The app has to be in **Applications**, or another folder you can write to |
| Windows | replaces the `.exe` and restarts it. The folder it is in has to be writable |
| Linux | with the repository, your normal system updates bring it. Without it, Forgetube shows a bar with a link to the download |

Each download is checked against the checksum in the release. The check asks GitHub
for the latest version and sends nothing about you or what you watch.

!!! note "Coming from 1.0.1 or earlier"
    Those versions can't update themselves. Install the next one by hand, once. On
    Android, uninstall the old version first; this also clears the recent list.
