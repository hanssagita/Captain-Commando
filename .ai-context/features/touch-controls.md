# Feature: Touch controls
<!-- Last updated: 2026-12-29 -->

## Where it lives
- Script: `scripts/touch_controls.gd` (`class_name TouchControls`, full-rect Control in `main.tscn` TouchLayer)
- Tests: `tests/unit/test_touch_controls.gd`; browser: `tools/loop/web/plans/touch.json`

## Key flows
- `_input` → ScreenTouch press: HIT button (bottom-right), else JUMP button, else left half = joystick origin; each control tracks its own finger index (multitouch).
- ScreenDrag on the stick finger → `move_vector = (pos - origin) / STICK_RADIUS`, limited to length 1.
- Hero reads `move_vector`, `jump_pressed`, `attack_pressed` every physics frame.

## Conventions / gotchas
- Button centres depend on `size`: HIT = (W-120, H-120), JUMP = (W-250, H-190) in canvas units. In a 1280×720 browser view these are fractions (0.906, 0.833) and (0.805, 0.736); other aspect ratios change the fractions (stretch `canvas_items` + `expand`).
- `emulate_touch_from_mouse=true`: mouse clicks on the left half start the joystick on desktop.
- Browser touch tests must send all touch events through ONE CDP session (`playtest.mjs` caches it); a new session per event fails with "Must send a TouchStart first".

## Related decisions
- [[004-scenetree-test-runner]] — tests drive input through this node
