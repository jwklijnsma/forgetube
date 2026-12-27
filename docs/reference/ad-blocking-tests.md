# Ad blocking tests

YouTube changes often, so `adblock.yml` tests whether ads are still blocked.

| Test | When | What |
|---|---|---|
| **Offline** | every pull request and push to `main` | The lists block known ad addresses, leave YouTube itself alone and are the same in all clients. The script hides and skips ads on a local test page |
| **Live** | every day at 05:41 UTC, by hand, and on changes to ad blocking | Opens search and video pages on the real YouTube, with and without blocking |

The live test ends in one of three ways:

| Result | Meaning |
|---|---|
| `ok` | YouTube offered ads, and none were left with blocking on |
| `broken` | twice in a row, an ad stayed visible or kept playing, or blocking broke the page |
| `inconclusive` | YouTube refused the GitHub runner or offered no ads. Nothing is proven, and no issue is opened or closed |

!!! note "What the tests don't cover"
    They take the lists and the script from the source of each client and run them
    in Chromium. They don't start the apps themselves, so a mistake in how an app
    applies its lists isn't noticed. The live test follows the way the macOS and
    Android clients load the script; Windows is only covered by the offline tests.

!!! warning "The live test needs a self-hosted runner"
    YouTube plays no videos for GitHub's own runners and shows them no ads, so
    there the result is always `inconclusive`. Set the repository variable
    `SELF_HOSTED_RUNNER` to `true` to run it on your own runner with the label
    `projects`. That runner needs the system libraries for Chromium
    (`playwright install-deps chromium`).

## When it breaks

1. The workflow opens an issue with the label `adblock-broken`, or updates the one that is open.
2. It assigns the issue to GitHub Copilot, which opens a pull request with a fix.
3. The tests run on that pull request. GitHub may ask you to choose **Approve and run workflows** first.
4. You review and merge it. It is never merged automatically.
5. The next live test with the result `ok` closes the issue, if merging didn't do so already.

## Set up Copilot

You need a paid Copilot plan with the cloud agent enabled for this repository.

1. Create a [fine-grained personal access token](https://github.com/settings/personal-access-tokens/new)
   for only this repository, with **read and write** access to **Actions**, **Contents**,
   **Issues** and **Pull requests**.
2. Save it as the repository secret `COPILOT_TOKEN` under **Settings › Secrets and variables › Actions**.

GitHub doesn't allow the workflow's own token to assign Copilot. Without the secret, the
issue is still opened and you can assign Copilot by hand.

## Run them yourself

```bash
pip install -r requirements-test.txt
playwright install chromium
pytest -q tests/adblock            # offline
python tests/adblock/live.py       # live
```
