# Feature: Stage dressing (Lantern Street greybox)
<!-- Last updated: 2026-12-29 (T15a: street, backdrop, dusk) -->

## Where it lives
- Script: `scripts/stage_dressing.gd` (`class_name StageDressing`, Node3D; node `Dressing` in `main.tscn`). It builds everything in `_ready` (no editor-authored meshes), so the layout is constants at the top of the file.
- Dusk: the `Environment` in `main.tscn` uses a purple-to-orange procedural sky and a colour ambient (`AMBIENT_SOURCE_COLOR`).
- Tests: `tests/unit/test_stage_dressing.gd`.

## Contents (T15)
- `Street` cobble strip (x -20..68, 12 m deep from z -7.5 to 4.5 so no bare ground shows behind the shops, 1 cm thick, no shadow, no collider) and `Backdrop` wall at z = -6. Shopfronts come in T15b.
- The slab is 1 cm, not 0: coplanar with the ground top would z-fight, and the hero model sole is at y = 0, so feet sink ~1 cm (invisible).
- Palette: background is deliberately desaturated/dark so the saturated hero and enemies read first. Shop names/signage are NOT used (originality, no brands).

## Rules / gotchas
- No `Light3D` and no `CollisionObject3D` under `Dressing` (tested): Compatibility renderer on web, and scenery must never touch gameplay physics.
- One `StandardMaterial3D` per colour via `_material()`; the test caps unique materials at 12.
- The ground collision box (140 m) is separate and stays in `main.tscn`.
- Later (T16): paper lanterns (unshaded emissive, MultiMesh) and the torii gate with the "STILL IN DEVELOPMENT" sign at `StageManager.END_X`.
