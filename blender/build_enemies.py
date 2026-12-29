"""Build the stage-slice enemy roster (original Japanese-folklore monsters).

  Blue Oni - fast recolour of the oni brawler: blue skin, dark mane, bare fists (no club, no fist claws), 0.9 scale
  Karakasa - one-legged paper-umbrella yokai (added by its own ticket)
  Kappa    - crouching river yokai with a water dish (added by its own ticket)

Run:  blender -b --python build_enemies.py -- <project_dir>
Outputs: <project_dir>/assets/characters/enemy_<id>.glb, <project_dir>/blender/previews/<id>_{front,side,back}.png
Shares Builder / palette / export / render helpers with build_characters.py (ADR 003: scripts are the source).
Characters face -Y in Blender (becomes +Z in glTF / Godot). Z up, feet at z=0.
"""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_characters as bc  # noqa: E402

BLUE_SKIN = "#3a63c8"
BLUE_SKIN_DARK = "#1c2b6b"
BLUE_SKIN_LIGHT = "#6a93f0"
BLUE_MANE = "#aeb9e6"
BLUE_SCALE = 0.9

PAPER = "#efe4c0"
WASHI = "#f2e8c8"
LIMB = "#e2d4ac"
TONGUE = "#c8324a"
MOUTH = "#4a0f0f"
EYE_YELLOW = "#ffd84a"
KARAKASA_SCALE = 0.85
KARAKASA_RIBS = 8
KARAKASA_RIB_SEGMENTS = 3
KARAKASA_RADIUS = 0.82
KARAKASA_HEIGHT = 0.5


def build_blue_oni():
    b = bc.build_oni("OniBlue", BLUE_SKIN, BLUE_SKIN_DARK, BLUE_SKIN_LIGHT, BLUE_MANE, club=False, fist_claws=False)
    b.root.scale = (BLUE_SCALE, BLUE_SCALE, BLUE_SCALE)
    return b


def _dome_point(radius, height, base_z, polar, azimuth, lift=1.0):
    """Point on the canopy dome (an ellipsoid cap) at polar angle 0 (apex) .. pi/2 (rim)."""
    return (radius * math.sin(polar) * math.cos(azimuth) * lift,
            radius * math.sin(polar) * math.sin(azimuth) * lift,
            base_z + height * math.cos(polar) * lift)


def build_karakasa():
    """Umbrella yokai: domed vermilion canopy with proud ribs, one protruding eye, long tongue, one leg on a geta."""
    b = bc.Builder("Karakasa")
    # geta sandal: board + two deep teeth (feet at z = 0)
    b.box("geta_board", (0.46, 0.64, 0.06), (0, -0.04, 0.19), bc.WOOD, bevel=0.015)
    for i, y in enumerate((-0.26, 0.16)):
        b.box(f"geta_tooth_{i}", (0.46, 0.09, 0.16), (0, y, 0.08), bc.WOOD, bevel=0.01)
    b.cone("leg", 0.13, 0.17, 0.72, (0, 0, 0.62), LIMB, verts=16)
    b.sphere("foot", 0.16, (0, -0.03, 0.27), LIMB, scale=(1.0, 1.3, 0.7))
    # paper body with the face; the eye protrudes because the game camera sees the face in profile
    b.sphere("body", 0.38, (0, 0, 1.25), WASHI, scale=(1.0, 0.9, 1.15))
    b.sphere("eye", 0.19, (0, -0.33, 1.32), bc.WHITE, scale=(1.0, 0.8, 1.0), segs=14, rings=8)
    b.sphere("iris", 0.11, (0, -0.46, 1.32), EYE_YELLOW, scale=(1.0, 0.5, 1.0), segs=10, rings=6)
    b.box("pupil", (0.03, 0.02, 0.13), (0, -0.5, 1.32), bc.BLACK, bevel=0.004)
    b.box("mouth", (0.24, 0.05, 0.08), (0, -0.33, 1.06), MOUTH, bevel=0.012)
    b.rod("tongue", 0.06, 0.035, 0.62, (0, -0.33, 1.06), (0.45, -0.55, -0.7), TONGUE)
    for side, sx in (("L", -1), ("R", 1)):
        b.rod(f"arm_{side}", 0.09, 0.07, 0.42, (sx * 0.34, 0, 1.28), (sx * 0.8, -0.2, -0.7), LIMB)
        b.sphere(f"hand_{side}", 0.11, (sx * 0.62, -0.08, 0.98), LIMB)
    # canopy: convex dome, ivory rim, scalloped rib tips, ribs raised proud of the surface
    base_z = 1.5
    b.dome("canopy", KARAKASA_RADIUS, (0, 0, base_z), bc.VERMILION, scale=(1.0, 1.0, KARAKASA_HEIGHT / KARAKASA_RADIUS))
    b.torus("rim", KARAKASA_RADIUS, 0.04, (0, 0, base_z), bc.IVORY)
    for i in range(KARAKASA_RIBS):
        az = 2.0 * math.pi * i / KARAKASA_RIBS
        tip = _dome_point(KARAKASA_RADIUS + 0.03, 0.0, base_z - 0.02, math.pi / 2, az)
        b.sphere(f"rib_tip_{i}", 0.065, tip, bc.IVORY, segs=8, rings=6)
        for k in range(KARAKASA_RIB_SEGMENTS):
            p0 = _dome_point(KARAKASA_RADIUS, KARAKASA_HEIGHT, base_z, k * (math.pi / 2) / KARAKASA_RIB_SEGMENTS, az, 1.03)
            p1 = _dome_point(KARAKASA_RADIUS, KARAKASA_HEIGHT, base_z, (k + 1) * (math.pi / 2) / KARAKASA_RIB_SEGMENTS, az, 1.03)
            d = (p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2])
            length = math.sqrt(d[0] ** 2 + d[1] ** 2 + d[2] ** 2)
            b.rod(f"rib_{i}_{k}", 0.032, 0.032, length, p0, d, bc.IVORY, verts=6)
    b.rod("handle", 0.045, 0.03, 0.25, (0, 0, base_z + KARAKASA_HEIGHT - 0.02), (0, 0, 1), bc.WOOD)
    b.root.scale = (KARAKASA_SCALE, KARAKASA_SCALE, KARAKASA_SCALE)
    return b


# id -> builder; each is exported as enemy_<id>.glb with previews <id>_*.png
ROSTER = {
    "oni_blue": build_blue_oni,
    "karakasa": build_karakasa,
}


def render_previews(prefix):
    cam, target = bc.setup_render()
    bc.render_view(cam, target, f"{prefix}_side", (5.0, 0, 1.1), look_at=(0, 0, 1.05))
    bc.render_view(cam, target, f"{prefix}_back", (0, 5.0, 1.1), look_at=(0, 0, 1.05))
    bc.render_view(cam, target, f"{prefix}_front", (0, -4.2, 1.2), look_at=(0, 0, 1.05), lens=60)


def main():
    for enemy_id, builder in ROSTER.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bc._mat_cache.clear()
        built = bc.merge_by_material(builder())
        bc.export_glb(built, f"enemy_{enemy_id}.glb")
        print(enemy_id, "tris:", bc.tri_count(built))
        render_previews(enemy_id)


if __name__ == "__main__":
    main()
