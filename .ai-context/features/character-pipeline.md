# Feature: Character asset pipeline (Blender → GLB → Godot)
<!-- Last updated: 2026-12-29 (merge by material, enemy roster) -->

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
| hero_asahi | 7118 | 12 (was 73) | 12 | 2.29 | 343 |
| enemy_oni | 6710 | 13 (was 84) | 13 | 2.30 | 281 |

## Enemy roster script (stage slice)
- `blender/build_enemies.py` builds every id in `ROSTER` into `assets/characters/enemy_<id>.glb` + `blender/previews/<id>_{front,side,back}.png`; it imports helpers from `build_characters.py` (whose `main()` is now behind `if __name__ == "__main__"`). Each roster entry starts from a clean scene (`read_factory_settings`, `_mat_cache.clear()`).
- `build_oni(name, skin, skin_dark, skin_light, mane, club, fist_claws)` is parameterised: Blue Oni = blue palette (wide value spread so limbs read), pale periwinkle mane (the near-black navy first tried vanished at small scale; evaluator 7/10), `club=False`, `fist_claws=False`, root scale 0.9 (6422 tris, budget 6500).
- Karakasa (`build_karakasa`, 3714 tris, 1.94 m tall, ~1.4 m canopy = widest silhouette): convex dome canopy (`dome` scaled to 0.5 high) + ivory rim torus + 8 ribs built as 3 short rods each placed ON the surface (`_dome_point`, lifted 3%) + scalloped rib-tip spheres; cream washi body, protruding eye/iris/slit pupil, red tongue angled off the leg, one thick leg on a deep-toothed geta, root scale 0.85.
- Kappa (`build_kappa` = `_kappa_legs` + `_kappa_arms` + `_kappa_shell` + `_kappa_head`, 4070 tris, ~1.8 m): frog-squat legs (thigh forward, shin back, big webbed feet), long arms with bent forearm to knee level and webbed hands, dark shell with hexagonal plates and rim scutes that show in profile, outward eyes with dark-green brow wedges, golden beak, conical bowl dish with cyan water. First version (upright tube legs, flat disc dish, short arms) scored 6/10 'duck with a turtle backpack': profile read needs a CROUCH, not just parts.
- **The game camera sees every model in PROFILE** (wrapper scenes turn the model to face +/-X), so faces must protrude to read: the first Karakasa (conical hat, flush eye) scored 7 and read as a straw hat with no face; the second pass fixed both.
- Lesson: when a new asset is a few triangles over its own budget, remove detail from the model; never raise the budget (a hook/classifier blocks loosening, and LOOP.md forbids it).

## Draw-call budget (stage slice)
- `merge_by_material(builder)` in `blender/build_characters.py` joins every part that shares a material before export, so a character is one mesh object per material (hero 12, oni 13), not 73-84. Triangles are unchanged (7118 / 6710). Call it on EVERY new character before `export_glb`.
- Specs `max_mesh_objects` is now 16 for both existing characters; new enemies use <= 20. Tightening is allowed, loosening is not (LOOP.md section 3).
- Why: the stage shows up to 4 enemies + the hero at once; unmerged that is ~400 draw calls on mobile web.

- Wrapper scenes: the three new enemy specs now carry `godot_scene` (`scenes/enemy_<id>.tscn`), so `tests/asset/test_assets.gd` loads and instantiates each wrapper. A spec's `godot_scene` must exist before the field is added.

## Open art notes (asset-evaluator 8/10 each, 2026-12-29, pre-existing)
- Asahi: ponytail not readable as a separate shape; haori reads royal blue, close in value to the hakama.
- Oni: mane renders grey not white (brief says white); chest/belly seams; club near-black.
- Previews crop horn/hair tops in the front view (camera framing).

- Enemy roster, asset-evaluator 2026-12-29: Blue Oni 7, Karakasa 7 (before its rebuild; domed canopy fixed the hat read), Kappa 7 (after rebuild; first version 6 = fail). Open cosmetic notes for the HUMAN art gate: Kappa hands have no readable webbing, torn-looking elbow seam, thin claw spike, noisy rim scutes, leftover head spikes, beak reads duck-like from the front, limbs close in value to torso; Blue Oni silhouette differs from the red Oni mainly by hue and the missing club.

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
- The asset gate report (`blender/validate_asset.py`) carries `"schema": "oni-asset-gate/1"` (renamed with the project name; nothing parses it).
