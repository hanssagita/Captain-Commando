# ADR 004: Zero-dependency SceneTree test runner with error capture and fixed FPS
- Date: 2026-12-29
- Status: Accepted

## Context
The project had no tests. Godot's exit code ignores `SCRIPT ERROR` and `push_error`, so a naive
headless run passes even when scripts crash. Physics tests must be deterministic.

## Decision
`tests/run_tests.gd` (extends SceneTree) discovers `tests/<suite>/test_*.gd` files that extend
`TestCase`, runs each `test_*` method on a fresh node in the tree, and exits 1 on any failed
assertion, missing `return true`, captured engine error (via an `OS.add_logger` Logger,
`tests/framework/error_capture.gd`) or per-test timeout. The gate always runs it with
`--fixed-fps 60`, so one frame is exactly 1/60 s and runs faster than real time.

## Alternatives rejected
- GUT / gdUnit4 — extra addon in the repo and web export, version churn; we need ~200 lines.
- Bare `assert()` — a failing assert stops `_initialize()` before `quit()`, so the process hangs.

## Consequences
- Tests drive input through `TouchControls` fields (the phone path); keyboard is not simulated.
- `--tier harness` proves the runner still FAILS on a broken assert, a runtime error before and
  after `await`, and `push_error`.
- `tests/` is excluded from the web export (`exclude_filter`).

## Affected files / modules
- `tests/run_tests.gd`, `tests/framework/*`, `tests/tools/compile_check.gd`, `export_presets.cfg`
