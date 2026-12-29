# ADR 009: Enemies use procedural poses, not rigs, until M3
- Date: 2026-12-29
- Status: Accepted

## Context
Four enemy kinds (Oni Grunt, Blue Oni, Karakasa, Kappa) are needed for the first stage slice. Rigging and
animating each in Blender is milestone M3 and would multiply the asset work and the diff budgets of L2 loops.

## Decision
Enemy GLBs stay unrigged static meshes (merged by material to 10-13 meshes each, spec budget 16, see `blender/build_enemies.py`).
`scripts/enemy.gd` expresses state with node transforms and tint only: a lean back in WINDUP, a yellow tint
as the attack tell, a flat knockdown, a squash on hit, and a hop for the Karakasa. Per-kind numbers live in
`EnemyStats` resources (`scripts/stats/*.tres`).

## Alternatives rejected
- Rig + clips now: out of slice scope (M3), and the web build has to stay small.
- Sprites / billboards: breaks the 3D lane-brawler look.

## Consequences
- Poses are readable but crude; the human art gate and M3 replace them. Swapping to an `AnimationPlayer`
  must keep the `Enemy` state machine and `get_debug_state()` keys unchanged.
- Specs in `assets/specs/enemy_*.json` carry no required bones or animations.

## Affected files / modules
- `scripts/enemy.gd`, `scripts/enemy_stats.gd`, `scripts/stats/`, `scenes/enemy*.tscn`, `blender/build_enemies.py`
