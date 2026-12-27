"""Reads the blocklists and the injected script straight from the client sources."""

import re
import textwrap
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ANDROID = "app/src/main/java/com/forgetube"
SOURCES = {
    "android": (f"{ANDROID}/AdBlocker.kt", f"{ANDROID}/AdScript.kt"),
    "macos": ("desktop/macos/main.swift", "desktop/macos/main.swift"),
    "linux": ("desktop/linux/forgetube/adblock.py", "desktop/linux/forgetube/adblock.py"),
    "windows": ("desktop/windows/AdBlocker.cs", "desktop/windows/AdScript.cs"),
}


@dataclass(frozen=True)
class Client:
    hosts: tuple[str, ...]
    keywords: tuple[str, ...]
    script: str

    def is_ad(self, url: str) -> bool:
        """Same rule as isAd() in the clients: a plain, lower-case substring match."""
        url = url.lower()
        return any(part in url for part in self.hosts + self.keywords)


def _strings(source: str, name: str) -> tuple[str, ...]:
    # blockedHosts = listOf(...) | = [...] | BlockedHosts = {...}
    match = re.search(rf"\b{name}\s*=\s*(?:listOf)?\s*[(\[{{](.*?)^\s*[)\]}}]", source, re.DOTALL | re.MULTILINE | re.IGNORECASE)
    if not match:
        raise ValueError(f"{name} not found")
    return tuple(re.findall(r'"([^"]+)"', re.sub(r"//.*", "", match[1])))


def _script(source: str) -> str:
    match = re.search(r'javascript\b[^=]*=\s*(?:"""(.*?)"""|@"((?:[^"]|"")*)")', source, re.DOTALL | re.IGNORECASE)
    if not match:
        raise ValueError("injected script not found")
    return textwrap.dedent(match[1] or match[2].replace('""', '"')).strip()


def load(name: str) -> Client:
    blocker, script = ((ROOT / path).read_text(encoding="utf-8") for path in SOURCES[name])
    return Client(_strings(blocker, "blocked_?hosts"), _strings(blocker, "blocked_?keywords"), _script(script))
