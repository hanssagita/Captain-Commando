# Feature: Character asset pipeline (Blender → GLB → Godot)
<!-- Last updated: 2026-12-29 -->

## Where it lives
- Build script: `blender/build_characters.py` (Asahi + Oni Grunt from primitives, Workbench preview renders)
- Validator: `blender/validate_asset.py` (Blender side of the asset gate)
- Specs: `assets/specs/<id>.json` (+ README with the schema)
- Outputs: `assets/characters/*.glb`, `blender/previews/*.png`
- Godot wrappers: `scenes/hero_asahi.tscn`, `scenes/enemy_oni.tscn`
- Godot-side test: `tests/asset/test_assets.gd`

## Key flows
- Rebuild: `blender -b --python blender/build_characters.py -- "<project dir>"` → GLBs + previews.
- Gate: `python tools/loop/verify_gate.py --tier asset` → validate each spec in Blender → check previews exist and are newer than the GLB → contact sheet `build/evidence/<run>/contact_<id>.png` → Godot import + asset tests.
- Visual review: `asset-evaluator` agent scores the contact sheet against `docs/art-rubric.md`; a human approves art milestones.

## Baseline (2026-12-29, measured)
| Asset | Tris | Mesh objects | Materials | Height (m) | GLB KB |
|---|---|---|---|---|---|
| hero_asahi | 7118 | 73 | 12 | 2.29 | 370 |
| enemy_oni | 6710 | 84 | 13 | 2.30 | 320 |

## Conventions / gotchas
- Blender: Z up, characters face -Y, feet at z = 0 → glTF/Godot: Y up, facing +Z. The wrapper scenes rotate `Visual/Model` 90° so the model faces +X/-X (side view).
- Heights (2.29 m) include hair spikes and horns; the collision capsule is 1.8 m (hero) and 2.0 m (Oni).
- 73–84 separate mesh objects means 70+ draw calls per character on web. Merge meshes per material before adding more characters (budget `max_mesh_objects`).
- Add rig and animations (M2b): put the bone and animation names into the spec's `required_bones` / `required_animations` FIRST (they fail the gate), then build until green.
- `blender/.gdignore` keeps Godot from importing `.blend` and preview PNGs.
- Blender skills mention `mcp__blender__*` tools; this project has no Blender MCP. Run headless `blender -b --python` scripts instead.

## Related decisions
- [[003-blender-scripts-are-asset-source]]
- [[007-maker-checker-and-gates]]
