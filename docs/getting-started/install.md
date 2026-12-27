# Install

Download the file for your platform from the
[latest release](https://github.com/jwklijnsma/forgetube/releases/latest):

| Platform | File | Needs |
|---|---|---|
| Android | `Forgetube-vX.Y.Z-android.apk` | Android 7.0 or later |
| macOS | `Forgetube-vX.Y.Z-macos-universal.zip` | macOS 13 or later, Apple silicon or Intel |
| Windows | `Forgetube-vX.Y.Z-windows-x64.exe` | Windows 10 or 11, x64 |

`SHA256SUMS.txt` in the same release has the checksums.

## Android

Open the APK on the phone and allow **Install unknown apps** for the app you
opened it with. Or install it from a computer:

```bash
adb install Forgetube-vX.Y.Z-android.apk
```

!!! warning "Updating"
    The APK is signed with a debug key that is different for every build, so
    Android refuses to install a new version over the old one. Uninstall
    Forgetube first; this also clears the recent list.

## macOS

1. Unzip the file and move `Forgetube.app` to **Applications**.
2. Open it. macOS blocks it, because it isn't notarized by Apple.
3. Go to **System Settings › Privacy & Security** and choose **Open Anyway**.

You only do this once per version.

## Windows

Run the `.exe`; there is nothing to install, and it includes .NET. If SmartScreen
shows a warning, choose **More info › Run anyway**. The app needs the WebView2
runtime, which comes with Windows 11 and most Windows 10 systems. If it is
missing, get it from [Microsoft](https://developer.microsoft.com/microsoft-edge/webview2/).

!!! warning
    The Windows window currently stays empty. See
    [Troubleshooting](../troubleshooting.md#windows-the-window-stays-empty).
