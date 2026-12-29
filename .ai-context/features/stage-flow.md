# Feature: Stage flow (Lantern Street)
<!-- Last updated: 2026-12-29 (T12a: ADVANCE / END phases) -->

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
- Debug provider (not yet wired in `main.tscn`; node name must be `Stage` there): `encounter, locked, alive, spawned, phase` (WALK / FIGHT / ADVANCE / END).

## Phases and end zone
- `Phase`: WALK -> FIGHT (locked) -> ADVANCE (after each clear; the HUD shows "GO ->") -> WALK once the hero is `GO_HIDE_DISTANCE` (4 m) past the cleared lock.
- After the LAST clear (limits are NOT restored to open): hero `x_max = END_X + HERO_END_PAD` (54 + 3 = 57), camera `max_x = END_X - CAMERA_END_MARGIN` (52). Hero reaching `END_X` in ADVANCE -> phase END and `stage_ended`. Banner text: `StageManager.END_BANNER`.
- Tests that need "limits restored after a clear" use a layout with a later encounter, because the final clear applies the end-zone limits.

## Gotchas
- Spawns are consumed in array order: list them by ascending `delay`.
- A spawn that fails to load/cast logs `push_error` and is skipped (counts as spawned), so a broken layout still unlocks.
- Hero death mid-fight is not handled yet (retry ticket).
- Set `position` BEFORE `add_child` (overlapping bodies make one ride the other as a platform).
- Spawn lanes cycle `LANE_Z` so same-time spawns on one side do not stack.
- Not done yet (later tickets): GAME_OVER + retry (T12b), `?stage_start` (T12c), HUD, the `Stage` node in `main.tscn` (T14).
