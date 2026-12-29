# Feature: Training dummy / Oni Grunt receiver
<!-- Last updated: 2026-12-29 -->

## Where it lives
- Script: `scripts/training_dummy.gd` (`class_name TrainingDummy`)
- Scenes: `scenes/training_dummy.tscn` (capsule), `scenes/enemy_oni.tscn` is the AI `Enemy` Oni Grunt (see enemy-ai.md). The dummy-based `training_oni.tscn` was deleted in T14b: `main.tscn` has no static target; `test_hero.gd` spawns `training_dummy.tscn` at (3, 1, 0) itself
- Tests: `tests/unit/test_training_dummy.gd`

## Key flows
- `take_hit(damage, direction, knockback, launch)` → health clamps at 0, combo++, knockback/launch velocity, flash overlay, squash → label update.
- Combo window: `COMBO_WINDOW` 1 s without hits → combo 0.
- KO at 0 HP → tips over, hits ignored → after `RESPAWN_DELAY` 2 s → full health at `_home` (spawn position).

## Conventions / gotchas
- No AI, no attacks (M3 adds them). Any node with `take_hit()` on its Hurtbox's parent can be hit by the hero.
- `_home` is captured in `_ready()`: set the position BEFORE adding the node to the tree, or respawn goes to the origin.
- Flash uses `material_overlay` on every MeshInstance3D under `Visual`; GLB models get it automatically.
- Debug state: x, y, health, combo, ko.

## Tests
- `test_training_dummy::test_ko_then_respawn_at_home`, `test_combo_resets_after_window`, `test_knockback_and_launch_set_velocity`

## Related decisions
- [[006-debug-bridge-state-protocol]]
