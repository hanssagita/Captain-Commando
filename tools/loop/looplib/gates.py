"""Gate steps. Each returns a StepResult; a step never raises for a failing check."""
from __future__ import annotations

import json
import os
import socket
import subprocess
import sys
import time
from contextlib import contextmanager
from pathlib import Path
from typing import Iterator

from . import branding, diff_budget
from .config import LOOP_DIR, ROOT, SetupError, Toolchain
from .proc import StepResult, error_lines, rel, run, tail

SPEC_DIR = ROOT / "assets" / "specs"
WEB_DIR = LOOP_DIR / "web"


class Gate:
    """Runs gate steps for one evidence directory."""

    def __init__(self, tc: Toolchain, evidence: Path) -> None:
        self.tc = tc
        self.evidence = evidence.resolve()
        self.evidence.mkdir(parents=True, exist_ok=True)
        self.patterns: list[str] = tc.raw["log_error_patterns"]
        self.ignore: list[str] = tc.raw["log_ignore"]

    # ---------- Godot ----------
    def _godot(self, name: str, args: list[str], timeout: float = 180, scan: bool = True,
               expect_code: int = 0) -> StepResult:
        done = run([self.tc.require("godot"), "--headless", "--path", str(ROOT), *args], self.evidence / f"{name}.log", timeout)
        errors = error_lines(done.output, self.patterns, self.ignore) if scan else []
        ok = done.code == expect_code and not errors and not done.timed_out
        detail = "" if ok else (f"exit {done.code} (expected {expect_code})\n" if done.code != expect_code else "") \
            + ("\n".join(errors[:10]) if errors else tail(done.output))
        return StepResult(name, ok, done.seconds, detail, rel(done.log))

    def godot_version(self) -> StepResult:
        done = run([self.tc.require("godot"), "--headless", "--version"], self.evidence / "godot_version.log", 30)
        want = self.tc.raw["godot"]["version_prefix"]
        ok = done.code == 0 and done.output.strip().startswith(want)
        return StepResult("godot_version", ok, done.seconds, "" if ok else f"want {want}.x, got {done.output.strip()}",
                          rel(done.log), {"version": done.output.strip()})

    def godot_import(self) -> StepResult:
        return self._godot("godot_import", ["--import"], timeout=300)

    def compile_check(self, files: list[str] | None = None) -> StepResult:
        args = ["--script", "res://tests/tools/compile_check.gd"]
        if files:
            args += ["--", *files]
        return self._godot("compile_check", args, timeout=90, scan=False)

    def godot_tests(self, suite: str, expect_code: int = 0) -> StepResult:
        report = self.evidence / f"tests_{suite}.json"
        step = self._godot(f"tests_{suite}", ["--fixed-fps", "60", "--script", "res://tests/run_tests.gd", "--",
                                              "--suite", suite, "--report", str(report)],
                           timeout=150, scan=False, expect_code=expect_code)
        data = json.loads(report.read_text(encoding="utf-8")) if report.is_file() else {}
        summary = {k: data.get(k) for k in ("passed", "failed", "assertions")}
        if step.ok or expect_code != 0:
            return StepResult(step.name, step.ok, step.seconds, step.detail, step.log, summary)
        failures = [f"{r['test']}: {'; '.join(map(str, r['problems']))[:400]}" for r in data.get("results", []) if not r["ok"]]
        return StepResult(step.name, False, step.seconds, "\n".join(failures) or step.detail, step.log, summary)

    def smoke_boot(self) -> StepResult:
        frames = str(self.tc.raw.get("smoke_frames", 300))
        return self._godot("smoke_boot", ["--fixed-fps", "60", "--quit-after", frames, "res://scenes/main.tscn"])

    def export(self, debug: bool) -> StepResult:
        web = self.tc.raw["web"]
        out_dir = ROOT / (web["debug_dir"] if debug else web["release_dir"])
        out_dir.mkdir(parents=True, exist_ok=True)
        flag = "--export-debug" if debug else "--export-release"
        name = "export_debug" if debug else "export_release"
        return self._godot(name, [flag, "Web", str(out_dir / "index.html")], timeout=600)

    # ---------- Web ----------
    def web_artifacts(self) -> StepResult:
        start = time.monotonic()
        web = self.tc.raw["web"]
        out = ROOT / web["release_dir"]
        problems = [f"missing {f}" for f in ("index.html", "index.js", "index.wasm", "index.pck") if not (out / f).is_file()]
        if (out / "index.worker.js").exists():
            problems.append("index.worker.js present: thread support is on (needs COOP/COEP); see ADR 002")
        pck_mb = (out / "index.pck").stat().st_size / 2**20 if (out / "index.pck").is_file() else 0
        total_mb = sum(p.stat().st_size for p in out.glob("*") if p.is_file()) / 2**20
        if pck_mb > web["max_pck_mb"]:
            problems.append(f"index.pck {pck_mb:.1f} MB > {web['max_pck_mb']} MB")
        if total_mb > web["max_total_mb"]:
            problems.append(f"build {total_mb:.1f} MB > {web['max_total_mb']} MB")
        return StepResult("web_artifacts", not problems, time.monotonic() - start, "\n".join(problems), "",
                          {"pck_mb": round(pck_mb, 2), "total_mb": round(total_mb, 2)})

    def branding_scan(self) -> StepResult:
        start = time.monotonic()
        cfg = self.tc.raw["branding"]
        hits = branding.scan(ROOT, branding.tracked_files(ROOT), cfg["forbidden"], cfg["allow"])
        log = self.evidence / "branding_scan.log"
        log.write_text("\n".join(str(h) for h in hits) or "clean", encoding="utf-8")
        shown = [str(h) for h in hits[:branding.MAX_REPORTED]]
        more = [f"... and {len(hits) - branding.MAX_REPORTED} more (see log)"] if len(hits) > branding.MAX_REPORTED else []
        return StepResult("branding_scan", not hits, time.monotonic() - start, "\n".join(shown + more), rel(log),
                          {"hits": len(hits), "files": len({h.path for h in hits})})

    def playtest(self, plan: str) -> StepResult:
        web = self.tc.raw["web"]
        out = self.evidence / f"playtest_{Path(plan).stem}"
        try:
            scale = float(os.environ.get("ONI_PLAYTEST_TIMEOUT_SCALE") or "1")
        except ValueError as exc:
            raise SetupError(f"ONI_PLAYTEST_TIMEOUT_SCALE must be a positive number: {exc}") from exc
        if scale <= 0:
            raise SetupError("ONI_PLAYTEST_TIMEOUT_SCALE must be a positive number")
        with serve(ROOT / web["debug_dir"], web["host"], web["port"]) as url:
            done = run([self.tc.require("node"), str(WEB_DIR / "playtest.mjs"), "--url", url, "--plan", str(WEB_DIR / "plans" / plan),
                        "--out", str(out), "--channel", self.tc.web_channel, "--timeout-scale", str(scale)],
                       self.evidence / f"playtest_{Path(plan).stem}.log",
                       int(240 * max(1.0, scale)), cwd=WEB_DIR)
        report = out / "report.json"
        data = json.loads(report.read_text(encoding="utf-8")) if report.is_file() else {}
        ok = done.code == 0 and data.get("passed") is True
        detail = "" if ok else "\n".join(data.get("errors", [])[:8]) or tail(done.output)
        return StepResult(f"playtest_{Path(plan).stem}", ok, done.seconds, detail, rel(done.log),
                          {"evidence": rel(out), "bootMs": data.get("bootMs"), "fps": data.get("fps")})

    # ---------- Assets ----------
    def specs(self) -> list[Path]:
        return sorted(SPEC_DIR.glob("*.json"))

    def blender_validate(self, spec: Path) -> StepResult:
        report = self.evidence / f"asset_{spec.stem}.json"
        done = run([self.tc.require("blender"), "-b", "--factory-startup", "--python-exit-code", "2", "--python",
                    str(ROOT / "blender" / "validate_asset.py"), "--", "--spec", str(spec), "--report", str(report)],
                   self.evidence / f"asset_{spec.stem}.log", 300)
        fails = [ln for ln in done.output.splitlines() if ln.startswith(("[FAIL]", "[SETUP]"))]
        ok = done.code == 0 and not fails
        return StepResult(f"blender_{spec.stem}", ok, done.seconds, "\n".join(fails) or ("" if ok else tail(done.output)),
                          rel(done.log))

    def previews(self, spec: Path) -> StepResult:
        start = time.monotonic()
        data = json.loads(spec.read_text(encoding="utf-8"))
        paths = [ROOT / p for p in data.get("previews", [])]
        missing = [rel(p) for p in paths if not p.is_file()]
        stale = [rel(p) for p in paths if p.is_file() and (ROOT / data["glb"]).is_file()
                 and p.stat().st_mtime + 5 < (ROOT / data["glb"]).stat().st_mtime]
        sheet = ""
        if not missing and paths and self.tc.venv_python:
            out = self.evidence / f"contact_{spec.stem}.png"
            run([self.tc.venv_python, str(LOOP_DIR / "contact_sheet.py"), "--out", str(out), *map(str, paths)],
                self.evidence / f"contact_{spec.stem}.log", 60)
            sheet = rel(out) if out.is_file() else ""
        problems = [f"missing preview {m}" for m in missing] + [f"preview older than GLB (re-render): {s}" for s in stale]
        return StepResult(f"previews_{spec.stem}", not problems, time.monotonic() - start, "\n".join(problems), "",
                          {"contact_sheet": sheet})

    # ---------- Discipline ----------
    def diff_budget(self, budget: int, base: str, allowed: list[str] | None) -> StepResult:
        start = time.monotonic()
        counted = diff_budget.count(base, self.tc.raw["diff_exclude"], allowed)
        problems = []
        if counted.total > budget:
            top = sorted(counted.per_file.items(), key=lambda kv: -kv[1])[:6]
            problems.append(f"{counted.total} changed lines > budget {budget}: " + ", ".join(f"{p} ({n})" for p, n in top))
        if counted.outside_paths:
            problems.append("files outside this loop's action surface: " + ", ".join(counted.outside_paths[:10]))
        return StepResult("diff_budget", not problems, time.monotonic() - start, "\n".join(problems), "",
                          {"changed_lines": counted.total, "budget": budget, "base": base})


def free_port(host: str, preferred: int) -> int:
    for port in (preferred, 0):
        with socket.socket() as sock:
            try:
                sock.bind((host, port))
                return sock.getsockname()[1]
            except OSError:
                continue
    raise OSError("no free port")


@contextmanager
def serve(directory: Path, host: str, port: int) -> Iterator[str]:
    """Static server for the web build; always stopped, even on failure."""
    port = free_port(host, port)
    server = subprocess.Popen([sys.executable, "-m", "http.server", str(port), "--bind", host, "--directory", str(directory)],
                              stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        deadline = time.monotonic() + 10
        while time.monotonic() < deadline:
            with socket.socket() as sock:
                if sock.connect_ex((host, port)) == 0:
                    break
            time.sleep(0.1)
        yield f"http://{host}:{port}/index.html"
    finally:
        server.terminate()
        try:
            server.wait(timeout=5)
        except subprocess.TimeoutExpired:
            server.kill()
