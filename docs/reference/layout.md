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
desktop/macos/
  main.swift                      the whole macOS client
  build.sh                        builds the universal app
desktop/windows/
  MainWindow.cs                   window, address bar and web view
  AdBlocker.cs AdScript.cs        same lists as Android
  YouTubeUrl.cs History.cs        same behaviour as Android
docs/  zensical.toml              this site
.github/workflows/                GitHub Actions
```

## Workflows

| Workflow | Does |
|---|---|
| `build.yml` | builds all three clients on every pull request and push to `main` |
| `docs.yml` | builds this site and publishes it from `main` |
| `reviewdog.yml` | actionlint, shellcheck and yamllint as review comments |
| `release.yml` | builds, tags and publishes a release |
| `auto-release.yml` | starts a release after a merged pull request, and weekly |
| `automerge.yml` | merges small dependency updates when every check passes |
| `pr-issue.yml` | opens a tracking issue for every pull request |

Jobs run on GitHub-hosted runners. Set the repository variable
`SELF_HOSTED_RUNNER` to `true` to run the Linux jobs on a self-hosted runner with
the label `projects`.
