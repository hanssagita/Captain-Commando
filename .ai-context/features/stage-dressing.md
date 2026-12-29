# Feature: Stage dressing (Lantern Street greybox)
<!-- Last updated: 2026-12-29 (T16: lanterns, torii gate + sign) -->

## Where it lives
- Script: `scripts/stage_dressing.gd` (`class_name StageDressing`, Node3D; node `Dressing` in `main.tscn`). It builds everything in `_ready` (no editor-authored meshes), so the layout is constants at the top of the file.
- Dusk: the `Environment` in `main.tscn` uses a purple-to-orange procedural sky and a colour ambient (`AMBIENT_SOURCE_COLOR`).
- Tests: `tests/unit/test_stage_dressing.gd`.

## Contents (T15)
- `Street` cobble strip (x -30..68, 12 m deep from z -7.5 to 4.5 so no bare ground shows behind the shops, 1 cm thick, no shadow, no collider) and `Backdrop` wall at z = -6. Nine `ShopN` shopfronts every 9 m from x = -15 at z = -5 (wall + prism `Roof` + `Noren` curtain; the noren front at z = -4.14 stays behind the lane edge at -3.5). Wall colours cycle through three muted tones.
- The start has a left wall at `StageManager.START_LEFT_LIMIT` (-8) so the player never sees the scenery end; the street starts at x = -30, past the widest view from x = -8 (16:9 sees to ~-19, a 21:9 phone to ~-21; test keeps 14 m of margin).
- The slab is 1 cm, not 0: coplanar with the ground top would z-fight, and the hero model sole is at y = 0, so feet sink ~1 cm (invisible).
- Palette: background is deliberately desaturated/dark so the saturated hero and enemies read first. Shop names/signage are NOT used (originality, no brands).

## Lanterns and gate (T16)
- `Lanterns` (emissive unshaded spheres) and `LanternPoles`: one `MultiMeshInstance3D` each, 15 slots every 6 m from x = -18 at z = -3.8 (behind the lane edge), skipping those within `GATE_HALF_SPAN + 1` of the gate. No lights: the glow is the unshaded colour only.
- `Gate` at `StageManager.END_X`, z = -3.9 (clear of the lane edge and the noren): `PillarL/R` (x +-3.5), `Kasagi`, `Nuki`, vermilion. Child `Sign` (`Label3D` `SIGN_TEXT`, 36 px font ~5.6 m wide to fit between the pillars; `SIGN_Y` 2.2, at least `SIGN_MIN_DROP` 1.5 m under the nuki so the HUD END banner at the top of the screen does not overlap it; seen in the `stage_end` plan captures) is hidden until the optional `stage` export (NodePath to `Stage` in `main.tscn`) emits `stage_ended`.
- The hero can walk under the gate (no collider); `x_max` (57) is what stops them.

## Rules / gotchas
- No `Light3D` and no `CollisionObject3D` under `Dressing` (tested): Compatibility renderer on web, and scenery must never touch gameplay physics.
- One `StandardMaterial3D` per colour via `_material()`; the test caps unique materials at 12.
- The ground collision box (140 m) is separate and stays in `main.tscn`.
- Headless gotcha: the dummy renderer does not store `MultiMesh` instance transforms (`get_instance_transform` returns identity). Tests read `lantern_positions` instead; `instance_count` does work.
- A shared `_material(color)` is mutated for the lantern glow (`SHADING_MODE_UNSHADED`); its colour is used by nothing else.
