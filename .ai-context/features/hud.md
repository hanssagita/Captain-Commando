# Feature: HUD
<!-- Last updated: 2026-12-29 (T13c: prompts) -->

## Where it lives
- Script: `scripts/hud.gd` (`class_name Hud`, CanvasLayer; every widget is built in code, no `.tscn` content). Tests: `tests/unit/test_hud.gd`.
- Debug provider (node name `Hud` in main): `hero_bar`, `enemy_bar` (0..1 ratios), `enemy_visible`.

## Key flows
- Hero bar (top-left) follows `hero.health_changed`; initial value from `hero.health`.
- Enemy bar (top-right) shows the LAST enemy that took damage: `Hud.track(enemy)` (idempotent) connects `Enemy.damaged`; with the `stage` export set the Hud tracks every `StageManager.enemy_spawned`. Hides after `ENEMY_BAR_HIDE_TIME` (2 s of game time: hit-stop stretches it).

- Centre prompt (one Label under the top bars) is driven by `stage.phase` every frame: ADVANCE = blinking "GO >>" (ASCII on purpose: the web build has no system-font fallback, so U+2192 could render as tofu; check a web screenshot in T14) (alpha only, `visible` stays true), END = `StageManager.END_BANNER`, GAME_OVER = retry text, WALK/FIGHT = hidden. Debug state adds `go_visible`, `banner` (text only at END), `prompt_visible` and `prompt_text` (what the label really shows, so the retry prompt is provable), all read from the widget, not the phase.

## Gotchas
- `ProgressBar.step` defaults to 0.01 and silently rounds the value: the HUD sets `BAR_STEP` 0.0001 so a 40/60 bar reads 0.6667.
- Every Control must stay `MOUSE_FILTER_IGNORE` (tested) or it eats the touch joystick/buttons beneath it. The Hud sets `layer = 0` (named `HUD_LAYER`) so it always draws under `TouchLayer` (layer 1), whatever the tree order.
- Phones are 360 px tall: the stretch is 0.5x, so bars are 28 px tall and text must be >= 28 px (T13b).
- `Hud` is in `main.tscn` (node `Hud`, `hero` and `stage` wired, layer 0 under TouchLayer). Still open: touch pass-through is only checked by `mouse_filter`; confirm a real touch with both layers in the T17 web plans.
