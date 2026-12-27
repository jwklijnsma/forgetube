# Troubleshooting

## An ad gets through

YouTube changes its site regularly. Reload the page first. If the ad keeps
coming back, the blocklist or the script needs a new entry:
[Add an entry](reference/ad-blocking.md#add-an-entry), or
[open an issue](https://github.com/jwklijnsma/forgetube/issues) that says which
platform it is and what the ad looks like.

## A page doesn't work

The blocklist matches parts of an address, such as `/ads/`, so it can also stop a
request that isn't an ad. Open the same page in a normal browser. If it works
there, open an issue with the address.

## Android: "App not installed" when updating

Each build has a different debug key. Uninstall the old version, then install
the new one.

## Android: links still open in the YouTube app

Android 12 and later only use Forgetube for links after you allow it:
**Settings › Apps › Forgetube › Open by default › Add link**. You may also have to
turn off **Open supported links** for the YouTube app.

## macOS: the app can't be opened

The app isn't notarized. Choose **System Settings › Privacy & Security › Open
Anyway**.

## Windows: the window stays empty

This is a known problem in the current code, not in your setup. `MainWindow.cs`
creates the address bar and the web view but never adds them to the window. Its
request blocking also has no resource filter yet, so it would not see any
requests. Use the Android or macOS client until this is fixed.
