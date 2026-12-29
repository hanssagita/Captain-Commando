#!/usr/bin/env python3
"""Bounded loop runner: the state machine around Plan -> Do -> Verify -> Decide -> Promote.

  python tools/loop/run_loop.py start  --loop L1 --goal "..." [--max-iter N]
  python tools/loop/run_loop.py verify          # runs the loop's gate tier, counts one iteration
  python tools/loop/run_loop.py status
  python tools/loop/run_loop.py finish [--commit]   # needs a PASS + promoted .ai-context notes
  python tools/loop/run_loop.py abort  --reason "..."
  python tools/loop/run_loop.py guard           # used by the Stop hook (exit 2 = keep working)

State lives in .loop/state.json (gitignored); every verify appends to .loop/history.jsonl.
Exit codes: 0 ok/PASS, 1 FAIL (retry allowed), 3 STOP (iteration cap hit: escalate to human),
2 setup/usage error.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
from datetime import datetime
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from looplib import config, diff_budget  # noqa: E402

STATE = config.STATE_DIR / "state.json"
HISTORY = config.STATE_DIR / "history.jsonl"
EXIT_OK, EXIT_FAIL, EXIT_SETUP, EXIT_STOP = 0, 1, 2, 3


def now() -> str:
    return datetime.now().isoformat(timespec="seconds")


def git(*args: str) -> str:
    proc = subprocess.run(["git", *args], cwd=config.ROOT, capture_output=True, text=True)
    return proc.stdout.strip()


def load_state() -> dict | None:
    return json.loads(STATE.read_text(encoding="utf-8")) if STATE.is_file() else None


def save_state(state: dict) -> None:
    config.STATE_DIR.mkdir(exist_ok=True)
    STATE.write_text(json.dumps(state, indent=2), encoding="utf-8")


def log_history(event: dict) -> None:
    config.STATE_DIR.mkdir(exist_ok=True)
    with HISTORY.open("a", encoding="utf-8") as handle:
        handle.write(json.dumps(event) + "\n")


def require_active() -> dict:
    state = load_state()
    if state and state.get("status") == "stopped":
        raise config.SetupError(f"loop {state['id']} STOPPED at its iteration cap: escalate to the human; "
                                "start a new loop only with a new plan")
    if not state or state.get("status") not in ("running", "passed"):
        raise config.SetupError("no active loop: run `run_loop.py start --loop <id> --goal ...` first")
    return state


def cmd_start(args: argparse.Namespace, tc: config.Toolchain) -> int:
    current = load_state()
    if current and current.get("status") in ("running", "passed", "stopped"):
        raise config.SetupError(f"loop {current['id']} is still {current['status']}: finish or abort it first")
    loop_cfg = tc.loop(args.loop)
    state = {
        "id": f"{args.loop}-{datetime.now():%Y%m%d-%H%M%S}", "loop": args.loop, "name": loop_cfg["name"],
        "goal": args.goal, "tier": loop_cfg["tier"], "budget": loop_cfg["budget"], "paths": loop_cfg["paths"],
        "max_iterations": args.max_iter or loop_cfg["max_iterations"], "iteration": 0, "status": "running",
        "base_sha": git("rev-parse", "HEAD"), "dirty_at_start": bool(git("status", "--porcelain")),
        "started": now(), "attempts": [],
    }
    save_state(state)
    log_history({"event": "start", "id": state["id"], "goal": args.goal, "at": now()})
    print(f"LOOP {state['id']} started: {state['name']} tier={state['tier']} budget={state['budget']} "
          f"max_iterations={state['max_iterations']}")
    print(f"Action surface: {', '.join(state['paths'])}")
    if state["dirty_at_start"]:
        print("WARNING: working tree was dirty at start; those changes count against the diff budget.")
    print("Next: read .ai-context/ + LOOP.md, run a baseline `run_loop.py verify` if useful, then PLAN one change.")
    return EXIT_OK


def cmd_verify(_args: argparse.Namespace, _tc: config.Toolchain) -> int:
    state = require_active()
    if state["iteration"] >= state["max_iterations"]:
        state["status"] = "stopped"
        save_state(state)
        print(f"STOP: iteration cap {state['max_iterations']} already reached. Escalate to the human.")
        return EXIT_STOP
    state["iteration"] += 1
    cmd = [sys.executable, str(config.LOOP_DIR / "verify_gate.py"), "--tier", state["tier"], "--loop", state["loop"],
           "--base", state["base_sha"], "--json"]
    proc = subprocess.run(cmd, cwd=config.ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")
    try:
        summary = json.loads(proc.stdout)
    except json.JSONDecodeError:
        print(proc.stdout + proc.stderr)
        raise config.SetupError(f"gate did not return JSON (exit {proc.returncode})")
    failed = [s for s in summary["steps"] if not s["ok"]]
    attempt = {"iteration": state["iteration"], "at": now(), "passed": summary["passed"],
               "evidence": summary["evidence"], "failed_step": failed[0]["step"] if failed else None,
               "error": failed[0]["detail"][:1500] if failed else "",
               "fingerprint": git("diff", state["base_sha"], "--stat") + "\n" + git("status", "--porcelain")}
    state["attempts"].append(attempt)
    state["status"] = "passed" if summary["passed"] else "running"
    if not summary["passed"] and state["iteration"] >= state["max_iterations"]:
        state["status"] = "stopped"
    save_state(state)
    log_history({"event": "verify", "id": state["id"], **{k: attempt[k] for k in ("iteration", "passed", "failed_step", "evidence")}})
    for step in summary["steps"]:
        print(f"[{'PASS' if step['ok'] else 'FAIL'}] {step['step']} ({step['seconds']}s)")
    if summary["passed"]:
        print(f"DECISION: PASS (iteration {state['iteration']}/{state['max_iterations']}) evidence={summary['evidence']}")
        print("Next: checker review (agents), promote .ai-context notes, then `run_loop.py finish`.")
        return EXIT_OK
    print(f"FAILED STEP: {attempt['failed_step']}\n{attempt['error']}")
    if state["status"] == "stopped":
        print(f"DECISION: STOP: {state['max_iterations']} iterations used. Escalate to the human with this error and "
              "`git diff`. Do not keep trying.")
        return EXIT_STOP
    repeats = [a for a in state["attempts"] if a["failed_step"] == attempt["failed_step"] and not a["passed"]]
    hint = " Same step failed before: change hypothesis, re-read the skill for this area." if len(repeats) > 1 else ""
    print(f"DECISION: RETRY ({state['iteration']}/{state['max_iterations']}). Fix the cause, not the test.{hint}")
    return EXIT_FAIL


def changed_paths(state: dict) -> list[str]:
    return diff_budget.changed_files(state["base_sha"])


def missing_context(state: dict, tc: config.Toolchain) -> list[str]:
    """Feature notes that must be updated because their code changed (zero comprehension debt)."""
    changed = changed_paths(state)
    needed = set()
    for prefix, note in tc.raw["feature_notes"].items():
        if any(path.startswith(prefix) for path in changed):
            needed.add(note)
    return sorted(n for n in needed if f".ai-context/features/{n}" not in changed)


def cmd_finish(args: argparse.Namespace, tc: config.Toolchain) -> int:
    state = require_active()
    if state["status"] != "passed":
        print("REFUSED: last verify did not PASS. Run `run_loop.py verify` until it passes (or abort).")
        return EXIT_FAIL
    last = state["attempts"][-1]
    if last["fingerprint"] != git("diff", state["base_sha"], "--stat") + "\n" + git("status", "--porcelain"):
        print("REFUSED: files changed after the last PASS. Run `run_loop.py verify` again.")
        return EXIT_FAIL
    missing = missing_context(state, tc)
    if missing:
        print("REFUSED: promote context first. Update: " + ", ".join(f".ai-context/features/{m}" for m in missing))
        print("(Add an ADR in .ai-context/decisions/ too if you made an architectural choice.) Then verify + finish.")
        return EXIT_FAIL
    state["status"] = "complete"
    state["finished"] = now()
    save_state(state)
    log_history({"event": "finish", "id": state["id"], "iterations": state["iteration"], "at": now()})
    message = f"{'feat' if state['loop'] in ('L1', 'L4') else 'chore'}({state['name']}): {state['goal']}"
    if args.commit:
        subprocess.run(["git", "add", "-A"], cwd=config.ROOT, check=True)
        subprocess.run(["git", "commit", "-m", message, "-m",
                        f"Loop {state['id']}: {state['iteration']} iteration(s), gate tier {state['tier']} PASS, "
                        f"evidence {last['evidence']}"], cwd=config.ROOT, check=True)
        print("Committed.")
    print(f"LOOP {state['id']} COMPLETE in {state['iteration']} iteration(s). Suggested commit: {message}")
    return EXIT_OK


def cmd_status(_args: argparse.Namespace, _tc: config.Toolchain) -> int:
    state = load_state()
    if not state:
        print("No loop has been started.")
        return EXIT_OK
    print(json.dumps({k: v for k, v in state.items() if k != "attempts"}, indent=2))
    for attempt in state["attempts"]:
        print(f"  #{attempt['iteration']} {'PASS' if attempt['passed'] else 'FAIL ' + str(attempt['failed_step'])} "
              f"{attempt['evidence']}")
    return EXIT_OK


def cmd_abort(args: argparse.Namespace, _tc: config.Toolchain) -> int:
    state = load_state()
    if not state or state.get("status") not in ("running", "passed", "stopped"):
        raise config.SetupError("no running or stopped loop to abort")
    state["status"] = "aborted"
    state["abort_reason"] = args.reason
    save_state(state)
    log_history({"event": "abort", "id": state["id"], "reason": args.reason, "at": now()})
    print(f"LOOP {state['id']} aborted: {args.reason}")
    return EXIT_OK


def cmd_guard(_args: argparse.Namespace, _tc: config.Toolchain) -> int:
    """Stop-hook guard: block ending a turn while a running loop has unverified changes."""
    if not sys.stdin.isatty():
        try:
            if json.loads(sys.stdin.read() or "{}").get("stop_hook_active"):
                return EXIT_OK  # already blocked once this turn; never trap the agent in a loop
        except json.JSONDecodeError:
            pass
    state = load_state()
    if not state or state.get("status") != "running":
        return EXIT_OK
    fingerprint = git("diff", state["base_sha"], "--stat") + "\n" + git("status", "--porcelain")
    last = state["attempts"][-1] if state["attempts"] else None
    if last and last["fingerprint"] == fingerprint:
        return EXIT_OK  # last verify already covers this exact state (pass or fail reported)
    if not last and fingerprint.strip() == "":
        return EXIT_OK
    print(f"Loop {state['id']} has changes not yet verified. Run `python tools/loop/run_loop.py verify` and act on "
          "the DECISION line (or `run_loop.py abort --reason ...`).", file=sys.stderr)
    return 2


COMMANDS = {"start": cmd_start, "verify": cmd_verify, "finish": cmd_finish, "status": cmd_status,
            "abort": cmd_abort, "guard": cmd_guard}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    start = sub.add_parser("start")
    start.add_argument("--loop", required=True)
    start.add_argument("--goal", required=True)
    start.add_argument("--max-iter", type=int)
    sub.add_parser("verify")
    finish = sub.add_parser("finish")
    finish.add_argument("--commit", action="store_true")
    sub.add_parser("status")
    abort = sub.add_parser("abort")
    abort.add_argument("--reason", required=True)
    sub.add_parser("guard")
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding="utf-8", errors="replace", line_buffering=True)
    try:
        return COMMANDS[args.command](args, config.load())
    except config.SetupError as exc:
        print(f"[SETUP] {exc}")
        return EXIT_SETUP


if __name__ == "__main__":
    sys.exit(main())
