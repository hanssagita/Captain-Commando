---
name: loop-engineering
description: Runs ONE bounded, evidence-gated development loop in Captain Commando (Godot 4.8 web brawler + Blender assets) using tools/loop/run_loop.py and verify_gate.py: plan, smallest change, gate, decide, independent review, promote .ai-context, finish. Use for /loop-engineering, a focused fix or change, a loop ticket from a feature spec, "make the tests pass", or any iterate-until-green request in this repo. For a whole feature use game-feature-flow first.
---

# Loop engineering (Captain Commando)

Contract: `LOOP.md`. Manual: `AGENTS.md`. Never loop on confidence; loop on gate exit codes.

## 1. Pre-flight (no edits yet)
1. Pick the loop type from `LOOP.md` §2: **L1** gameplay · **L2** asset · **L3** web · **L4** integration · **LH** harness.
   If the work spans types, it is a feature: use `game-feature-flow` instead.
2. Read `.ai-context/skill-map.md` and load the skills it lists for this task; read the touched
   `.ai-context/features/*.md` and linked ADRs.
3. Write the goal as ONE testable sentence ("Hero plays `walk` while moving and `idle` when stopped").
4. Start: `python tools/loop/run_loop.py start --loop <L1|L2|L3|L4|LH> --goal "<sentence>"`
   (refuses if another loop is active: `status`, then `finish` or `abort --reason`).

## 2. Iterate (cap from toolchain.json: 3–4)
For each iteration:
- **PLAN**: one hypothesis, in writing: `<change> in <file> makes <check> pass`.
  - L1/L4: write or extend the test first and see it FAIL (`--tier fast`) before writing the fix.
  - L2: put new budgets / required bones / animations in `assets/specs/<id>.json` first (red), then
    change the Blender build script and re-run it (`blender -b --python blender/<script>.py -- "<abs project>"`).
  - L3: add or extend a plan in `tools/loop/web/plans/` (steps reference: `tools/loop/web/README.md`).
- **DO**: the smallest change inside the action surface. No refactors, renames or reformatting nearby.
- **VERIFY**: `python tools/loop/verify_gate.py --tier fast` for quick inner checks (does not count),
  then `python tools/loop/run_loop.py verify` (counts one iteration; runs the loop's tier + diff budget).
- **DECIDE**, from the printed `DECISION:` line:
  - `PASS` → go to §3.
  - `RETRY` → open only the failed step's log (path printed), find the root cause, form a NEW hypothesis.
    Fix the code, never the test/spec/plan/fixture. If the same step fails twice, re-read the skill for that area.
  - `STOP` (exit 3) → stop editing. Report to the human: goal, last failed step + error, `git diff --stat`,
    evidence path, and your best guess at what is blocking. Do not start another loop on the same goal.
  - exit 2 (`[SETUP]`) → harness or environment issue: report it; don't work around it by editing checks.

## 3. Independent review (checker ≠ maker)
Spawn the reviewer for the loop type with the Agent tool. Give it ONLY: base sha (`run_loop.py status`),
goal sentence, evidence dir. Do not include your reasoning.
| Loop | Reviewer |
|---|---|
| L1, LH | `godot-reviewer` |
| L2 | `asset-evaluator` (score ≥ 7) → then ask the human to approve art milestones |
| L3 | `playtest-evaluator` (score ≥ 7) |
| L4 | `godot-reviewer` + `playtest-evaluator` |
A FAIL verdict or critical/high defect → back to §2 (fix, `run_loop.py verify` again).

## 4. Promote context, then finish
1. Update every `.ai-context/features/<note>.md` mapped to the changed paths (`toolchain.json` `feature_notes`):
   new flows, tuning knobs, **concrete gotchas found during this loop**, new tests. Bump the date.
2. Structural or technical choice made? Add `.ai-context/decisions/NNN-<slug>.md` and list it in `decisions/README.md`.
3. New skill lesson ("skill X was wrong/insufficient for Y")? Add it to `.ai-context/skill-map.md`.
4. `python tools/loop/run_loop.py verify` (notes changed the tree) → `python tools/loop/run_loop.py finish --commit`.
   `finish` refuses if the last verify wasn't PASS, files changed since, or mapped notes are missing.

## 5. Report to the user
Goal · PASS/STOP · iterations used · files changed (`git diff --stat`) · reviewer verdict + score ·
context files updated · evidence path · anything needing human eyes (art approval, device test).
