# Feature: Stage enemies (Enemy + EnemyStats)
<!-- Last updated: 2026-12-29 (approach, hurt, KO) -->

## Where it lives
- Script: `scripts/enemy.gd` (`class_name Enemy`, CharacterBody3D), numbers in `scripts/enemy_stats.gd` (`EnemyStats` Resource)
- Per-type data: `scripts/stats/<kind>.tres` (kept under `scripts/` because L1's action surface has no `resources/`)
- Base scene: `scenes/enemy.tscn` (capsule, Hurtbox layer 4, empty `Visual`, group `enemies`); wrappers per monster inherit it (T10)
- Tests: `tests/unit/test_enemy_ai.gd` (stats setup, approach distance + facing, stops beside hero, debug state)

## Key flows
- `APPROACH`: finds the node in group `hero` (cached, re-resolved if freed), faces it (`facing` -1/+1, `Visual` yaw 0 or PI), walks X until `STOP_DISTANCE_X` (1.1 m) and aligns Z within `Z_TOLERANCE`, at `stats.move_speed`. Z is clamped to `Hero.LANE_HALF_DEPTH`.

- `take_hit(damage, direction, knockback, launch)`: ignored when DEAD; health clamps at 0; sets knockback/launch velocity, red flash overlay (`material_overlay` on every MeshInstance3D under `Visual`), squash; emits `damaged(enemy)`. Non-lethal -> `HURT` for `stats.stun_time` then `APPROACH`. Lethal -> `DEAD`, leaves group `enemies` (stage counters must not see corpses), emits `defeated(enemy)` ONCE, tips over, `queue_free()` after `KO_TIME` 0.9 s. Enemies never respawn (the TrainingDummy still does).

## Conventions / gotchas
- Same `take_hit(damage, direction, knockback, launch)` contract as Hero and TrainingDummy (added in later tickets).
- Model convention: at `Visual` yaw 0 the model faces -X (the Oni wrapper basis). Hero faces +X at yaw 0.
- **Spawn by setting `position` BEFORE `add_child`.** Two bodies overlapping at the origin make one ride the other as a moving platform and it teleports with it (seen in `test_enemy_ai`: hero jumped onto the enemy). Tests use `_place()`.
- Debug state: x, y, health, state, kind. Spawned enemies need unique explicit node names (DebugBridge keys by name).
