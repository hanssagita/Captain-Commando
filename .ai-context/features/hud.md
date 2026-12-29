# Feature: HUD
<!-- Last updated: 2026-12-29 (T13a: hero bar) -->

## Where it lives
- Script: `scripts/hud.gd` (`class_name Hud`, CanvasLayer; every widget is built in code, no `.tscn` content). Tests: `tests/unit/test_hud.gd`.
- Debug provider (node name `Hud` in main): `hero_bar` (0..1 ratio).

## Key flows
- Hero bar (top-left) follows `hero.health_changed`; initial value from `hero.health`.

## Gotchas
- `ProgressBar.step` defaults to 0.01 and silently rounds the value: the HUD sets `BAR_STEP` 0.0001 so a 40/60 bar reads 0.6667.
- Every Control must stay `MOUSE_FILTER_IGNORE` (tested) or it eats the touch joystick/buttons beneath it. The Hud sets `layer = 0` (named `HUD_LAYER`) so it always draws under `TouchLayer` (layer 1), whatever the tree order.
- Phones are 360 px tall: the stretch is 0.5x, so bars are 28 px tall and text must be >= 28 px (T13b).
- Not done yet (T13b): last-hit enemy bar (with `track`/`is_connected` guard), stage wiring, GO arrow, end banner, retry prompt. Touch pass-through is only checked by `mouse_filter`; check a real touch with both layers in T14.
