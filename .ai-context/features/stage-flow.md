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
- Debug provider (node `Stage` in `main.tscn`): `encounter, locked, alive, spawned, phase` (WALK / FIGHT / ADVANCE / END / GAME_OVER).
- Start of the stage: `_ready` sets `hero.x_min` and `camera.min_x` to `START_LEFT_LIMIT` (-8); encounters capture and restore it like any other free limit.

## Phases and end zone
- `Phase`: WALK -> FIGHT (locked) -> ADVANCE (after each clear; the HUD shows "GO ->") -> WALK once the hero is `GO_HIDE_DISTANCE` (4 m) past the cleared lock.
- After the LAST clear (limits are NOT restored to open): hero `x_max = END_X + HERO_END_PAD` (54 + 3 = 57), camera `max_x = END_X - CAMERA_END_MARGIN` (52). Hero reaching `END_X` in ADVANCE -> phase END and `stage_ended`. Banner text: `StageManager.END_BANNER`.
- Tests that need "limits restored after a clear" use a layout with a later encounter, because the final clear applies the end-zone limits.

## Game over and retry
- `hero.died` -> phase GAME_OVER (spawning/limits freeze). After `RETRY_DELAY` (1 s) a held/pressed J, X, Space, or touch HIT/JUMP -> `Engine.time_scale = 1.0` then `on_retry` (default `reload_current_scene`).
- `touch_controls` is wired in `main.tscn` via `node_paths`. `on_retry` is a Callable so tests never reload the runner scene; it fires once (physics processing stops).

## Debug start (`?stage_start=N`)
- Only in web + debug builds (`OS.has_feature("web") and OS.is_debug_build()`), read via `JavaScriptBridge`. N is 1-based: N=1..3 stands `SKIP_LEAD_IN` (3 m) before that encounter's lock; N>3 stands before the gate with end-zone limits (phase ADVANCE). Nothing else changes: no invulnerability, no auto-kills.
- `skip_to(index)` is the testable core; `parse_stage_start(raw)` returns 0 for missing/invalid values. ADR 008 (written in T19) records the decision.


## Framing
- `ARENA_HALF_WIDTH` is 5.5 (was 7): at 1280x720 the main camera shows ~96 px/m on the mid lane (z=0), so the hero at the arena edge must stay within +-6.25 m of the pinned camera. `tests/unit/test_arena_framing.gd` projects the edges by hand (the headless test viewport is square, so `unproject_position` would lie).
- KNOWN LIMIT: the front lane (z=+3.5) is only ~4 m from the camera, where the visible half-width is about 3.9 m at 16:9 (less than the +-6 m arena edge), so a hero or enemy on the front lane can still leave the screen during a lock. Needs a camera/lane decision (pull the camera back during locks, or shrink the lane); flagged for the human playtest.

## Scene wiring (T14a)
- `main.tscn` has node `Stage` (exports hero / camera / touch_controls) and `Hud` (hero / stage) after `TouchLayer`, so Hero and Camera are ready first. Ground is 140 m wide (x -70..70; the end wall is at 57). The old static `Oni` was removed in T14b.
- Tests that set camera/hero limits by hand (`test_camera_lock.gd`) clear `Stage.encounters`, otherwise crossing x=10 would re-pin the camera.

## Open items for the human playtest (from the T14b evaluator, score 8)
- On a phone the JUMP/HIT column (x ~974-1216 px, y ~474-656) can sit over a fighter at the arena right edge or on the front lane. Decide: shift the buttons, shrink the right edge, or pull the camera back during locks.
- Enemy windup is an orange tint plus a steep backward lean; confirm in a headed run that it reads as an attack tell and not as a knockdown.
- Nothing cues the lock moment except the camera stopping; the GO prompt only appears after a clear.
- No web capture yet of GO, END banner or the retry prompt (T17 plans cover them with `?stage_start`).
- (T17 evaluator, 8/10; sign lowered afterwards, 9/10, no overlap now) The HUD banner repeats the gate sign text; "GO >>" is low-contrast over the red pillar; the end wall is an invisible clamp (nothing shows why the hero stops at x = 57); hits show only in the bars (no flash/knockback visible at 4 fps). Also: the banner is ~1170 px wide at 1280 (check wrap/overlap on a portrait or narrow phone); the gate sign is floating text with no board; hero-bar fill in two captures differed from the sampled state (probably screenshot lag at ~3 fps, unconfirmed).

## Gotchas
- Spawns are consumed in array order: list them by ascending `delay`.
- A spawn that fails to load/cast logs `push_error` and is skipped (counts as spawned), so a broken layout still unlocks.
- Set `position` BEFORE `add_child` (overlapping bodies make one ride the other as a platform).
- Spawn lanes cycle `LANE_Z` so same-time spawns on one side do not stack.
- Not done yet: stage playtest plans (T17); a web screenshot of the GO prompt and END banner.
