# LOOP CONTRACT: Captain Commando

> **Do not loop on confidence. Loop on evidence.** A loop ends in PASS only when
> `tools/loop/verify_gate.py` exits 0. "Looks good" is never a stop condition.

This file defines **what** each loop may do and **how it stops**. `AGENTS.md` explains how to work in
the repo. `.claude/skills/game-feature-flow` turns a feature into a sequence of these loops.

---

## 1. Workflow graph (feature → loops)

```
 request ──► SPEC (docs/features/<slug>.md, acceptance criteria → checks) ──► HUMAN: approve spec
                 │
                 ▼  loop tickets, in dependency order
        ┌────────┴─────────┬───────────────────┐
        ▼                  ▼                   │
   L2 Asset loop      L1 Gameplay loop         │   (independent tickets may run in either order)
        │ asset-evaluator  │ godot-reviewer    │
        │ HUMAN: art gate  │                   │
        └────────┬─────────┘                   │
                 ▼                             │
           L4 Integration loop ◄───────────────┘
                 ▼
           L3 Web loop ──► playtest-evaluator ──► HUMAN: accept feature / deploy
                 ▼
         PROMOTE: .ai-context features + ADRs, spec status = done, commit
```

Allowed transitions only. A loop that needs work outside its action surface **stops** and
returns to SPEC to add or reorder tickets; it does not widen itself.

## 2. Loop profiles

| Loop | Purpose | Gate tier | Max iterations | Diff budget* | Action surface |
|---|---|---|---|---|---|
| **L1** gameplay | GDScript behaviour, scenes, unit tests | `code` | 4 | 150 | `scripts/`, `scenes/`, `tests/unit/`, `project.godot` |
| **L2** asset | Blender build scripts, GLB, specs | `asset` | 4 | 200 | `blender/`, `assets/`, `tests/asset/` |
| **L3** web | export settings, browser plans | `web` | 3 | 50 | `export_presets.cfg`, `project.godot`, `tools/loop/web/plans/` |
| **L4** integration | wire assets + code (anim trees, scenes) | `full` | 4 | 150 | `scenes/`, `scripts/`, `tests/`, `assets/specs/`, `tools/loop/web/plans/` |
| **LH** harness | change the harness itself | `harness` | 4 | 250 | `.github/`, `tools/loop/`, `tests/framework/`, `tests/tools/`, `tests/run_tests.gd`, `.claude/`, `AGENTS.md`, `LOOP.md` |

\* Changed text lines since the loop's base commit. Binaries, `.import`, `.uid`, Markdown, `docs/`
and `.ai-context/` do not count. Source of truth: `tools/loop/toolchain.json`.

## 3. The six building blocks

1. **Trigger:** a loop ticket from an approved spec, a failing gate, or a bug report with reproduction steps.
2. **Context (read before acting):** this file, `AGENTS.md`, `.ai-context/skill-map.md`, related
   `.ai-context/features/*.md` and `decisions/*.md`, the spec, and the skills the skill map names.
3. **Action policy:** touch only the loop's action surface. No drive-by refactors, renames or formatting.
   Never edit `tools/loop/fixtures/`, never weaken a test, spec budget or playtest step to get a
   PASS. Tightening is fine; loosening needs an ADR and human approval.
4. **Verification gate (checker):** `python tools/loop/run_loop.py verify` runs the loop's tier plus
   the diff budget and action-surface check. Exit 0 = PASS. Evidence goes to `build/evidence/`.
5. **State:** `.loop/state.json` (current loop), `.loop/history.jsonl` (all attempts), git commits on
   finish, `.ai-context/` for durable knowledge.
6. **Stop conditions:**
   - **SUCCESS:** gate PASS → reviewer agent PASS → context promoted → `run_loop.py finish`.
   - **FAILURE:** iteration cap reached (`DECISION: STOP`) → stop, report the last error + `git diff --stat`
     to the human. Do not start a new loop on the same ticket without new information.
   - **ESCALATION:** harness/setup error (exit 2), contradictory requirements, need to leave the action
     surface, or the same step failing twice with the same error after a changed hypothesis.

## 4. Iteration protocol (Plan → Do → Verify → Decide → Promote)

```
python tools/loop/run_loop.py start --loop L1 --goal "<one testable sentence>"
  1. PLAN    write the hypothesis: "<change> in <file> makes <check> pass"
             (L1/L4: write or extend the failing test FIRST — red before green)
  2. DO      smallest change that can make the check pass
  3. VERIFY  python tools/loop/run_loop.py verify      # inner loop may use --tier fast directly
  4. DECIDE  PASS  → step 5
             RETRY → read the FAILED STEP + evidence log, form a NEW hypothesis, back to 1
             STOP  → escalate (no more edits)
  5. REVIEW  spawn the checker agent for this loop (section 5); defects → back to 1 (counts as iteration)
  6. PROMOTE update mapped .ai-context/features/*.md (enforced), add an ADR if a structural choice was made
  7. FINISH  python tools/loop/run_loop.py verify && python tools/loop/run_loop.py finish --commit
```

## 5. Maker / checker matrix

| Loop | Objective checker (blocking) | Independent reviewer (separate agent, read-only) | Human gate |
|---|---|---|---|
| L1 | `--tier code` | `godot-reviewer` on `git diff <base>` | — |
| L2 | `--tier asset` | `asset-evaluator` on the contact sheets, rubric ≥ 7/10 | **yes:** art milestones |
| L3 | `--tier web` | `playtest-evaluator` on the playtest evidence, rubric ≥ 7/10 | **yes:** before deploy |
| L4 | `--tier full` | `godot-reviewer` + `playtest-evaluator` | feature acceptance |
| LH | `--tier harness` (checkers must still FAIL on fixtures) | `godot-reviewer` | **yes:** any change that loosens a check |

The maker never grades its own work: reviewers get the diff, evidence paths and rubric, and are not
told the maker's reasoning.

## 6. Production checklist (before running unattended)

- [ ] `python tools/loop/verify_gate.py --tier harness` is green on this machine
- [ ] spec approved; acceptance criteria each map to a test, spec field or playtest step
- [ ] loop goal is one testable sentence; ticket fits the diff budget (split it if not)
- [ ] relevant `.ai-context/` notes and ADRs read
- [ ] the failing check exists before the fix (red first)
- [ ] reviewer agent and human gate identified for this loop
