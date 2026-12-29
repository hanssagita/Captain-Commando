# Feature: Stage enemies (Enemy + EnemyStats)
<!-- Last updated: 2026-12-29 (skeleton) -->

## Where it lives
- Script: `scripts/enemy.gd` (`class_name Enemy`, CharacterBody3D), numbers in `scripts/enemy_stats.gd` (`EnemyStats` Resource)
- Per-type data: `scripts/stats/<kind>.tres` (kept under `scripts/` because L1's action surface has no `resources/`)
- Base scene: `scenes/enemy.tscn` (capsule, Hurtbox layer 4, empty `Visual`, group `enemies`); wrappers per monster inherit it (T10)
- Tests: `tests/unit/test_enemy_ai.gd`

## Conventions / gotchas
- Same `take_hit(damage, direction, knockback, launch)` contract as Hero and TrainingDummy (added in later tickets).
- Model convention: at `Visual` yaw 0 the model faces -X (the Oni wrapper basis). Hero faces +X at yaw 0.
- **Spawn by setting `position` BEFORE `add_child`.** Two bodies overlapping at the origin make one ride the other as a moving platform and it teleports with it (seen in `test_enemy_ai`: hero jumped onto the enemy). Tests use `_place()`.
- Debug state: x, y, health, state, kind. Spawned enemies need unique explicit node names (DebugBridge keys by name).
