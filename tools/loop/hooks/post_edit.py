#!/usr/bin/env python3
"""Claude Code PostToolUse hook (Edit|Write|MultiEdit): instant feedback on the edited file.

- *.gd            -> compile check through Godot (parse + type errors, class_name aware)
- assets/specs/*.json, tools/loop/web/plans/*.json, toolchain.json -> must be valid JSON
Exit 2 + stderr feeds the error back to the agent; exit 0 = fine or not applicable.
Never blocks on harness problems (missing Godot etc.): those print a note and exit 0.
"""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from looplib import config  # noqa: E402

FEEDBACK = 2
JSON_DIRS = ("assets/specs/", "tools/loop/web/plans/", "tools/loop/toolchain.json")


def edited_path() -> Path | None:
    try:
        payload = json.load(sys.stdin)
    except (json.JSONDecodeError, ValueError):
        return None
    raw = (payload.get("tool_input") or {}).get("file_path")
    return Path(raw).resolve() if raw else None


def project_relative(path: Path) -> str | None:
    try:
        return path.relative_to(config.ROOT).as_posix()
    except ValueError:
        return None


def ignored_by_godot(rel_path: str) -> bool:
    parts = rel_path.split("/")
    if any(p.startswith(".") for p in parts[:-1]):
        return True
    return any((config.ROOT.joinpath(*parts[:i]) / ".gdignore").is_file() for i in range(1, len(parts)))


def check_gd(rel_path: str) -> int:
    try:
        tc = config.load()
    except config.SetupError as exc:
        print(f"[hook] skipped GDScript check: {exc}")
        return 0
    proc = subprocess.run([tc.godot, "--headless", "--path", str(config.ROOT), "--script",
                           "res://tests/tools/compile_check.gd", "--", f"res://{rel_path}"],
                          capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=60)
    if proc.returncode == 0:
        return 0
    lines = [ln for ln in proc.stdout.splitlines() if ln.startswith(("[FAIL]", "       -"))]
    print(f"GDScript compile check failed for {rel_path}:\n" + "\n".join(lines[:15]), file=sys.stderr)
    return FEEDBACK


def check_json(path: Path, rel_path: str) -> int:
    try:
        json.loads(path.read_text(encoding="utf-8"))
        return 0
    except json.JSONDecodeError as exc:
        print(f"{rel_path} is not valid JSON: {exc}", file=sys.stderr)
        return FEEDBACK


def main() -> int:
    path = edited_path()
    rel_path = project_relative(path) if path else None
    if not rel_path or not path.is_file():
        return 0
    if rel_path.endswith(".gd") and not ignored_by_godot(rel_path):
        return check_gd(rel_path)
    if rel_path.endswith(".json") and rel_path.startswith(JSON_DIRS):
        return check_json(path, rel_path)
    return 0


if __name__ == "__main__":
    sys.exit(main())
