# Feature: Loop harness (AI development flow)
<!-- Last updated: 2026-12-29 -->

## Where it lives
- Contract: `LOOP.md`; manual: `AGENTS.md`; skills: `.claude/skills/loop-engineering`, `.claude/skills/game-feature-flow`
- Gate: `tools/loop/verify_gate.py` + `tools/loop/looplib/` (config, proc, gates, diff_budget)
- Loop state machine: `tools/loop/run_loop.py` → `.loop/state.json`, `.loop/history.jsonl` (gitignored)
- Hooks: `tools/loop/hooks/post_edit.py` (compile check per edited .gd), `run_loop.py guard` (Stop hook)
- Godot tests: `tests/run_tests.gd`, `tests/framework/`, `tests/tools/compile_check.gd`
- Browser: `tools/loop/web/playtest.mjs`, `tools/loop/web/plans/*.json`
- Observability: `scripts/debug/debug_bridge.gd` (autoload)
- Self-test fixtures: `tools/loop/fixtures/` (never edit them to make a gate pass)
- Evidence: `build/evidence/<timestamp>-<tier>/` + `build/evidence/latest.json`

## Key flows
- Loop: `run_loop.py start --loop L1 --goal ...` → edit → `run_loop.py verify` (gate tier + diff budget vs loop base) → DECISION PASS / RETRY / STOP → reviewers → update notes → `run_loop.py finish [--commit]`.
- Gate tiers timing (2026-12-29): fast 1 s, code 4 s, asset 9 s, harness 8 s, web 40 s.

## Conventions / gotchas
- Godot exit codes ignore script errors: the runner captures them through a Logger, and the gate also scans logs for `SCRIPT ERROR` / `ERROR:`.
- Never load the running script itself with `CACHE_MODE_IGNORE` (compile_check skips itself; doing it corrupted the script and hung the run).
- `compile_check` skips hidden folders: `.agents/skills/**` contains sample `.gd` files that are not project code.
- A GDScript error inside `_initialize()` before `quit()` hangs Godot; gate steps have timeouts (exit 124 = timeout).
- Python output is line-buffered (`sys.stdout.reconfigure`) so progress shows when piped.
- The diff budget counts from the loop's `base_sha`, excludes binaries, `.import`, `.uid`, `*.md`, `.ai-context/`, `docs/`.

## Related decisions
- [[004-scenetree-test-runner]], [[005-loop-harness-location-and-tooling]], [[006-debug-bridge-state-protocol]], [[007-maker-checker-and-gates]]
