"""Load tools/loop/toolchain.json and resolve tool paths for this machine."""
from __future__ import annotations

import json
import os
import shutil
from dataclasses import dataclass
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[3]
LOOP_DIR = ROOT / "tools" / "loop"
CONFIG_PATH = LOOP_DIR / "toolchain.json"
EVIDENCE_DIR = ROOT / "build" / "evidence"
STATE_DIR = ROOT / ".loop"


class SetupError(RuntimeError):
    """The harness itself cannot run (missing tool, bad config). Exit code 2."""


@dataclass(frozen=True)
class Toolchain:
    godot: str
    blender: str
    node: str
    venv_python: str
    raw: dict[str, Any]

    def loop(self, loop_id: str) -> dict[str, Any]:
        loops = self.raw["loops"]
        if loop_id not in loops:
            raise SetupError(f"unknown loop '{loop_id}', expected one of {sorted(loops)}")
        return loops[loop_id]


def _resolve(env_var: str, configured: str, fallback_name: str) -> str:
    candidate = os.environ.get(env_var) or configured
    if candidate and Path(candidate).is_file():
        return candidate
    found = shutil.which(candidate) if candidate else None
    found = found or shutil.which(fallback_name)
    if not found:
        raise SetupError(f"{fallback_name} not found: set {env_var} or fix tools/loop/toolchain.json")
    return found


def load() -> Toolchain:
    if not CONFIG_PATH.is_file():
        raise SetupError(f"missing {CONFIG_PATH}")
    raw = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
    venv = ROOT / raw.get("python_venv", "")
    return Toolchain(
        godot=_resolve("CC_GODOT", raw["godot"]["path"], "godot"),
        blender=_resolve("CC_BLENDER", raw["blender"]["path"], "blender"),
        node=_resolve("CC_NODE", raw.get("node", "node"), "node"),
        venv_python=str(venv) if venv.is_file() else "",
        raw=raw,
    )
