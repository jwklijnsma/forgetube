# Troubleshooting

## An ad gets through

YouTube changes its site regularly. Reload the page first. If the ad keeps
coming back, the blocklist or the script needs a new entry:
[Add an entry](reference/ad-blocking.md#add-an-entry), or
[open an issue](https://github.com/jwklijnsma/forgetube/issues) that says which
platform it is and what the ad looks like.

## The search box on YouTube loses the cursor

This happened up to version 1.0.3 on macOS, Windows and Linux, with YouTube in English. Install the
[latest release](https://github.com/jwklijnsma/forgetube/releases/latest).

## A channel is missing from Subscriptions

**Not loaded** at the top of the page names the channels whose feed YouTube didn't
give. Reload the page later. Without a **Subscribe** button in red, YouTube
probably changed its page: [open an issue](https://github.com/jwklijnsma/forgetube/issues).

## A page doesn't work

The blocklist matches parts of an address, such as `/ads/`, so it can also stop a
request that isn't an ad. Open the same page in a normal browser. If it works
there, open an issue with the address.

## Android: "The new version is signed with a different key"

Android only updates an app with a version signed with the same key. Uninstall
Forgetube, then install the new version from the
[latest release](https://github.com/jwklijnsma/forgetube/releases/latest). This
happens once when you come from 1.0.1 or earlier.

## Android: links still open in the YouTube app

Android 12 and later only use Forgetube for links after you allow it:
**Settings › Apps › Forgetube › Open by default › Add link**. You may also have to
turn off **Open supported links** for the YouTube app.

## macOS: the app can't be opened

The app isn't notarized. Choose **System Settings › Privacy & Security › Open
Anyway**.

## Linux: a video doesn't play

Some videos need extra GStreamer codecs. The package recommends them, but you may
have to install them yourself:

```bash
sudo apt install gstreamer1.0-plugins-good gstreamer1.0-plugins-bad gstreamer1.0-libav     # Debian, Ubuntu
sudo dnf install gstreamer1-plugins-good gstreamer1-plugins-bad-free gstreamer1-plugin-libav   # Fedora
```

## Linux: "Unable to locate package forgetube"

Check that `https://jwklijnsma.github.io/forgetube/forgetube.sources` opens. If it
doesn't, the repository isn't published: install the package from the
[latest release](https://github.com/jwklijnsma/forgetube/releases/latest) instead.

## macOS or Windows: the update fails

Forgetube has to be able to write to the folder it is in. On macOS, move it to
**Applications**. On Windows, move the `.exe` out of a protected folder such as
`Program Files`. You can always install the
[latest release](https://github.com/jwklijnsma/forgetube/releases/latest) by hand.
