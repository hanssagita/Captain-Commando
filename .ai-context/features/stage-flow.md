# Feature: Stage flow (Lantern Street)
<!-- Last updated: 2026-12-29 (T11c: layout + debug provider) -->

## Where it lives
- Script: `scripts/stage_manager.gd` (`class_name StageManager`, plain Node; exports `hero`, `camera`).
- Tests: `tests/unit/test_stage_manager.gd` (builds its own floor, hero, camera; injects a tiny `encounters` layout).

## Key flows
- `encounters` = `[{lock_x, spawns: [{scene, side}]}]`. When `hero.position.x >= lock_x` of the current encounter:
  camera `min_x = max_x = lock_x`, hero `x_min/x_max = lock_x ± ARENA_HALF_WIDTH`, each spawn appears `delay` s (default 0) after the lock at `lock_x ± SPAWN_OFFSET_X` (13 m, off-screen).
- Spawned nodes are named `Enemy_<n>` (global counter): DebugBridge keys state by node name, so names must be unique.
- `alive` counts enemies via `Enemy.defeated`. When every spawn has appeared AND `alive == 0`: previous camera/hero limits are restored, `encounter += 1`, `encounter_cleared(index)` is emitted.

## Layout (`StageManager.ENCOUNTERS`, copied into `encounters`)
- E1 lock 10: Oni R, Oni L (+2.5 s). E2 lock 26: Karakasa R, Karakasa L (+0.5), Kappa R (+4). E3 lock 42: Blue Oni R, Kappa L (+1), Oni R (+5), Karakasa L (+6).
- Debug provider (not yet wired in `main.tscn`; node name must be `Stage` there): `encounter, locked, alive, spawned, phase` (WALK / FIGHT).

## Gotchas
- Spawns are consumed in array order: list them by ascending `delay`.
- A spawn that fails to load/cast logs `push_error` and is skipped (counts as spawned), so a broken layout still unlocks.
- Hero death mid-fight is not handled yet (retry ticket).
- Set `position` BEFORE `add_child` (overlapping bodies make one ride the other as a platform).
- Spawn lanes cycle `LANE_Z` so same-time spawns on one side do not stack.
- Not done yet (later tickets): end zone + more phases (T12), retry, HUD, the `Stage` node in `main.tscn` (T14).
