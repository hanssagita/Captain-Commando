#!/usr/bin/env python3
"""Objective verification gate (the Checker). Exit 0 = PASS, 1 = FAIL, 2 = harness/setup error.

  python tools/loop/verify_gate.py --tier fast|code|asset|web|full|harness [--loop L1] [--budget N]
                                   [--base REF] [--keep-going] [--json]

Tiers (each includes only what it lists; see LOOP.md):
  fast     compile check + unit tests                      (~5 s, inner loop / Stop hook)
  code     version, import, compile, unit tests, smoke boot (+ diff budget with --loop/--budget)
  asset    import, Blender spec validation, previews + contact sheet, Godot asset tests
  web      import, debug + release web export, artifact checks, browser playtests
  full     code + asset + web
  brand    branding scan: no retired project name / identifier in any tracked file (a burn-down meter)
  harness  selftest: proves every checker can FAIL (broken test, broken script, bad asset spec,
           bad playtest plan) and then that the real suites pass

Every run writes logs and summary.json to build/evidence/<timestamp>-<tier>/ and updates
build/evidence/latest.json. Never edit a test or spec just to make this gate pass.
"""
from __future__ import annotations

import argparse
import json
import os
import sys
import time
from datetime import datetime
from pathlib import Path
from typing import Callable

sys.path.insert(0, str(Path(__file__).resolve().parent))

from looplib import branding, config  # noqa: E402
from looplib.gates import Gate  # noqa: E402
from looplib.proc import StepResult, rel, run  # noqa: E402

TIERS = ("fast", "code", "asset", "web", "full", "harness", "brand")
EXIT_PASS, EXIT_FAIL, EXIT_SETUP = 0, 1, 2


def plan_steps(gate: Gate, tier: str) -> list[Callable[[], StepResult]]:
    web_plans = gate.tc.raw["web"]["plans"]
    code = [gate.godot_version, gate.godot_import, gate.compile_check,
            lambda: gate.godot_tests("unit"), gate.smoke_boot, gate.branding_scan]
    asset = [gate.godot_import]
    for spec in gate.specs():
        asset += [lambda s=spec: gate.blender_validate(s), lambda s=spec: gate.previews(s)]
    asset.append(lambda: gate.godot_tests("asset"))
    web = [gate.godot_import, lambda: gate.export(debug=True), lambda: gate.export(debug=False), gate.web_artifacts]
    web += [lambda p=plan: gate.playtest(p) for plan in web_plans]
    if tier == "brand":
        return [gate.branding_scan]
    if tier == "fast":
        return [gate.compile_check, lambda: gate.godot_tests("unit"), gate.branding_scan]
    if tier == "code":
        return code
    if tier == "asset":
        return asset
    if tier == "web":
        return web
    if tier == "full":
        return code + asset[1:] + web[1:]  # code already includes the brand scan
    return harness_steps(gate)


def harness_steps(gate: Gate) -> list[Callable[[], StepResult]]:
    """Maker-checker sanity: a checker that cannot fail proves nothing."""
    fixtures = config.LOOP_DIR / "fixtures"

    def runner_must_fail() -> StepResult:
        step = gate.godot_tests("selftest", expect_code=1)
        want = 4
        ok = step.ok and step.data.get("failed") == want and step.data.get("passed") == 1
        return StepResult("selftest_runner_catches_failures", ok, step.seconds,
                          "" if ok else f"expected exit 1 with {want} failed + 1 passed, got {step.data} {step.detail}", step.log)

    def compile_must_fail() -> StepResult:
        target = config.ROOT / "tests" / "_selftest_broken.gd"
        target.write_text('extends Node\nfunc f() -> void:\n\tvar x: int = "not an int"\n', encoding="utf-8")
        try:
            step = gate.compile_check(["res://tests/_selftest_broken.gd"])
        finally:
            target.unlink(missing_ok=True)
        return StepResult("selftest_compile_catches_parse_error", not step.ok, step.seconds,
                          "" if not step.ok else "compile check passed a broken script", step.log)

    def asset_must_fail() -> StepResult:
        step = gate.blender_validate(fixtures / "impossible_spec.json")
        return StepResult("selftest_asset_gate_rejects_bad_spec", not step.ok, step.seconds,
                          "" if not step.ok else "Blender validator passed an impossible spec", step.log)

    def plan_must_fail() -> StepResult:
        done = run([gate.tc.require("node"), str(config.LOOP_DIR / "web" / "playtest.mjs"), "--url", "http://127.0.0.1:9/index.html",
                    "--plan", str(fixtures / "bad_plan.json"), "--out", str(gate.evidence / "selftest_bad_plan")],
                   gate.evidence / "selftest_bad_plan.log", 60, cwd=config.LOOP_DIR / "web")
        ok = done.code == EXIT_SETUP
        return StepResult("selftest_playtest_rejects_bad_plan", ok, done.seconds,
                          "" if ok else f"expected exit 2, got {done.code}", rel(done.log))

    def rejected_plan(label: str, body: dict) -> Callable[[], StepResult]:
        def check() -> StepResult:
            plan = gate.evidence / f"selftest_{label}_plan.json"  # written here, not a fixture
            plan.write_text(json.dumps(body), encoding="utf-8")
            done = run([gate.tc.require("node"), str(config.LOOP_DIR / "web" / "playtest.mjs"), "--url", "http://127.0.0.1:9/index.html",
                        "--plan", str(plan), "--out", str(gate.evidence / f"selftest_{label}")],
                       gate.evidence / f"selftest_{label}.log", 60, cwd=config.LOOP_DIR / "web")
            ok = done.code == EXIT_SETUP
            return StepResult(f"selftest_playtest_rejects_{label}", ok, done.seconds,
                              "" if ok else f"expected exit 2, got {done.code}", rel(done.log))
        return check

    query_must_fail = rejected_plan("bad_query", {"query": "a=b;c", "steps": [{"wait": 10}]})
    repeat_must_fail = rejected_plan("bad_repeat", {"steps": [{"repeat": {"times": 0, "steps": [{"wait": 10}]}}]})
    nested_must_fail = rejected_plan("nested_repeat", {"steps": [{"repeat": {"times": 2, "steps": [
        {"repeat": {"times": 2, "steps": [{"wait": 10}]}}]}}]})

    def branding_must_catch() -> StepResult:
        start = time.monotonic()
        sample = gate.evidence / "selftest_branding"  # written here, not a fixture
        sample.mkdir(parents=True, exist_ok=True)
        retired = "Captain" + " Commando"  # built at run time so this file is clean itself
        (sample / "dirty.md").write_text(f"# {retired}\n", encoding="utf-8")
        (sample / "typo.md").write_text("Captain" + "-Comando\n", encoding="utf-8")
        (sample / "clean.md").write_text("# Oni Rush\n", encoding="utf-8")
        (sample / "env.md").write_text("set CC" + "_GODOT and CC" + "_ANYTHING_NEW\n", encoding="utf-8")
        (sample / "state.md").write_text("window.__cc" + "_state\n", encoding="utf-8")
        (sample / "schema.md").write_text("cc" + "-gate/1\n", encoding="utf-8")
        (sample / ("captain" + "_commando.md")).write_text("fine content, retired file name\n", encoding="utf-8")
        cfg = gate.tc.raw["branding"]
        names = sorted(p.name for p in sample.iterdir())
        dirty = {"dirty.md", "typo.md", "env.md", "state.md", "schema.md", "captain" + "_commando.md"}
        caught = {h.path for h in branding.scan(sample, names, cfg["forbidden"], [])}
        allowed = branding.scan(sample, names, cfg["forbidden"], sorted(dirty))
        ok = caught == dirty and not allowed
        return StepResult("selftest_branding_scan_catches_retired_name", ok, time.monotonic() - start,
                          "" if ok else f"caught={sorted(caught)} allowed_hits={allowed}", rel(sample))

    def env_names_must_be_oni() -> StepResult:
        start = time.monotonic()
        probe = sys.executable
        problems: list[str] = []
        for tool in ("godot", "blender", "node"):
            new_name, old_name = f"ONI_{tool.upper()}", "CC" + f"_{tool.upper()}"
            saved = {k: os.environ.pop(k, None) for k in (new_name, old_name)}
            try:
                os.environ[new_name] = probe
                if getattr(config.load(), tool) != probe:
                    problems.append(f"{new_name} not honoured")
                del os.environ[new_name]
                os.environ[old_name] = probe
                if getattr(config.load(), tool) == probe:
                    problems.append(f"retired {old_name} still honoured")
            finally:
                for key in (new_name, old_name):
                    os.environ.pop(key, None)
                os.environ.update({k: v for k, v in saved.items() if v is not None})
        return StepResult("selftest_env_names_are_oni", not problems, time.monotonic() - start, "; ".join(problems))

    return [gate.godot_version, gate.godot_import, runner_must_fail, compile_must_fail, asset_must_fail,
            plan_must_fail, query_must_fail, repeat_must_fail, nested_must_fail, branding_must_catch, env_names_must_be_oni, gate.compile_check, lambda: gate.godot_tests("unit"), lambda: gate.godot_tests("asset")]


def main() -> int:
    # UTF-8 (test messages contain ±, →) and live progress when piped (hooks, CI)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace", line_buffering=True)
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--tier", choices=TIERS, default="code")
    parser.add_argument("--loop", help="loop id from toolchain.json (sets budget + action surface)")
    parser.add_argument("--budget", type=int, help="max changed lines (overrides the loop's budget)")
    parser.add_argument("--base", default="HEAD", help="git ref the diff budget counts from")
    parser.add_argument("--keep-going", action="store_true", help="run every step even after a failure")
    parser.add_argument("--json", action="store_true", help="print summary JSON instead of text")
    args = parser.parse_args()
    try:
        tc = config.load()
        loop_cfg = tc.loop(args.loop) if args.loop else None
    except config.SetupError as exc:
        print(f"[SETUP] {exc}")
        return EXIT_SETUP

    evidence = config.EVIDENCE_DIR / f"{datetime.now():%Y%m%d-%H%M%S}-{args.tier}"
    evidence.mkdir(parents=True, exist_ok=True)
    gate = Gate(tc, evidence)
    steps = plan_steps(gate, args.tier)
    budget = args.budget or (loop_cfg or {}).get("budget")
    if budget:
        steps.append(lambda: gate.diff_budget(budget, args.base, (loop_cfg or {}).get("paths")))

    results: list[StepResult] = []
    start = time.monotonic()
    for step in steps:
        try:
            result = step()
        except config.SetupError as exc:
            print(f"[SETUP] {exc}")
            return EXIT_SETUP
        results.append(result)
        if not args.json:
            mark = "PASS" if result.ok else "FAIL"
            print(f"[{mark}] {result.name} ({result.seconds:.1f}s){'  ' + result.log if result.log and not result.ok else ''}")
            if not result.ok and result.detail:
                print("       " + result.detail.replace("\n", "\n       "))
        if not result.ok and not args.keep_going:
            break
    passed = all(r.ok for r in results) and len(results) == len(steps)
    summary = {"schema": "oni-gate/1", "tier": args.tier, "loop": args.loop, "passed": passed,
               "seconds": round(time.monotonic() - start, 1), "evidence": rel(evidence),
               "timestamp": datetime.now().isoformat(timespec="seconds"), "steps": [r.as_dict() for r in results]}
    (evidence / "summary.json").write_text(json.dumps(summary, indent=2), encoding="utf-8")
    (config.EVIDENCE_DIR / "latest.json").write_text(json.dumps(summary, indent=2), encoding="utf-8")
    if args.json:
        print(json.dumps(summary, indent=2))
    else:
        print(f"GATE {'PASS' if passed else 'FAIL'} tier={args.tier} ({summary['seconds']}s) evidence={summary['evidence']}")
    return EXIT_PASS if passed else EXIT_FAIL


if __name__ == "__main__":
    sys.exit(main())
