# Releases and updates

## Releases

A release is a `vX.Y.Z` tag on `main` and a GitHub release with the Android,
macOS, Windows and Linux builds, their checksums and notes generated from the merged
pull requests. The tag is only made when all four clients build.

### Automatic

`auto-release.yml` starts the release workflow on its own:

| When | What |
|---|---|
| A pull request is merged into `main` | A release right away. Bot pull requests (Renovate, Dependabot) don't start one |
| Every Monday at 05:23 UTC | A release of whatever was merged since the last one |

Nothing happens when `main` has no commits since the last tag. The first release
is `v1.0.0`. After that, labels on the merged pull requests decide the bump:

| Label | Bump |
|---|---|
| `release:major` | major |
| `release:minor` | minor |
| none | patch |

Label a pull request `no-release` to keep its merge from starting a release; it
still goes out with the next one.

### By hand

**Actions › release › Run workflow**: pick `patch`, `minor` or `major`, or type an
exact version. **Dry run** builds everything and shows the notes, but tags and
publishes nothing.

## Android signing key

Android only installs an update that is signed with the same key as the installed
app. Set this up once, before the first release with the updater. Until then, every
release gets a throwaway key and the app can't update itself on Android.

```bash
keytool -genkeypair -keystore forgetube.jks -storetype PKCS12 \
  -alias forgetube -keyalg RSA -keysize 4096 -validity 10000 -dname CN=Forgetube
base64 < forgetube.jks | gh secret set ANDROID_KEYSTORE_BASE64 --repo jwklijnsma/forgetube
gh secret set ANDROID_KEYSTORE_PASSWORD --repo jwklijnsma/forgetube
```

`keytool` asks you to choose a password; the last command asks for the same one.

!!! warning
    Keep a backup of `forgetube.jks` and its password outside GitHub. If you lose
    them, everybody has to uninstall the app to get the next version. Never commit
    the file.

## Linux repository

`docs.yml` puts an apt and a dnf repository on this site, with the packages of the
latest release. `release.yml` starts it after every release. It needs two things, once:

1. **Settings › Pages › Source: GitHub Actions.** With *Deploy from a branch*, GitHub
   replaces the site, repository included, on every push.
2. A key that signs the repository:

    ```bash
    gpg --batch --passphrase '' --quick-generate-key "Forgetube repository" rsa4096 sign never
    gpg --armor --export-secret-keys "Forgetube repository" | gh secret set LINUX_REPO_GPG_KEY --repo jwklijnsma/forgetube
    ```

Then run **Actions › Docs › Run workflow**. Without the secret, the packages are only
in the releases.

!!! warning
    Keep a backup of this key too. With a new key, everybody has to download
    `forgetube.asc` again before their updates work.

## How the apps update

The Android, macOS and Windows apps ask GitHub which release is the latest. They download the file for their
platform and compare it with `SHA256SUMS.txt`. Keep the file names in
`build.yml` as they are: installed apps look for exactly those names.

## Dependency updates

The [Mend Renovate GitHub App](https://github.com/apps/renovate) opens pull
requests for the Gradle plugins, the NuGet package, the GitHub Actions and the
docs site. `automerge.yml` merges them once every other check has passed:

- only **patch and minor** updates (for 0.x versions: only patches); majors stay
  open for review;
- not when the pull request is a draft or has the label `no-automerge`.
