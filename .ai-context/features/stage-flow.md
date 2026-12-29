# Feature: Stage flow (Lantern Street)
<!-- Last updated: 2026-12-29 (T12c: ?stage_start) -->

## Where it lives
- Script: `scripts/stage_manager.gd` (`class_name StageManager`, plain Node; exports `hero`, `camera`).
- Tests: `tests/unit/test_stage_manager.gd` (builds its own floor, hero, camera; injects a tiny `encounters` layout).

## Key flows
- `encounters` = `[{lock_x, spawns: [{scene, side}]}]`. When `hero.position.x >= lock_x` of the current encounter:
  camera `min_x = max_x = lock_x`, hero `x_min/x_max = lock_x ± ARENA_HALF_WIDTH`, each spawn appears `delay` s (default 0) after the lock at `lock_x ± SPAWN_OFFSET_X` (13 m, off-screen).
- Spawned nodes are named `Enemy_<n>` (global counter): DebugBridge keys state by node name, so names must be unique.
- `enemy_spawned(enemy)` fires right after the enemy is added (the Hud tracks it for the enemy bar).
- `alive` counts enemies via `Enemy.defeated`. When every spawn has appeared AND `alive == 0`: previous camera/hero limits are restored, `encounter += 1`, `encounter_cleared(index)` is emitted.

## Layout (`StageManager.ENCOUNTERS`, copied into `encounters`)
- E1 lock 10: Oni R, Oni L (+2.5 s). E2 lock 26: Karakasa R, Karakasa L (+0.5), Kappa R (+4). E3 lock 42: Blue Oni R, Kappa L (+1), Oni R (+5), Karakasa L (+6).
- Debug provider (not yet wired in `main.tscn`; node name must be `Stage` there): `encounter, locked, alive, spawned, phase` (WALK / FIGHT / ADVANCE / END / GAME_OVER).

## Phases and end zone
- `Phase`: WALK -> FIGHT (locked) -> ADVANCE (after each clear; the HUD shows "GO ->") -> WALK once the hero is `GO_HIDE_DISTANCE` (4 m) past the cleared lock.
- After the LAST clear (limits are NOT restored to open): hero `x_max = END_X + HERO_END_PAD` (54 + 3 = 57), camera `max_x = END_X - CAMERA_END_MARGIN` (52). Hero reaching `END_X` in ADVANCE -> phase END and `stage_ended`. Banner text: `StageManager.END_BANNER`.
- Tests that need "limits restored after a clear" use a layout with a later encounter, because the final clear applies the end-zone limits.

## Game over and retry
- `hero.died` -> phase GAME_OVER (spawning/limits freeze). After `RETRY_DELAY` (1 s) a held/pressed J, X, Space, or touch HIT/JUMP -> `Engine.time_scale = 1.0` then `on_retry` (default `reload_current_scene`).
- `touch_controls` export must be wired in `main.tscn` (T14). `on_retry` is a Callable so tests never reload the runner scene; it fires once (physics processing stops).

## Debug start (`?stage_start=N`)
- Only in web + debug builds (`OS.has_feature("web") and OS.is_debug_build()`), read via `JavaScriptBridge`. N is 1-based: N=1..3 stands `SKIP_LEAD_IN` (3 m) before that encounter's lock; N>3 stands before the gate with end-zone limits (phase ADVANCE). Nothing else changes: no invulnerability, no auto-kills.
- `skip_to(index)` is the testable core; `parse_stage_start(raw)` returns 0 for missing/invalid values. ADR 008 (written in T19) records the decision.

## Framing
- `ARENA_HALF_WIDTH` is 5.5 (was 7): at 1280x720 the main camera shows ~96 px/m on the mid lane (z=0), so the hero at the arena edge must stay within +-6.25 m of the pinned camera. `tests/unit/test_arena_framing.gd` projects the edges by hand (the headless test viewport is square, so `unproject_position` would lie).
- KNOWN LIMIT: the front lane (z=+3.5) is only ~4 m from the camera, where the visible half-width is about 3.9 m at 16:9 (less than the +-6 m arena edge), so a hero or enemy on the front lane can still leave the screen during a lock. Needs a camera/lane decision (pull the camera back during locks, or shrink the lane); flagged for the human playtest.

## Gotchas
- Spawns are consumed in array order: list them by ascending `delay`.
- A spawn that fails to load/cast logs `push_error` and is skipped (counts as spawned), so a broken layout still unlocks.
- Set `position` BEFORE `add_child` (overlapping bodies make one ride the other as a platform).
- Spawn lanes cycle `LANE_Z` so same-time spawns on one side do not stack.
- Not done yet (later tickets): HUD, the `Stage` node in `main.tscn` (T14).
