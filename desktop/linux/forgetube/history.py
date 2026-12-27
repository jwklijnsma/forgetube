"""The list of recently opened videos: newest first, at most 30."""

from pathlib import Path

LIMIT = 30


class History:
    def __init__(self, file: Path):
        self.file = file

    def all(self) -> list[str]:
        try:
            return [line for line in self.file.read_text(encoding="utf-8").splitlines() if line.strip()]
        except (OSError, UnicodeDecodeError):
            return []

    def add(self, url: str) -> None:
        self._save([url, *(item for item in self.all() if item != url)][:LIMIT])

    def clear(self) -> None:
        self.file.unlink(missing_ok=True)

    def _save(self, items: list[str]) -> None:
        self.file.parent.mkdir(parents=True, exist_ok=True)
        self.file.write_text("\n".join(items) + "\n", encoding="utf-8")
