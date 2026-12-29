# Feature: Hero combat (Asahi)
<!-- Last updated: 2026-12-29 (health, hurt, death) -->

## Where it lives
- Script: `scripts/hero.gd` (`class_name Hero`, CharacterBody3D)
- Scene: `scenes/hero_asahi.tscn` (Shape, Visual/Model = `hero_asahi.glb`, Visual/Fist placeholder, Hitbox Area3D)
- Placed in: `scenes/main.tscn` node `Hero` (x = -3), `touch_controls` wired through `node_paths`
- Tests: `tests/unit/test_hero.gd`

## Key flows
- Move: `_physics_process` → `_update_free` → keyboard (`is_physical_key_pressed` WASD/arrows) + `TouchControls.move_vector` → velocity X/Z → `move_and_slide` → Z clamped to ±`LANE_HALF_DEPTH`.
- Jump: Space / touch JUMP while `is_on_floor()` → `velocity.y = JUMP_VELOCITY`.
- Combo: attack press edge (J/X/touch HIT) on floor → `_start_attack(0)` → windup / active / recovery from `ATTACKS[i]`; a press during an attack sets `_attack_buffered`; at `active_end` a buffered press chains to the next hit (3 hits total).
- Hit: during the active window `_check_hits` → overlapping Area3D parents with `take_hit()` → damage / knockback / launch → `attack_landed(combo_index, target)` signal → `_apply_hitstop()`.
- Hit-stop: `Engine.time_scale = 0.04` for `hitstop` seconds (real time timer, `ignore_time_scale`), then 1.0.

## Tuning knobs
- `WALK_SPEED` 5.0, `JUMP_VELOCITY` 6.5, `LANE_HALF_DEPTH` 3.5, `TURN_RATE`, `HITSTOP_TIME_SCALE`
- `ATTACKS[]`: windup / active / recovery (s), damage 8/9/16, knockback, launch, hitstop, reach, fist_scale

## Conventions / gotchas
- **Input buffer is one boolean.** Several presses inside the same attack queue only ONE follow-up hit. Tests and playtests must press once per combo step (`test_three_hit_combo...` waits for `combo_index` to advance).
- Attacks cannot start in the air (`is_on_floor()` check); there is no jump attack yet.
- Hit detection uses physics layer 4 (hurtboxes): Hero `Hitbox.collision_mask = 4`, enemy `Hurtbox.collision_layer = 4`.
- Hit-stop changes the global `Engine.time_scale`; anything new that animates during hit-stop must decide whether to ignore time scale. The test runner resets it after every test.
- Hero and enemy bodies collide (layer 1); walking into an enemy/dummy stops at ~0.9 m centre distance, inside combo reach. Combo tests spawn their own `TrainingDummy` (main.tscn has no static target).
- Visual facing: `Visual.rotation.y` lerps to 0 / PI. The model sits under `Visual/Model` with a 90° basis. Browser screenshots (2026-12-29) show Asahi and the Oni closer to front-facing than profile; check model orientation before M2b animation work.
- `x_min` / `x_max` (default ±INF) clamp hero X after `move_and_slide()` (stage screen locks). Do not set them from anywhere but the stage manager.
- **Health (stage slice):** `MAX_HEALTH` 100, `health`, signals `health_changed(current, max)` and `died`. `take_hit(damage, direction, knockback, launch)` has the same contract as enemies: ignored while DEAD or in i-frames (`IFRAME_TIME` 0.8 s); otherwise cancels any attack (`_cancel_attack`), applies knockback, enters `HURT` for `HURT_TIME` 0.25 s, or `DEAD` at 0 HP (emits `died` once, input ignored, visual tips over).
- Hero joins group `hero` (enemies find it there) and has a `Hurtbox` Area3D on **layer 8** (enemy attack hitboxes use mask 8).
- Debug state (`get_debug_state`): x, y, z, vy, on_floor, facing, state, combo_index, health. Keep it read-only.

## Tests
- `test_hero::test_walks_right_at_walk_speed` — 0.5 s at full stick = 2.5 m ± 0.2
- `test_hero::test_three_hit_combo_damages_dummy_and_restores_time_scale` — damage 33, signals [0,1,2], time_scale back to 1
- `test_hero_health::*` — hurt, i-frames, stagger end, attack cancel, death once
- `test_hero_health::test_hurtbox_layer_and_debug_state` — layer 8, group, debug health
- `test_hero::test_lane_depth_is_clamped`, `test_jump_rises_and_lands`, `test_cannot_attack_in_air`

## Related decisions
- [[004-scenetree-test-runner]] — how these tests run
- [[006-debug-bridge-state-protocol]] — debug state contract
