# Implementation Report: Lantern Street stage slice

## Summary
One original Oni Rush stage, "Lantern Street", is playable in the web build: a dusk street with shopfronts, paper
lanterns and a torii gate; three screen-locking fights against four enemy kinds (Oni Grunt, Blue Oni, Karakasa, Kappa);
hero HP, death and retry; a HUD with hero and enemy bars and a "GO >>" prompt; and, after the last fight, a
"STAGE 1 - STILL IN DEVELOPMENT" banner and gate sign with an end wall the hero cannot pass.

It is **not** a copy of any existing game. The plan (and this work) uses the same genre structure (street, lock-in
waves, GO prompt, end wall) with original names, characters, layout and art, as AGENTS.md requires.

## Assessment vs Reality
| Metric | Predicted (Plan) | Actual |
|---|---|---|
| Complexity | Large | Large; 19 tickets became ~40 loops after splits |
| Confidence | 7/10 | Code and gates done as planned; art quality and feel still need a human |
| Files changed (vs main) | ~35 | 86 under scripts/scenes/tests/assets/blender/tools, ~103 tracked files in total |
| Unit tests | ~14 new | 100 unit tests pass in the full gate |

## Tasks completed
| # | Task | Status | Notes |
|---|---|---|---|
| T1 | Camera and hero X limits | Done | |
| T2 | Hero HP, hurt, death | Done | |
| T3-T5 | Enemy base, stats, AI, 2-attacker cap, knockdown | Done | stats are `.tres` in `scripts/stats/`, not `resources/` |
| T6-T9 | Blender merge-by-material, 3 new monsters | Done | asset-evaluator 7 each (Blue Oni, Karakasa, Kappa); human art approval pending |
| T10 | Enemy scenes | Done | split into T10 + T10b |
| T11 | StageManager | Done | split into 3 loops (diff budget) |
| T12 | Arena framing | Done | `ARENA_HALF_WIDTH` 5.5 (not wider: hero left the screen at +-7) |
| T13 | HUD | Done | split into 3 loops; prompt is ASCII "GO >>" instead of an arrow glyph |
| T14 | Main-scene integration, old tests migrated | Done | one loop hit its iteration cap (STOP), was aborted and re-planned as T14a/b |
| T15 | Street dressing | Done | procedural in `stage_dressing.gd`, not a hand-authored `.tscn`; split a/b |
| T16 | Lanterns and torii gate | Done | |
| T17 | Stage web plans | Done | needed two harness loops first: plan `query` and a `repeat` step |
| T18 | Register plans, note mappings | Done | |
| T19 | Promotion | Done | ADRs 008-010, feature spec, brief milestones, this report |

## Validation results
| Level | Status | Notes |
|---|---|---|
| Static / compile | Pass | `compile_check` over all scripts |
| Unit tests | Pass | 100 tests, 0 failures |
| Asset gate | Pass | 5 specs (hero + 4 enemies) |
| Web export | Pass | debug + release; pck 0.85 MB of 25 MB |
| Browser playtests | Pass | smoke, touch, stage_end, stage_fight |
| Harness self-test | Pass | every checker proven able to fail, incl. new bad-query and bad-repeat |
| Independent reviewers | Pass | godot-reviewer PASS on every loop and playtest-evaluator 7-9 on web loops, as reported during the session (verdicts are not stored in the repo; `.loop/history.jsonl` only logs start/verify/finish) |

## Deviations from the plan (what and why)
- Tickets were split (T10, T11, T12, T13, T14, T15) because the diff budget counts tests and deletions. Budgets were never raised; two attempts that would have deleted assertions or raised a triangle budget were refused and replaced by splitting.
- **L3 fix not in the plan:** the web export shipped every evidence PNG under `build/` (pck 27.3 MB, over the 25 MB budget). `export_presets.cfg` now excludes `build/*` (and `tests/*`, `assets/specs/*`).
- Two harness additions the plan did not list, both proven by harness self-tests: plan `query`, and a `repeat` step.
- `stage_fight.json` does not clear a fight. A blind button-masher cannot win encounter 1 (it went from 100 to 2 HP), so the plan engages, dies, and retries. Clearing and GO-after-clear are covered by unit tests; the GO prompt appears in `stage_end.json` through `?stage_start=4`.
- A debug-only `?stage_start=N` URL parameter (ADR 008) was added, as assumed in the plan.
- The gate sign was lowered after the playtest evaluator saw the HUD banner overlap it.
- Old `Oni.health` probes were migrated to a spawned dummy / `Enemy_1`, same assertions (the one documented test change).

## Issues encountered
- Overlapping physics bodies ride each other: set `position` before `add_child`.
- The headless test viewport is square, so `unproject_position` lies; framing is projected by hand.
- A plan assertion raced the HUD by a frame (`Hud.banner` right after `Stage.phase == END`): fixed with `until` (same condition).
- `String.to_int` on an overflowing `stage_start` logged an engine error: input length is capped.
- Headless `MultiMesh` does not store instance transforms: tests read `lantern_positions`.

## Needs a human (not done, cannot be done by an agent)
1. Approve the art: Blue Oni, Karakasa, Kappa and the street (asset-evaluator 7-8 is not human approval).
2. Play it on desktop and on a phone in landscape (and ideally portrait). Open items: JUMP/HIT over a fighter at the right edge, a front-lane fighter leaving the screen, the windup tell, no cue for the lock moment, banner width on narrow screens, no visible end wall, hit feedback at 60 fps.
3. Confirm the originality review (AC10).
4. Decide on tuning: two Oni at once can kill an idle or button-mashing hero from full health.

## Next steps
- [ ] Human play test and art approval
- [ ] `/code-review` of `main..feat/lantern-street-stage-slice`
- [ ] Create a PR once approved. **Nothing has been pushed or deployed.**
