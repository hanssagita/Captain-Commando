# Asset specs

One JSON file per shipped 3D asset. The asset gate (`python tools/loop/verify_gate.py --tier asset`)
checks every `*.json` here twice:

1. **Blender side** – `blender/validate_asset.py` imports the GLB into an empty scene.
2. **Godot side** – `tests/asset/test_assets.gd` loads the imported GLB and checks clips and size.

Specs hold only measurable facts. How the asset *looks* is scored by the `asset-evaluator`
agent against `docs/art-rubric.md`, and art milestones need human approval.

| Key | Required | Meaning |
|---|---|---|
| `id` | yes | asset id, matches the file name |
| `glb` | yes | project-relative GLB path |
| `max_tris` | yes | triangle budget (evaluated mesh) |
| `height_m` | yes | `[min, max]` world height in metres (Blender Z up) |
| `feet_z_tolerance` | no (0.03) | `abs(lowest vertex z)` must be within this |
| `center_tolerance_m` | no (0.25) | bounding-box centre must sit this close to the origin in X/Y |
| `max_mesh_objects` | no | draw-call budget for the web build |
| `max_materials` | no | unique material budget |
| `max_file_kb` | no | GLB file size budget |
| `required_bones` | no | bone names that must exist on an armature |
| `required_animations` | no | animation names (substring match in Blender, exact in Godot) |
| `previews` | no | preview renders the asset-evaluator scores; gate checks they exist |
| `source` | no | script that builds the asset (re-run it, never hand-edit the GLB) |
| `godot_scene` | no | scene that wraps the asset |

Measure a new asset before writing budgets:

```bash
blender -b --factory-startup --python-exit-code 2 --python blender/validate_asset.py -- --spec assets/specs/<id>.json --measure
```
