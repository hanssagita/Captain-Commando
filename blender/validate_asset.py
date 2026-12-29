"""Objective asset gate: import a GLB into an empty Blender scene and check it against its spec.

Run (headless, from the project root):
  blender -b --factory-startup --python-exit-code 2 --python blender/validate_asset.py -- \
      --spec assets/specs/hero_asahi.json [--report build/evidence/asset_hero_asahi.json] [--measure]

Exit codes: 0 = every check passed, 1 = at least one check failed, 2 = setup error
(missing file, bad spec, Blender exception).
--measure prints the measured values and always exits 0; use it to write a first spec.

Spec format: see assets/specs/README.md. Only measurable facts live here; how the asset
looks is judged by the asset-evaluator agent against docs/art-rubric.md.
"""
import argparse
import json
import os
import sys

import bpy
from mathutils import Vector

EXIT_FAIL = 1
EXIT_SETUP = 2


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="validate_asset.py")
    parser.add_argument("--spec", required=True, help="path to assets/specs/<id>.json")
    parser.add_argument("--report", help="write the JSON report here")
    parser.add_argument("--measure", action="store_true", help="print measurements, never fail")
    return parser.parse_args(argv)


def setup_error(message):
    print(f"[SETUP] {message}")
    sys.exit(EXIT_SETUP)


def load_spec(path):
    if not os.path.isfile(path):
        setup_error(f"spec not found: {path}")
    with open(path, "r", encoding="utf-8") as handle:
        spec = json.load(handle)
    for key in ("id", "glb", "max_tris", "height_m"):
        if key not in spec:
            setup_error(f"spec {path} misses required key '{key}'")
    return spec


def import_glb(path):
    if not os.path.isfile(path):
        setup_error(f"GLB not found: {path}")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)


def measure(glb_path):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    tris = 0
    materials = set()
    lo = Vector((float("inf"),) * 3)
    hi = Vector((float("-inf"),) * 3)
    mesh_objects = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for obj in mesh_objects:
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        mesh.calc_loop_triangles()
        tris += len(mesh.loop_triangles)
        for vert in mesh.vertices:
            world = evaluated.matrix_world @ vert.co
            lo = Vector(min(a, b) for a, b in zip(lo, world))
            hi = Vector(max(a, b) for a, b in zip(hi, world))
        evaluated.to_mesh_clear()
        for slot in obj.material_slots:
            if slot.material is not None:
                materials.add(slot.material.name)
    bones = []
    for obj in bpy.context.scene.objects:
        if obj.type == "ARMATURE":
            bones.extend(bone.name for bone in obj.data.bones)
    if not mesh_objects:
        lo = hi = Vector((0.0, 0.0, 0.0))
    return {
        "triangles": tris,
        "mesh_objects": len(mesh_objects),
        "materials": len(materials),
        "height_m": round(hi.z - lo.z, 4),
        "width_x_m": round(hi.x - lo.x, 4),
        "depth_y_m": round(hi.y - lo.y, 4),
        "min_z": round(lo.z, 4),
        "center_xy": [round((lo.x + hi.x) / 2, 4), round((lo.y + hi.y) / 2, 4)],
        "bones": sorted(bones),
        "animations": sorted(action.name for action in bpy.data.actions),
        "file_kb": round(os.path.getsize(glb_path) / 1024, 1),
    }


def check(results, name, ok, actual, expected):
    results.append({"check": name, "ok": bool(ok), "actual": actual, "expected": expected})


def evaluate(spec, m):
    results = []
    check(results, "has_meshes", m["mesh_objects"] > 0, m["mesh_objects"], "> 0")
    check(results, "triangle_budget", m["triangles"] <= spec["max_tris"], m["triangles"], f"<= {spec['max_tris']}")
    low, high = spec["height_m"]
    check(results, "height_range", low <= m["height_m"] <= high, m["height_m"], [low, high])
    tol = spec.get("feet_z_tolerance", 0.03)
    check(results, "feet_on_ground", abs(m["min_z"]) <= tol, m["min_z"], f"|min_z| <= {tol}")
    center_tol = spec.get("center_tolerance_m", 0.25)
    off = max(abs(m["center_xy"][0]), abs(m["center_xy"][1]))
    check(results, "centered_on_origin", off <= center_tol, m["center_xy"], f"|x|,|y| <= {center_tol}")
    if "max_mesh_objects" in spec:
        # Each mesh object is roughly one draw call per material in Godot: the web budget.
        check(results, "draw_call_budget", m["mesh_objects"] <= spec["max_mesh_objects"], m["mesh_objects"], f"<= {spec['max_mesh_objects']}")
    if "max_materials" in spec:
        check(results, "material_budget", m["materials"] <= spec["max_materials"], m["materials"], f"<= {spec['max_materials']}")
    if "max_file_kb" in spec:
        check(results, "file_size", m["file_kb"] <= spec["max_file_kb"], m["file_kb"], f"<= {spec['max_file_kb']} KB")
    missing_bones = sorted(set(spec.get("required_bones", [])) - set(m["bones"]))
    check(results, "required_bones", not missing_bones, f"missing {missing_bones}" if missing_bones else "all present", spec.get("required_bones", []))
    missing_anims = [a for a in spec.get("required_animations", []) if not any(a in name for name in m["animations"])]
    check(results, "required_animations", not missing_anims, f"missing {missing_anims}" if missing_anims else "all present", spec.get("required_animations", []))
    return results


def main():
    args = parse_args()
    spec = load_spec(args.spec)
    glb = os.path.abspath(spec["glb"])
    import_glb(glb)
    measured = measure(glb)
    if args.measure:
        print(json.dumps({"id": spec["id"], "measured": measured}, indent=2))
        return 0
    results = evaluate(spec, measured)
    passed = all(r["ok"] for r in results)
    report = {"schema": "oni-asset-gate/1", "id": spec["id"], "glb": spec["glb"], "passed": passed,
              "measured": measured, "checks": results}
    for r in results:
        print(f"[{'PASS' if r['ok'] else 'FAIL'}] {spec['id']}.{r['check']}: actual={r['actual']} expected={r['expected']}")
    if args.report:
        os.makedirs(os.path.dirname(os.path.abspath(args.report)), exist_ok=True)
        with open(args.report, "w", encoding="utf-8") as handle:
            json.dump(report, handle, indent=2)
    return 0 if passed else EXIT_FAIL


if __name__ == "__main__":
    sys.exit(main())
