## What to do

Fix ad blocking so that the pages marked ❌ above no longer show ads, and open a pull request.

- "Still visible" names an ad element that `AD_SELECTORS` misses. Add a selector for it.
- "A video ad played" means the ad wasn't blocked or skipped. Look at the skip buttons and the request blocklist.
- "Works without blocking, but not with it" means an entry in the blocklist or the script blocks too much. Make it narrower.

The same lists exist four times. Change all of them:

| Client | Requests | Page elements |
|---|---|---|
| Android | `app/src/main/java/com/forgetube/AdBlocker.kt` | `app/src/main/java/com/forgetube/AdScript.kt` |
| macOS | `AdBlocker` in `desktop/macos/main.swift` | `AdScript` in `desktop/macos/main.swift` |
| Linux | `BLOCKED_HOSTS` and `BLOCKED_KEYWORDS` in `desktop/linux/forgetube/adblock.py` | `JAVASCRIPT` in the same file |
| Windows | `desktop/windows/AdBlocker.cs` | `desktop/windows/AdScript.cs` |

Add the new case to `tests/adblock/test_blocklist.py` or `tests/adblock/test_script.py`, and run
`pytest -q tests/adblock`. Do not weaken, skip or remove existing tests, and do not change `live.py`
to make it pass. Keep the change small.
