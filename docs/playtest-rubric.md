# Playtest rubric (playtest-evaluator)

Scored from a web gate run: `build/evidence/<run>/playtest_*/` (PNG captures, `report.json` with
per-capture game state) and, when present, a headed session or video. Each criterion is 0–2. Total /10.
**PASS ≥ 7 and no criterion at 0.**

| # | Criterion | 0 | 1 | 2 |
|---|---|---|---|---|
| 1 | **Readability** | player or enemy hidden, cut off, or same colour as the ground | readable but HUD/labels overlap characters | characters, HP/combo and controls all readable at 1280×720 |
| 2 | **Feedback** (game feel) | hits show no visible change | state changes, but captures show weak feedback (no flash / knockback visible) | hit flash, knockback or launch visible; numbers in state agree with the screen |
| 3 | **Controls layout** | touch buttons cover the play area or unreachable | usable but crowd the characters | thumbs reach the joystick and buttons without covering the fight |
| 4 | **State ↔ screen agreement** | screenshot contradicts `report.json` state (e.g. HP drop not shown) | minor lag (label one hit behind) | everything shown matches the reported state |
| 5 | **Stability** | console errors, blank frames, failed requests | warnings that matter (asset 404 that falls back) | zero errors; boot < 10 s headless |

Rules
- Cite the file and what you see. A defect without evidence does not count.
- FPS from headless runs is software-rendered (about 5 fps). Never score performance from it (ADR 005).
- Suggest the smallest change that would raise each low score, naming files from `.ai-context/features/`.
