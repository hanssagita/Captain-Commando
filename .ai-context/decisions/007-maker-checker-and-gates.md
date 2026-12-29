# ADR 007: Maker-checker split: tiered gate, evaluator agents, human gates for art
- Date: 2026-12-29
- Status: Accepted

## Context
The agent that writes a change is a poor judge of it. Game work has objective parts (compiles,
tests, budgets, boots in a browser) and subjective parts (looks good, feels good).

## Decision
1. **Objective checker:** `tools/loop/verify_gate.py --tier fast|code|asset|web|full|harness`
   (exit 0 is the only PASS), driven by `run_loop.py` with per-loop iteration caps (3–4), diff budgets
   and action surfaces from `toolchain.json`.
2. **Independent reviewers** (separate context, read-only): `godot-reviewer` (code diff),
   `asset-evaluator` (contact sheets vs `docs/art-rubric.md`, score ≥ 7/10),
   `playtest-evaluator` (screenshots + reports vs `docs/playtest-rubric.md`, score ≥ 7/10).
3. **Human gate:** required to accept art milestones and before any deploy.
4. **Context gate:** `run_loop.py finish` refuses until mapped feature notes are updated.

## Alternatives rejected
- Self-review ("looks good") as a stop condition — loops on confidence, not evidence.
- One global 50-line diff budget — too small for scene and animation wiring; per-loop budgets instead.

## Consequences
- Evaluator scores below threshold send the loop back to the maker with the listed defects. They
  never override a failing gate.
- `--tier harness` must stay green; it proves each checker can still fail.

## Affected files / modules
- `tools/loop/*`, `.claude/agents/*`, `docs/*-rubric.md`, `LOOP.md`, `AGENTS.md`
