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

KAPPA_GREEN = "#4f9d62"
KAPPA_GREEN_DARK = "#2f6b45"
KAPPA_BELLY = "#c9d98a"
KAPPA_PLATE = "#7fa843"
DISH = "#d9e8c4"
WATER = "#3fb8d8"
WEB = "#b9d06a"
KAPPA_BROW = "#1d4a2c"
BEAK = "#e2b13c"
KAPPA_SCALE = 0.95
KAPPA_HAIR_TUFTS = 5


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


def _kappa_legs(b):
    """Frog squat: thigh forward and down, shin back and down, big webbed feet."""
    for side, sx in (("L", -1), ("R", 1)):
        x = sx * 0.24
        b.rod(f"thigh_{side}", 0.17, 0.13, 0.46, (x, 0.05, 0.72), (sx * 0.1, -0.8, -0.35), KAPPA_GREEN, verts=14)
        b.rod(f"shin_{side}", 0.13, 0.1, 0.52, (x * 1.15, -0.33, 0.5), (sx * 0.04, 0.5, -0.8), KAPPA_GREEN, verts=12)
        b.sphere(f"foot_{side}", 0.2, (x * 1.15, -0.16, 0.07), KAPPA_GREEN, scale=(0.9, 1.7, 0.35), segs=12, rings=8)
        for i, dx in enumerate((-0.09, 0.0, 0.09)):
            b.sphere(f"toe_{side}{i}", 0.065, (x * 1.15 + dx, -0.46, 0.06), WEB, scale=(1.0, 1.4, 0.5), segs=8, rings=6)


def _kappa_arms(b):
    """Long arms: upper arm, bent forearm reaching knee level, webbed hand with golden claws."""
    for side, sx in (("L", -1), ("R", 1)):
        b.rod(f"upper_arm_{side}", 0.11, 0.09, 0.42, (sx * 0.46, -0.12, 1.0), (sx * 0.3, -0.4, -0.8), KAPPA_GREEN)
        b.rod(f"forearm_{side}", 0.09, 0.075, 0.42, (sx * 0.58, -0.28, 0.67), (sx * 0.1, -0.5, -0.6), KAPPA_GREEN)
        b.sphere(f"hand_{side}", 0.15, (sx * 0.62, -0.48, 0.42), KAPPA_GREEN, scale=(0.8, 0.55, 1.2), segs=10, rings=6)
        b.sphere(f"web_{side}", 0.17, (sx * 0.62, -0.57, 0.4), WEB, scale=(1.2, 0.18, 0.8), segs=10, rings=6)
        for i, dx in enumerate((-0.07, 0.0, 0.07)):
            b.rod(f"claw_{side}{i}", 0.03, 0.0, 0.12, (sx * 0.62 + dx, -0.6, 0.3), (0, -0.4, -1), BEAK, verts=6)


def _kappa_shell(b):
    """Big dark shell: hexagonal plates on the back and larger scutes along the rim (visible in profile)."""
    b.sphere("shell", 0.46, (0, 0.34, 0.9), KAPPA_GREEN_DARK, scale=(0.95, 0.55, 1.1))
    for i, (x, z) in enumerate(((0, 1.12), (-0.22, 0.92), (0.22, 0.92), (-0.12, 0.68), (0.12, 0.68))):
        b.cone(f"plate_{i}", 0.13, 0.12, 0.05, (x, 0.6, z), KAPPA_PLATE, rot=(math.pi / 2, 0, 0), verts=6, smooth=False)
    for i, t in enumerate((35, 65, 90, 115, 145)):
        a = math.radians(t)
        b.sphere(f"scute_{i}", 0.085, (0, 0.34 + 0.27 * math.sin(a), 0.9 + 0.52 * math.cos(a)), KAPPA_PLATE,
                 segs=8, rings=6)


def _kappa_head(b):
    """Head with outward-turned eyes, dark brow wedges, golden beak and a bowl-shaped water dish."""
    b.sphere("head", 0.32, (0, -0.28, 1.28), KAPPA_GREEN, scale=(1.05, 1.0, 0.95))
    b.rod("beak", 0.13, 0.05, 0.32, (0, -0.55, 1.2), (0, -1, -0.12), BEAK, verts=12)
    for side, sx in (("L", -1), ("R", 1)):
        b.sphere(f"eye_{side}", 0.1, (sx * 0.17, -0.5, 1.37), bc.WHITE, segs=10, rings=6)
        b.sphere(f"pupil_{side}", 0.05, (sx * 0.22, -0.57, 1.37), bc.BLACK, segs=8, rings=6)
        b.box(f"brow_{side}", (0.17, 0.05, 0.05), (sx * 0.17, -0.52, 1.5), KAPPA_BROW, bevel=0.01,
              rot=(0, math.radians(18 * sx), 0))
    b.cone("dish_bowl", 0.12, 0.23, 0.1, (0, -0.28, 1.6), DISH, rot=(math.radians(8), 0, 0), verts=18)
    b.cone("water", 0.2, 0.2, 0.025, (0, -0.28, 1.655), WATER, rot=(math.radians(8), 0, 0), verts=18)
    for i in range(KAPPA_HAIR_TUFTS):
        a = 2.0 * math.pi * i / KAPPA_HAIR_TUFTS
        b.rod(f"hair_{i}", 0.04, 0.0, 0.1, (math.cos(a) * 0.26, -0.28 + math.sin(a) * 0.26, 1.52),
              (math.cos(a), math.sin(a), 0.6), KAPPA_BROW, verts=6)


def build_kappa():
    """Crouching river yokai (frog squat): bowl dish, golden beak, big shell, long webbed arms."""
    b = bc.Builder("Kappa")
    _kappa_legs(b)
    b.sphere("torso", 0.42, (0, -0.04, 0.82), KAPPA_GREEN, scale=(1.0, 0.85, 0.95))
    b.sphere("belly", 0.3, (0, -0.3, 0.78), KAPPA_BELLY, scale=(1.0, 0.4, 0.95))
    _kappa_arms(b)
    _kappa_shell(b)
    _kappa_head(b)
    b.root.scale = (KAPPA_SCALE, KAPPA_SCALE, KAPPA_SCALE)
    return b


# id -> builder; each is exported as enemy_<id>.glb with previews <id>_*.png
ROSTER = {
    "oni_blue": build_blue_oni,
    "karakasa": build_karakasa,
    "kappa": build_kappa,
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
