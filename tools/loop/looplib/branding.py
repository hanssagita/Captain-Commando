"""Branding scan: the game is Oni Rush; retired names and identifiers must not come back.

Scans tracked text files (and their paths) for the regexes in toolchain.json `branding.forbidden`.
`branding.allow` lists glob patterns of files that may name them (keep it empty if you can).
"""
from __future__ import annotations

import re
import subprocess
from dataclasses import dataclass
from fnmatch import fnmatch
from pathlib import Path

BINARY_SUFFIXES = frozenset({".png", ".jpg", ".jpeg", ".glb", ".blend", ".pck", ".wasm", ".ico", ".webp", ".ttf", ".otf"})
SNIFF_BYTES = 2048
MAX_REPORTED = 25


@dataclass(frozen=True)
class Hit:
    path: str
    line: int  # 0 = the path itself
    text: str

    def __str__(self) -> str:
        return f"{self.path}:{self.line}: {self.text.strip()[:110]}" if self.line else f"{self.path}: (file name)"


def tracked_files(root: Path) -> list[str]:
    done = subprocess.run(["git", "ls-files", "-z"], cwd=root, capture_output=True, check=True)
    return [p for p in done.stdout.decode("utf-8").split("\0") if p]


def _is_text(path: Path) -> bool:
    if path.suffix.lower() in BINARY_SUFFIXES:
        return False
    with path.open("rb") as handle:
        return b"\0" not in handle.read(SNIFF_BYTES)


def scan(root: Path, files: list[str], forbidden: list[str], allow: list[str]) -> list[Hit]:
    """Returns every forbidden match in `files` (paths relative to root) that is not allow-listed."""
    regexes = [re.compile(p, re.IGNORECASE) for p in forbidden]
    hits: list[Hit] = []
    for name in files:
        if any(fnmatch(name, pattern) for pattern in allow):
            continue
        if any(r.search(name) for r in regexes):
            hits.append(Hit(name, 0, name))
        path = root / name
        if not path.is_file() or not _is_text(path):
            continue
        for number, line in enumerate(path.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            if any(r.search(line) for r in regexes):
                hits.append(Hit(name, number, line))
    return hits
