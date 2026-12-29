# Feature: Stage enemies (Enemy + EnemyStats)
<!-- Last updated: 2026-12-29 (approach, swing, slots, hurt, KO, wrapper scenes) -->

## Where it lives
- Script: `scripts/enemy.gd` (`class_name Enemy`, CharacterBody3D), numbers in `scripts/enemy_stats.gd` (`EnemyStats` Resource)
- Per-type data: `scripts/stats/<kind>.tres` (kept under `scripts/` because L1's action surface has no `resources/`)
- Base scene: `scenes/enemy.tscn` (capsule, Hurtbox layer 4, empty `Visual`, group `enemies`); monster wrappers are INHERITED scenes: `scenes/enemy_oni.tscn`, `enemy_oni_blue.tscn`, `enemy_karakasa.tscn`, `enemy_kappa.tscn` = `instance=enemy.tscn` + `stats = <kind>.tres` + `Visual/Model` (GLB, same 90 deg basis and -1.0 y offset as the Oni wrapper). The old dummy-based Oni wrapper lives on as `scenes/training_oni.tscn` (static `Oni` in main.tscn until the stage replaces it)
- Tests: `tests/unit/test_enemy_scenes.gd` (wrappers load with stats + model, feet on the ground, flash overlay), `tests/unit/test_enemy_ai.gd` (stats setup, approach + facing, hurt/KO, swing timing, miss, cancel, slot cap of 2 with 4 attackers, hold-back gets a turn, slot release, windup lean; the yellow tint is checked by eye in screenshots only)

## Key flows
- `APPROACH`: finds the node in group `hero` (cached, re-resolved if freed), faces it (`facing` -1/+1, `Visual` yaw 0 or PI), walks X until `STOP_DISTANCE_X` (1.1 m) and aligns Z within `Z_TOLERANCE`, at `stats.move_speed`. Z is clamped to `Hero.LANE_HALF_DEPTH`.

- `take_hit(damage, direction, knockback, launch)`: ignored when DEAD; health clamps at 0; sets knockback/launch velocity, red flash overlay (`material_overlay` on every MeshInstance3D under `Visual`), squash; emits `damaged(enemy)`. Non-lethal -> `HURT` for `stats.stun_time` then `APPROACH`. Lethal -> `DEAD`, leaves group `enemies` (stage counters must not see corpses), emits `defeated(enemy)` ONCE, tips over, `queue_free()` after `KO_TIME` 0.9 s. Enemies never respawn (the TrainingDummy still does).

- Swing: in `APPROACH`, if the hero is alive, within `stats.attack_range` on X and `ATTACK_Z_TOLERANCE` (0.6) on Z, and the cooldown is over -> `WINDUP` -> `ACTIVE` (hitbox `monitoring` on, forward `lunge_speed`, one hit per swing via `_swing_landed`) -> `RECOVER` -> `APPROACH` (cooldown = `stats.cooldown`). The hitbox is an Area3D with mask 8 (hero hurtbox); it calls `victim.take_hit(damage, Vector3(facing,0,0), knockback, 0)`. `take_hit` calls `_end_swing()`, so any hit cancels the swing. Each enemy builds its own BoxShape3D from `stats.reach` in `_ready` (sub-resources in a shared scene are shared between instances).
- **Attack slots:** an enemy joins group `attacking` in `_begin_swing()` and leaves in `_end_swing()` (also called by every `take_hit`, so a cancelled or killed attacker frees its slot). Swing only starts if `< MAX_ATTACKERS` (2) are in the group; otherwise it holds at `HOLD_DISTANCE_X` (3 m). Same-tick checks are sequential, so the cap is exact.
- **Telegraph:** `WINDUP` leans the `Visual` back (`LEAN_BACK`) and tints it yellow (`TELEGRAPH_COLOR`); `ACTIVE` leans forward. Hit flash is red. Both use the shared `material_overlay`.
- **Knockdown:** a non-lethal hit with `launch > 0` (the hero's 3rd combo hit) -> `DOWN`: invulnerable while airborne and lying (`DOWN_TIME` 0.7 s counted only once landed), tips over, then `APPROACH` with `WAKE_INVULN_TIME` 0.4 s of invulnerability. This is the anti-juggle rule. A lethal launcher goes straight to `DEAD`.
- **Soft-lock guard:** below `FALL_KILL_Y` (-8) an enemy is `_die()`d (defeated emitted once). Needed because DOWN enemies are invulnerable and enemies have no X bound; the stage waits for every `defeated`.
- **Roster data** (`scripts/stats/*.tres`, all pass `test_every_monster_stats_resource_is_sane_and_distinct`): `oni` Oni Grunt (60 HP, 1.8 m/s, slow heavy club, 14 dmg), `oni_blue` Blue Oni (45 HP, 3.2, quick 8 dmg), `karakasa` Karakasa (30 HP, 3.6, hops, lunge 7 m/s from 2.2 m, 7 dmg), `kappa` Kappa (55 HP, 2.6, lunge 6 m/s, 0.7 s recovery = punishable, 10 dmg). `hop = true` bobs `Visual.position.y` while walking. Numbers are starting values to tune by playing.
- A dead hero is left alone.

- Karakasa overrides `Hurtbox/HurtboxShape` with a 1.6 x 2.3 x 1.4 box (its canopy is ~1.5 m wide); overriding a shape needs its own sub_resource in the wrapper because sub-resources are shared between instances.

## Conventions / gotchas
- `EnemyStats` .tres files are shared Resources: never mutate `enemy.stats` in a test or in gameplay, it leaks into every enemy of that type.
- Enemy knockback pushes the hero: tests that measure approach distance pin the hero with `x_min == x_max`.
- Same `take_hit(damage, direction, knockback, launch)` contract as Hero and TrainingDummy (added in later tickets).
- Model convention: at `Visual` yaw 0 the model faces -X (the Oni wrapper basis). Hero faces +X at yaw 0.
- **Spawn by setting `position` BEFORE `add_child`.** Two bodies overlapping at the origin make one ride the other as a moving platform and it teleports with it (seen in `test_enemy_ai`: hero jumped onto the enemy). Tests use `_place()`.
- Debug state: x, y, health, state, kind. Spawned enemies need unique explicit node names (DebugBridge keys by name).
