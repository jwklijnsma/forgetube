# Releases and updates

## Releases

A release is a `vX.Y.Z` tag on `main` and a GitHub release with the Android,
macOS and Windows builds, their checksums and notes generated from the merged
pull requests. The tag is only made when all three clients build.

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

## Dependency updates

The [Mend Renovate GitHub App](https://github.com/apps/renovate) opens pull
requests for the Gradle plugins, the NuGet package, the GitHub Actions and the
docs site. `automerge.yml` merges them once every other check has passed:

- only **patch and minor** updates (for 0.x versions: only patches); majors stay
  open for review;
- not when the pull request is a draft or has the label `no-automerge`.
