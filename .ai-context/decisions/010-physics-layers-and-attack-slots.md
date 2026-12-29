# ADR 010: Physics layers and group-based attack slots
- Date: 2026-12-29
- Status: Accepted

## Context
Hero, dummies and four enemy kinds all hit and hurt each other through Area3D boxes, and the genre needs
"at most two enemies attack at once" so fights stay readable.

## Decision
- Layers: 1 = world, 4 = enemy hurtbox, 8 = hero hurtbox. A hitbox masks only the opposing hurtbox layer, so
  enemies never hurt each other and the hero never hits itself. All damageable things implement
  `take_hit(damage, direction, knockback, launch)`.
- Attack slots: an enemy joins group `attacking` when its WINDUP starts and leaves on any exit (swing
  finished, cancelled by a hit, knocked down, killed, freed). It may start WINDUP only while the group holds
  fewer than `MAX_ATTACKERS` (2). Held-back enemies wait near the hero until a slot frees (test: `test_held_back_enemies_get_a_turn`).
- Knockdown anti-juggle: a launched enemy is DOWN until it lands, then wakes invulnerable for a short time.

## Alternatives rejected
- A central AI director node: another thing to wire and to fail; the group is the single shared fact.
- Per-hit stun-lock instead of knockdown: lets one combo chain-kill and trivialises fights.

## Consequences
- Anything that removes an enemy mid-attack must leave the group (tests: slot released on lethal hit, after a full swing, and on launch; a freed node leaves its groups automatically but that is untested).
- New hit sources must pick the right mask layer; `test_enemy_scenes.gd` checks the wrappers.

## Affected files / modules
- `scripts/enemy.gd`, `scripts/hero.gd`, `scripts/training_dummy.gd`, `scenes/enemy.tscn`, `tests/unit/test_enemy_ai.gd`
