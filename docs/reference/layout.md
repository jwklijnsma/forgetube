# Repository layout

```text
app/                              Android client
  build.gradle.kts                SDK levels and version
  src/main/java/com/forgetube/
    MainActivity.kt               start screen: input field and recent list
    PlayerActivity.kt             the WebView player
    AdBlocker.kt                  request blocklist
    AdScript.kt                   script that hides and skips ads
    YouTubeUrl.kt                 recognises links and video IDs
    History.kt                    recent list
    Updater.kt Release.kt         updates from GitHub releases
web/
  subscriptions.js                subscriptions, the same file in every client
desktop/macos/
  main.swift                      the macOS client
  Updater.swift                   updates from GitHub releases
  build.sh                        builds the universal app
desktop/windows/
  MainWindow.cs                   window, address bar and web view
  AdBlocker.cs AdScript.cs        same lists as Android
  YouTubeUrl.cs History.cs        same behaviour as Android
  Updater.cs                      updates from GitHub releases
desktop/linux/
  forgetube/app.py                window, address bar and web view
  forgetube/adblock.py            blocklist and script
  forgetube/*.py                  links, recent list, update check
  package.sh                      makes the .deb and .rpm
  repository.sh                   makes the signed apt and dnf repository
tests/adblock/                    ad blocking tests
tests/subscriptions/              tests for subscriptions
tests/updater/                    update tests for macOS and Windows
tests/linux/                      tests for the Linux client and its packages
docs/  zensical.toml              this site
.github/workflows/                GitHub Actions
```

## Workflows

| Workflow | Does |
|---|---|
| `build.yml` | builds all four clients on every pull request and push to `main` |
| `adblock.yml` | [tests ad blocking](ad-blocking-tests.md); opens an issue for Copilot when ads get through |
| `copilot-setup-steps.yml` | prepares the machine Copilot works on |
| `docs.yml` | builds this site and the Linux repository, and publishes them from `main` |
| `reviewdog.yml` | actionlint, shellcheck, ruff and yamllint as review comments |
| `release.yml` | builds, tags and publishes a release |
| `auto-release.yml` | starts a release after a merged pull request, and weekly |
| `automerge.yml` | merges small dependency updates when every check passes |
| `pr-issue.yml` | opens a tracking issue for every pull request |

Jobs run on GitHub-hosted runners. Set the repository variable
`SELF_HOSTED_RUNNER` to `true` to run the Linux jobs on a self-hosted runner with
the label `projects`.
