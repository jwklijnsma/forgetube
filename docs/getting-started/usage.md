# Use it

## Play or search

Type in the input field and choose **Play**:

| You enter | Forgetube |
|---|---|
| A YouTube link | plays the video |
| An 11-character video ID | plays the video |
| Another web address | opens that page |
| Anything else | searches YouTube |

**Search** (**Search YouTube** on Android) always searches, also when the text
looks like a link.

These link forms are recognised: `watch?v=`, `youtu.be/`, `/shorts/`, `/embed/`,
`/live/` and `/v/`, on `youtube.com` and `youtube-nocookie.com`.

## Subscriptions

You need no account to subscribe. Open a video or a channel and choose the red
**Subscribe** button, which Forgetube puts in the place of YouTube's own. Choose
it again to unsubscribe.

The newest videos of your channels are on YouTube's **Subscriptions** page:

- **macOS, Windows and Linux:** **Subscriptions** in YouTube's menu on the left.
- **Android:** **Subscriptions** on the start screen.

The number of channels at the top of that page opens the list, where you can also
unsubscribe.

- The list stays on the device, in the local storage of the web view. It isn't
  shared between your devices, and removing the app's data removes the list.
- YouTube gives the last 15 videos of each channel. The page shows the newest 120
  of all channels together.
- There are no notifications, and there is no button on Shorts: open the channel instead.
- When you are signed in to YouTube, you get YouTube's own subscriptions.

## Recent list

Forgetube remembers the last 30 videos you opened with a link or an ID, newest
first. Videos you click on inside YouTube are not added. **Clear** (**Clear
history** on Android) empties the list. On Android, press and hold an entry to
remove only that one.

The list stays on the device:

| Platform | Where |
|---|---|
| Android | the app's private storage |
| macOS | the app's `UserDefaults` |
| Windows | `%LOCALAPPDATA%\Forgetube\history.txt` |
| Linux | `~/.local/share/forgetube/history.txt` |

## Android

- **Links from other apps:** on Android 12 and later, first allow it under
  **Settings › Apps › Forgetube › Open by default › Add link**.
- **Fullscreen** turns the screen to landscape. **Back** leaves fullscreen, then
  goes back a page, then returns to the start screen.
- The screen stays on while the player is open. Playback pauses when you leave
  the app.
