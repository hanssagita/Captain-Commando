"""Run a command with a timeout, keep its full log on disk, scan the log for engine errors."""
from __future__ import annotations

import subprocess
import time
from dataclasses import dataclass, field
from pathlib import Path

from .config import ROOT

TAIL_LINES = 25


@dataclass(frozen=True)
class StepResult:
    name: str
    ok: bool
    seconds: float
    detail: str = ""
    log: str = ""
    data: dict = field(default_factory=dict)

    def as_dict(self) -> dict:
        return {"step": self.name, "ok": self.ok, "seconds": round(self.seconds, 2),
                "detail": self.detail, "log": self.log, "data": self.data}


@dataclass(frozen=True)
class Completed:
    code: int
    output: str
    seconds: float
    log: Path
    timed_out: bool


def run(cmd: list[str], log: Path, timeout: float, cwd: Path = ROOT) -> Completed:
    """Runs cmd, writes stdout+stderr to log, never raises on non-zero exit."""
    log.parent.mkdir(parents=True, exist_ok=True)
    start = time.monotonic()
    try:
        proc = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, encoding="utf-8",
                              errors="replace", timeout=timeout)
        output, code, timed_out = (proc.stdout or "") + (proc.stderr or ""), proc.returncode, False
    except subprocess.TimeoutExpired as exc:
        output = _text(exc.stdout) + _text(exc.stderr) + f"\n[harness] TIMEOUT after {timeout}s\n"
        code, timed_out = 124, True
    except FileNotFoundError as exc:
        output, code, timed_out = f"[harness] cannot start {cmd[0]}: {exc}\n", 127, False
    log.write_text(f"$ {' '.join(cmd)}\n{output}", encoding="utf-8")
    return Completed(code, output, time.monotonic() - start, log, timed_out)


def _text(value: bytes | str | None) -> str:
    if value is None:
        return ""
    return value.decode("utf-8", "replace") if isinstance(value, bytes) else value


def error_lines(output: str, patterns: list[str], ignore: list[str]) -> list[str]:
    """Lines Godot logged as errors; Godot keeps exit code 0 for these, so scan them."""
    hits = []
    for line in output.splitlines():
        if any(p in line for p in patterns) and not any(i in line for i in ignore):
            hits.append(line.strip())
    return hits


def tail(output: str, lines: int = TAIL_LINES) -> str:
    return "\n".join(output.strip().splitlines()[-lines:])


def rel(path: Path) -> str:
    try:
        return str(path.relative_to(ROOT)).replace("\\", "/")
    except ValueError:
        return str(path)
