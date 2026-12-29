"""Surgical-change budget: count changed text lines (tracked + untracked) against a limit."""
from __future__ import annotations

import fnmatch
import subprocess
from dataclasses import dataclass

from .config import ROOT


@dataclass(frozen=True)
class DiffCount:
    total: int
    per_file: dict[str, int]
    outside_paths: list[str]


def _git(*args: str) -> str:
    proc = subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True,
                          encoding="utf-8", errors="replace")
    return proc.stdout if proc.returncode == 0 else ""


def _excluded(path: str, patterns: list[str]) -> bool:
    return any(fnmatch.fnmatch(path, p) or fnmatch.fnmatch(path.split("/")[-1], p) for p in patterns)


def changed_files(base: str = "HEAD") -> list[str]:
    tracked = [line.split("\t")[-1] for line in _git("diff", base, "--numstat").splitlines() if line]
    untracked = _git("ls-files", "--others", "--exclude-standard").splitlines()
    return sorted(set(tracked) | set(untracked))


def count(base: str, exclude: list[str], allowed_paths: list[str] | None = None) -> DiffCount:
    """Counts changed lines since `base`. Binary files and excluded patterns count 0."""
    per_file: dict[str, int] = {}
    for line in _git("diff", base, "--numstat").splitlines():
        parts = line.split("\t")
        if len(parts) != 3 or _excluded(parts[2], exclude):
            continue
        added, deleted, path = parts
        if added == "-":  # binary
            continue
        per_file[path] = int(added) + int(deleted)
    for path in _git("ls-files", "--others", "--exclude-standard").splitlines():
        if not path or _excluded(path, exclude):
            continue
        try:
            per_file[path] = sum(1 for _ in (ROOT / path).open("r", encoding="utf-8", errors="strict"))
        except (UnicodeDecodeError, OSError):
            continue  # binary or unreadable
    outside: list[str] = []
    if allowed_paths:
        for path in changed_files(base):
            if not _excluded(path, exclude) and not any(path.startswith(p) for p in allowed_paths):
                outside.append(path)
    return DiffCount(sum(per_file.values()), per_file, outside)
