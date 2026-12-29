# Feature: Stage flow (Lantern Street)
<!-- Last updated: 2026-12-29 (T11b: delays + unlock) -->

## Where it lives
- Script: `scripts/stage_manager.gd` (`class_name StageManager`, plain Node; exports `hero`, `camera`).
- Tests: `tests/unit/test_stage_manager.gd` (builds its own floor, hero, camera; injects a tiny `encounters` layout).

## Key flows
- `encounters` = `[{lock_x, spawns: [{scene, side}]}]`. When `hero.position.x >= lock_x` of the current encounter:
  camera `min_x = max_x = lock_x`, hero `x_min/x_max = lock_x ± ARENA_HALF_WIDTH`, each spawn appears `delay` s (default 0) after the lock at `lock_x ± SPAWN_OFFSET_X` (13 m, off-screen).
- Spawned nodes are named `Enemy_<n>` (global counter): DebugBridge keys state by node name, so names must be unique.
- `alive` counts enemies via `Enemy.defeated`. When every spawn has appeared AND `alive == 0`: previous camera/hero limits are restored, `encounter += 1`, `encounter_cleared(index)` is emitted.

## Gotchas
- Spawns are consumed in array order: list them by ascending `delay`.
- A spawn that fails to load/cast logs `push_error` and is skipped (counts as spawned), so a broken layout still unlocks.
- Hero death mid-fight is not handled yet (retry ticket).
- Set `position` BEFORE `add_child` (overlapping bodies make one ride the other as a platform).
- Spawn lanes cycle `LANE_Z` so same-time spawns on one side do not stack.
- Not done yet (later tickets): real layout, debug provider, end zone, retry.
