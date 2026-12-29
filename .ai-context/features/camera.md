# Feature: Follow camera
<!-- Last updated: 2026-12-29 (screen-lock limits) -->

## Where it lives
- Script: `scripts/follow_camera.gd` (`class_name FollowCamera`, Camera3D, `top_level = true`); node `Camera` in `main.tscn`, `target` = Hero
- Tests: `tests/unit/test_camera_and_bridge.gd::test_camera_follows_hero_on_x`

## Key flows
- `_process`: lerp to `focus + offset` (focus = target X, `focus_height`, Z only if `follow_depth`), then `look_at(focus)`.

## Screen lock
- `min_x` / `max_x` (default ±INF) clamp the focus X; `min_x == max_x` pins the camera. The stage manager sets them per encounter.
- Hero has matching `x_min` / `x_max` (clamped right after the Z clamp). Tests: `tests/unit/test_camera_lock.gd`.

## Tuning knobs
- `offset` (scene overrides via transform, script default (0, 2.6, 7.5)), `follow_speed` 6, `follow_depth` false, `focus_height` 1.2

## Conventions / gotchas
- Runs in `_process`, not physics: in hit-stop (time_scale 0.04) it slows too.
- Design brief wants screen locks at fight zones (M4+): add that here, not in the hero.
