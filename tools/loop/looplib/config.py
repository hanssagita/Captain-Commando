"""Load tools/loop/toolchain.json and resolve tool paths for this machine."""
from __future__ import annotations

import importlib.util
import json
import os
import shutil
import sys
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
    web_channel: str
    raw: dict[str, Any]

    def require(self, tool: str) -> str:
        path = getattr(self, tool, "")
        if not path:
            env = {"godot": "ONI_GODOT", "blender": "ONI_BLENDER", "node": "ONI_NODE"}.get(tool, "")
            raise SetupError(f"{tool} not found: set {env} or fix tools/loop/toolchain.json")
        return path

    def loop(self, loop_id: str) -> dict[str, Any]:
        loops = self.raw["loops"]
        if loop_id not in loops:
            raise SetupError(f"unknown loop '{loop_id}', expected one of {sorted(loops)}")
        return loops[loop_id]


def _find_tool(env_var: str, configured: str, fallback_name: str) -> str:
    override = os.environ.get(env_var)
    if override:
        if Path(override).is_file():
            return override
        return shutil.which(override) or ""
    if configured and Path(configured).is_file():
        return configured
    found = shutil.which(configured) if configured else None
    return found or shutil.which(fallback_name) or ""


def _find_venv_python(configured: str) -> str:
    override = os.environ.get("ONI_PYTHON_VENV")
    if override:
        return override if Path(override).is_file() else ""
    candidates = [
        ROOT / configured if configured else None,
        LOOP_DIR / ".venv" / "bin" / "python",
    ]
    for candidate in candidates:
        if candidate and candidate.is_file():
            return str(candidate)
    if importlib.util.find_spec("PIL") is not None:
        return sys.executable
    return ""


def load() -> Toolchain:
    if not CONFIG_PATH.is_file():
        raise SetupError(f"missing {CONFIG_PATH}")
    raw = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
    return Toolchain(
        godot=_find_tool("ONI_GODOT", raw["godot"]["path"], "godot"),
        blender=_find_tool("ONI_BLENDER", raw["blender"]["path"], "blender"),
        node=_find_tool("ONI_NODE", raw.get("node", "node"), "node"),
        venv_python=_find_venv_python(raw.get("python_venv", "")),
        web_channel=os.environ.get("ONI_WEB_CHANNEL") or raw["web"]["channel"],
        raw=raw,
    )
