"""Tells whether there is a newer release. Installing it is up to the package manager."""

import re
import urllib.request
from pathlib import Path

REPOSITORY = "https://github.com/jwklijnsma/forgetube"
RELEASE_PAGE = REPOSITORY + "/releases/latest"
_VERSION = re.compile(r"([0-9]{1,5})\.([0-9]{1,5})\.([0-9]{1,5})")

# With one of these, apt or dnf already brings the updates.
PACKAGE_SOURCES = ("/etc/apt/sources.list.d/forgetube.sources", "/etc/yum.repos.d/forgetube.repo")


def _parse(version: str) -> tuple[int, ...] | None:
    match = _VERSION.fullmatch(version)
    return tuple(map(int, match.groups())) if match else None


def is_newer(latest: str, current: str) -> bool:
    """False for local builds (0.0.0) and anything that isn't a plain X.Y.Z version."""
    new, old = _parse(latest), _parse(current)
    return bool(new and old and any(old) and new > old)


def version_from(address: str) -> str | None:
    """The version in the address that RELEASE_PAGE redirects to."""
    prefix = REPOSITORY + "/releases/tag/v"
    version = address.removeprefix(prefix)
    return version if address.startswith(prefix) and _parse(version) else None


def has_package_source() -> bool:
    return any(Path(file).exists() for file in PACKAGE_SOURCES)


def latest_version() -> str | None:
    request = urllib.request.Request(RELEASE_PAGE, method="HEAD")
    with urllib.request.urlopen(request, timeout=15) as response:     # follows the redirect
        return version_from(response.url)
