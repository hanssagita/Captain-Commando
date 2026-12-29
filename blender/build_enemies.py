"""Build the stage-slice enemy roster (original Japanese-folklore monsters).

  Blue Oni - fast recolour of the oni brawler: blue skin, dark mane, bare fists (no club, no fist claws), 0.9 scale
  Karakasa - one-legged paper-umbrella yokai (added by its own ticket)
  Kappa    - crouching river yokai with a water dish (added by its own ticket)

Run:  blender -b --python build_enemies.py -- <project_dir>
Outputs: <project_dir>/assets/characters/enemy_<id>.glb, <project_dir>/blender/previews/<id>_{front,side,back}.png
Shares Builder / palette / export / render helpers with build_characters.py (ADR 003: scripts are the source).
Characters face -Y in Blender (becomes +Z in glTF / Godot). Z up, feet at z=0.
"""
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


def build_blue_oni():
    b = bc.build_oni("OniBlue", BLUE_SKIN, BLUE_SKIN_DARK, BLUE_SKIN_LIGHT, BLUE_MANE, club=False, fist_claws=False)
    b.root.scale = (BLUE_SCALE, BLUE_SCALE, BLUE_SCALE)
    return b


# id -> builder; each is exported as enemy_<id>.glb with previews <id>_*.png
ROSTER = {
    "oni_blue": build_blue_oni,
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
