"""Build original Japanese-fantasy arcade characters.

  Asahi     - young martial-artist hero (headband, haori, shoulder armor, tekko, bokken)
  Oni Grunt - horned oni brawler (tusks, tiger-stripe loincloth, kanabo club)

Run:  blender -b --python build_characters.py -- <project_dir>
Outputs:
  <project_dir>/assets/characters/hero_asahi.glb, enemy_oni.glb
  <project_dir>/blender/previews/*.png
Characters face -Y in Blender (becomes +Z in glTF / Godot). Z up, feet at z=0.
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

PROJECT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.getcwd()
OUT_DIR = os.path.join(PROJECT, "assets", "characters")
PREVIEW_DIR = os.path.join(PROJECT, "blender", "previews")
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(PREVIEW_DIR, exist_ok=True)

_mat_cache = {}


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_rgba(h):
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    return (srgb_to_linear(r), srgb_to_linear(g), srgb_to_linear(b), 1.0)


def mat(hex_color):
    if hex_color in _mat_cache:
        return _mat_cache[hex_color]
    m = bpy.data.materials.new("mat_" + hex_color.lstrip("#"))
    rgba = hex_rgba(hex_color)
    m.diffuse_color = rgba
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = 0.85
    _mat_cache[hex_color] = m
    return m


class Builder:
    def __init__(self, name):
        bpy.ops.object.empty_add(type="PLAIN_AXES", location=(0, 0, 0))
        self.root = bpy.context.active_object
        self.root.name = name
        self.name = name
        self.parts = []

    def _finish(self, obj, name, color, smooth):
        obj.name = f"{self.name}_{name}"
        obj.data.name = obj.name
        obj.data.materials.append(mat(color))
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        if smooth:
            bpy.ops.object.shade_smooth()
        obj.parent = self.root
        self.parts.append(obj)
        return obj

    def _bevel(self, obj, width):
        if width <= 0:
            return
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        m = obj.modifiers.new("Bevel", "BEVEL")
        m.width = width
        m.segments = 2
        m.limit_method = "ANGLE"
        bpy.ops.object.modifier_apply(modifier="Bevel")

    def box(self, name, size, loc, color, bevel=0.02, rot=(0, 0, 0), smooth=False):
        bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
        o = bpy.context.active_object
        o.scale = size
        bpy.ops.object.transform_apply(scale=True)
        self._bevel(o, bevel)
        return self._finish(o, name, color, smooth)

    def cone(self, name, r_bottom, r_top, depth, loc, color, rot=(0, 0, 0), verts=12, smooth=True):
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r_bottom, radius2=r_top, depth=depth,
                                        location=loc, rotation=rot)
        return self._finish(bpy.context.active_object, name, color, smooth)

    def rod(self, name, r_base, r_tip, length, base, direction, color, verts=10):
        """Tapered rod starting at `base`, pointing along `direction` (horns, spikes, clubs)."""
        d = Vector(direction).normalized()
        center = Vector(base) + d * (length / 2.0)
        rot = d.to_track_quat("Z", "Y").to_euler()
        return self.cone(name, r_base, r_tip, length, tuple(center), color, rot=tuple(rot), verts=verts)

    def sphere(self, name, radius, loc, color, scale=(1, 1, 1), rot=(0, 0, 0), segs=16, rings=10):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=radius,
                                             location=loc, rotation=rot)
        o = bpy.context.active_object
        o.scale = scale
        return self._finish(o, name, color, True)

    def dome(self, name, radius, loc, color, scale=(1, 1, 1), segs=18, rings=10):
        """Upper hemisphere only, so hats/hair never swallow the face below the rim."""
        bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=radius, location=loc)
        o = bpy.context.active_object
        bm = bmesh.new()
        bm.from_mesh(o.data)
        low = [v for v in bm.verts if v.co.z < -1e-4]
        bmesh.ops.delete(bm, geom=low, context="VERTS")
        bm.to_mesh(o.data)
        bm.free()
        o.scale = scale
        return self._finish(o, name, color, True)

    def torus(self, name, major, minor, loc, color, rot=(0, 0, 0)):
        bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=20,
                                         minor_segments=6, location=loc, rotation=rot)
        return self._finish(bpy.context.active_object, name, color, True)


# ----------------------------------------------------------------- palettes
SKIN = "#f0b98c"
BLACK = "#16161a"
WHITE = "#f4efe4"
STEEL = "#aab4be"
GOLD = "#e2b13c"
INDIGO = "#2a4a9a"
INDIGO_DARK = "#1a2a5c"
VERMILION = "#e0362b"
WOOD = "#b07a3c"
HAIR = "#15151d"

ONI_RED = "#d4472f"
ONI_RED_DARK = "#a52f1f"
ONI_RED_LIGHT = "#e2583c"
IVORY = "#efe4c0"
TIGER = "#f0a020"
MANE = "#f2f2f2"
CLUB = "#4a3020"


def tilt_dir(deg_forward):
    """Direction tilted toward the character's front (-Y) from straight up."""
    t = math.radians(deg_forward)
    return (0.0, -math.sin(t), math.cos(t))


def build_asahi():
    b = Builder("Asahi")

    # geta sandals + tabi socks + wide hakama legs
    for side, x in (("L", -0.15), ("R", 0.15)):
        b.box(f"geta_{side}", (0.27, 0.36, 0.045), (x, -0.05, 0.025), WOOD, bevel=0.01)
        b.box(f"tabi_{side}", (0.22, 0.38, 0.12), (x, -0.07, 0.105), WHITE, bevel=0.04)
        b.cone(f"hakama_{side}", 0.19, 0.15, 0.64, (x, 0, 0.47), INDIGO_DARK)
    b.box("hips", (0.5, 0.3, 0.2), (0, 0, 0.84), INDIGO_DARK, bevel=0.04)

    # obi sash + bow
    b.box("obi", (0.53, 0.36, 0.11), (0, 0, 0.94), VERMILION, bevel=0.02)
    b.box("obi_knot", (0.17, 0.08, 0.15), (0, 0.2, 0.94), VERMILION, bevel=0.025)
    for side, sx in (("L", -1), ("R", 1)):
        b.box(f"obi_tail_{side}", (0.07, 0.03, 0.32), (sx * 0.07, 0.25, 0.76), VERMILION, bevel=0.01,
              rot=(0, 0, math.radians(-10 * sx)))

    # haori jacket + white trim + V collar + gold crest
    b.box("torso", (0.56, 0.33, 0.5), (0, 0, 1.2), INDIGO, bevel=0.06)
    b.box("haori_hem", (0.585, 0.355, 0.05), (0, 0, 1.0), WHITE, bevel=0.01)
    for side, sx in (("L", -1), ("R", 1)):
        b.box(f"collar_{side}", (0.075, 0.05, 0.3), (sx * 0.1, -0.17, 1.33), WHITE, bevel=0.01,
              rot=(0, math.radians(-25 * sx), 0))
    b.cone("crest", 0.075, 0.075, 0.02, (0, -0.172, 1.17), GOLD, rot=(math.pi / 2, 0, 0), verts=16)

    # arms: indigo sleeves, skin forearms with wraps, steel tekko knuckle guards
    for side, sx in (("L", -1), ("R", 1)):
        x = sx * 0.36
        b.sphere(f"shoulder_{side}", 0.15, (sx * 0.33, 0, 1.36), INDIGO)
        b.cone(f"sleeve_{side}", 0.135, 0.11, 0.3, (x, 0, 1.2), INDIGO)
        b.cone(f"forearm_{side}", 0.085, 0.098, 0.27, (x, 0, 0.94), SKIN)
        b.cone(f"wrap_{side}", 0.1, 0.1, 0.11, (x, 0, 0.98), WHITE)
        b.sphere(f"fist_{side}", 0.115, (x, -0.03, 0.75), SKIN)
        b.box(f"tekko_{side}", (0.2, 0.065, 0.12), (x, -0.125, 0.77), STEEL, bevel=0.02)
        for i, dx in enumerate((-0.06, 0.0, 0.06)):
            b.sphere(f"stud_{side}{i}", 0.02, (x + dx, -0.16, 0.77), GOLD, segs=8, rings=5)
        # layered shoulder armor (sode)
        for i in range(3):
            b.box(f"sode_{side}{i}", (0.26 - 0.025 * i, 0.27, 0.04), (sx * (0.335 + 0.012 * i), 0, 1.45 - 0.05 * i),
                  VERMILION if i < 2 else GOLD, bevel=0.012, rot=(0, math.radians(12 * sx), 0))

    # head (big, stylized) + neck
    b.cone("neck", 0.09, 0.1, 0.12, (0, 0, 1.5), SKIN)
    b.sphere("head", 0.3, (0, 0, 1.66), SKIN, scale=(1.0, 0.97, 0.98))
    for side, sx in (("L", -1), ("R", 1)):
        x = sx * 0.115
        b.sphere(f"eye_white_{side}", 0.075, (x, -0.262, 1.655), WHITE, scale=(1, 0.45, 1.3), segs=12, rings=8)
        b.sphere(f"iris_{side}", 0.052, (x, -0.288, 1.655), "#7a2f18", scale=(1, 0.45, 1.35), segs=10, rings=6)
        b.sphere(f"pupil_{side}", 0.028, (x, -0.302, 1.655), BLACK, scale=(1, 0.4, 1.3), segs=8, rings=5)
        b.sphere(f"glint_{side}", 0.02, (x + sx * 0.018, -0.309, 1.685), WHITE, segs=8, rings=5)
        b.box(f"brow_{side}", (0.14, 0.03, 0.035), (x, -0.272, 1.745), HAIR, bevel=0.008,
              rot=(0, math.radians(14 * -sx), 0))
        b.sphere(f"ear_{side}", 0.055, (sx * 0.3, 0.01, 1.65), SKIN, scale=(0.5, 0.9, 1), segs=10, rings=6)
    b.sphere("nose", 0.03, (0, -0.296, 1.6), SKIN, segs=8, rings=5)
    b.box("mouth", (0.08, 0.02, 0.02), (0, -0.285, 1.545), "#8a2f2a", bevel=0.005)

    # hair: back mass, cap, fringe, spikes, ponytail
    b.sphere("hair_back", 0.3, (0, 0.12, 1.69), HAIR, scale=(1.04, 0.78, 1.0))
    b.dome("hair_cap", 0.325, (0, 0.0, 1.745), HAIR, scale=(1, 1, 0.85))
    for i, x in enumerate((-0.11, 0.0, 0.11)):
        b.rod(f"fringe_{i}", 0.065, 0.0, 0.17, (x, -0.255, 1.83), (x * 1.5, -0.7, -0.55), HAIR)
    spikes = (((-0.13, 0.0, 1.97), (-0.55, 0.15, 1.0)), ((0.0, 0.0, 2.0), (0.0, 0.25, 1.0)),
              ((0.13, 0.0, 1.97), (0.55, 0.15, 1.0)), ((-0.14, 0.2, 1.9), (-0.7, 0.9, 0.5)),
              ((0.14, 0.2, 1.9), (0.7, 0.9, 0.5)))
    for i, (base, d) in enumerate(spikes):
        b.rod(f"spike_{i}", 0.085, 0.0, 0.3, base, d, HAIR)
    b.rod("ponytail", 0.075, 0.015, 0.5, (0, 0.2, 1.93), (0, 1.0, -0.45), HAIR)

    # hachimaki headband with trailing tails
    b.cone("headband", 0.335, 0.335, 0.08, (0, 0.0, 1.745), VERMILION, verts=24)
    b.box("headband_knot", (0.09, 0.06, 0.09), (0, 0.33, 1.74), VERMILION, bevel=0.015)
    for side, sx in (("L", -1), ("R", 1)):
        b.box(f"headband_tail_{side}", (0.075, 0.02, 0.4), (sx * 0.05, 0.43, 1.56), VERMILION, bevel=0.006,
              rot=(math.radians(22), 0, math.radians(8 * sx)))

    # bokken (wooden sword) on the back
    b.rod("bokken", 0.03, 0.026, 1.0, (-0.12, 0.23, 0.82), (0.45, 0.1, 1.0), WOOD)
    b.box("bokken_guard", (0.1, 0.03, 0.03), (-0.12 + 0.45 * 0.07, 0.23 + 0.007, 0.82 + 0.07), GOLD,
          bevel=0.006, rot=(0, math.radians(24), 0))
    return b


def build_oni(name="Oni", skin=ONI_RED, skin_dark=ONI_RED_DARK, skin_light=ONI_RED_LIGHT, mane=MANE, club=True, fist_claws=True):
    """Oni brawler. Colour params give recolour variants (Blue Oni); club=False / fist_claws=False bare the fists."""
    b = Builder(name)
    cream = "#d9cfae"

    # feet with claws, thick legs
    for side, sx in (("L", -1), ("R", 1)):
        x = sx * 0.18
        b.box(f"foot_{side}", (0.3, 0.44, 0.16), (x, -0.08, 0.08), skin_dark, bevel=0.06)
        for i, dx in enumerate((-0.09, 0.0, 0.09)):
            b.rod(f"claw_{side}{i}", 0.035, 0.0, 0.12, (x + dx, -0.28, 0.07), (0, -1, 0.15), IVORY)
        b.cone(f"leg_{side}", 0.15, 0.19, 0.66, (x, 0, 0.46), skin)

    # tiger-stripe loincloth + rope belt
    b.box("hips", (0.6, 0.34, 0.22), (0, 0, 0.84), TIGER, bevel=0.05)
    b.box("flap", (0.32, 0.05, 0.3), (0, -0.18, 0.72), TIGER, bevel=0.02)
    for i, x in enumerate((-0.21, -0.07, 0.07, 0.21)):
        b.box(f"stripe_{i}", (0.06, 0.36, 0.23), (x, 0, 0.84), BLACK, bevel=0.01, rot=(0, 0, math.radians(14)))
    for i, x in enumerate((-0.08, 0.08)):
        b.box(f"flap_stripe_{i}", (0.05, 0.06, 0.28), (x, -0.185, 0.72), BLACK, bevel=0.008,
              rot=(0, 0, math.radians(10)))
    b.torus("rope_belt", 0.32, 0.03, (0, 0, 0.97), cream)

    # torso: broad chest, belly, pecs, bead necklace
    b.box("chest", (0.72, 0.4, 0.5), (0, 0, 1.2), skin, bevel=0.08)
    b.sphere("belly", 0.3, (0, -0.04, 1.0), skin, scale=(1.1, 0.85, 0.9))
    for side, sx in (("L", -1), ("R", 1)):
        b.sphere(f"pec_{side}", 0.17, (sx * 0.19, -0.17, 1.31), skin_light, scale=(1, 0.7, 0.8))
    b.torus("necklace", 0.27, 0.05, (0, -0.03, 1.46), cream, rot=(math.radians(18), 0, 0))

    # arms, spiked shoulders, gold cuffs, clawed fists
    for side, sx in (("L", -1), ("R", 1)):
        x = sx * 0.47
        b.sphere(f"shoulder_{side}", 0.2, (sx * 0.43, 0, 1.38), skin)
        for i, d in enumerate(((0, 0, 1), (sx * 0.7, 0, 0.7), (sx * 0.3, 0.6, 0.7))):
            b.rod(f"stud_{side}{i}", 0.045, 0.0, 0.13, (sx * 0.43 + d[0] * 0.15, d[1] * 0.12, 1.38 + d[2] * 0.15),
                  d, STEEL)
        b.cone(f"upperarm_{side}", 0.14, 0.17, 0.3, (x, 0, 1.2), skin)
        b.cone(f"forearm_{side}", 0.115, 0.13, 0.27, (x, 0, 0.94), skin)
        b.cone(f"cuff_{side}", 0.145, 0.145, 0.08, (x, 0, 0.84), GOLD)
        b.sphere(f"fist_{side}", 0.16, (x, -0.03, 0.74), skin)
        for i, dx in enumerate((-0.07, 0.0, 0.07) if fist_claws else ()):
            b.rod(f"fclaw_{side}{i}", 0.025, 0.0, 0.1, (x + dx, -0.15, 0.7), (0, -1, -0.3), IVORY, verts=8)

    # head: big angry face, jaw, tusks, horns, ears, white mane
    b.cone("neck", 0.12, 0.13, 0.12, (0, 0, 1.5), skin)
    b.sphere("head", 0.32, (0, -0.01, 1.7), skin, scale=(1.05, 0.95, 1.0))
    b.sphere("jaw", 0.21, (0, -0.1, 1.52), skin, scale=(1.15, 0.8, 0.7))
    for side, sx in (("L", -1), ("R", 1)):
        x = sx * 0.125
        b.box(f"brow_{side}", (0.26, 0.1, 0.07), (sx * 0.12, -0.285, 1.775), skin_dark, bevel=0.03,
              rot=(0, math.radians(22 * -sx), 0))
        b.sphere(f"eye_{side}", 0.062, (x, -0.29, 1.7), "#ffd84a", scale=(1, 0.5, 0.9), segs=12, rings=8)
        b.box(f"pupil_{side}", (0.018, 0.02, 0.075), (x, -0.32, 1.7), BLACK, bevel=0.003)
        b.rod(f"tusk_{side}", 0.05, 0.0, 0.2, (sx * 0.11, -0.3, 1.5), (sx * 0.12, -0.25, 1.0), IVORY)
        b.rod(f"ear_{side}", 0.065, 0.0, 0.22, (sx * 0.33, 0.0, 1.72), (sx * 1.0, 0.1, 0.35), skin)
        b.rod(f"horn_{side}", 0.08, 0.0, 0.34, (sx * 0.15, -0.08, 1.98), (sx * 0.35, -0.12, 1.0), IVORY)
        b.cone(f"horn_base_{side}", 0.095, 0.085, 0.05, (sx * 0.15, -0.08, 1.98), skin_dark)
    b.sphere("nose", 0.065, (0, -0.315, 1.63), skin_dark, scale=(1.2, 0.9, 0.9), segs=10, rings=6)
    b.box("mouth", (0.3, 0.05, 0.07), (0, -0.3, 1.53), "#4a0f0f", bevel=0.012)
    b.sphere("mane_back", 0.32, (0, 0.2, 1.74), mane, scale=(1.0, 0.7, 0.9))
    manes = (((-0.2, 0.2, 1.92), (-0.6, 0.8, 0.8)), ((0.2, 0.2, 1.92), (0.6, 0.8, 0.8)),
             ((0.0, 0.28, 1.97), (0.0, 1.0, 0.8)), ((-0.3, 0.12, 1.8), (-1.0, 0.6, 0.2)),
             ((0.3, 0.12, 1.8), (1.0, 0.6, 0.2)))
    for i, (base, d) in enumerate(manes):
        b.rod(f"mane_{i}", 0.085, 0.0, 0.3, base, d, mane)

    if club:
        # kanabo spiked club in the right fist
        hand = Vector((0.47, -0.03, 0.78))
        d = Vector(tilt_dir(25)).normalized()
        start = hand - d * 0.18
        b.rod("kanabo", 0.05, 0.14, 1.05, tuple(start), tuple(d), CLUB)
        side_axis = Vector((1, 0, 0))
        up_axis = d.cross(side_axis).normalized()
        for ring, t in enumerate((0.62, 0.8, 0.96)):
            radius = 0.05 + (0.14 - 0.05) * t
            for k, n in enumerate((side_axis, -side_axis, up_axis, -up_axis)):
                base = start + d * (1.05 * t) + n * radius
                b.rod(f"club_stud_{ring}{k}", 0.035, 0.0, 0.09, tuple(base), tuple(n), STEEL, verts=8)
    return b


def merge_by_material(builder):
    """Join parts that share a material: one mesh object (one draw call on web) per material."""
    groups = {}
    for part in builder.parts:
        groups.setdefault(part.data.materials[0].name, []).append(part)
    merged = []
    for mat_name, parts in groups.items():
        bpy.ops.object.select_all(action="DESELECT")
        for part in parts:
            part.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        if len(parts) > 1:
            bpy.ops.object.join()
        parts[0].name = f"{builder.name}_{mat_name}"
        parts[0].data.name = parts[0].name
        merged.append(parts[0])
    builder.parts = merged
    return builder


def export_glb(builder, filename):
    bpy.ops.object.select_all(action="DESELECT")
    builder.root.select_set(True)
    for p in builder.parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = builder.root
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True)
    print("exported", path, os.path.getsize(path), "bytes")


def tri_count(builder):
    dg = bpy.context.evaluated_depsgraph_get()
    total = 0
    for p in builder.parts:
        me = p.evaluated_get(dg).to_mesh()
        total += sum(len(poly.vertices) - 2 for poly in me.polygons)
    return total


def setup_render():
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.render.resolution_x, sc.render.resolution_y = 1400, 900
    sh = sc.display.shading
    sh.light = "STUDIO"
    sh.color_type = "MATERIAL"
    sh.show_object_outline = True
    sh.object_outline_color = (0, 0, 0)
    sh.show_cavity = False
    sh.show_specular_highlight = False
    sc.display.render_aa = "8"
    world = bpy.data.worlds.new("w")
    world.color = (0.36, 0.5, 0.62)
    sc.world = world
    sc.view_settings.view_transform = "Standard"
    bpy.ops.mesh.primitive_plane_add(size=14, location=(0, 0, -0.001))
    floor = bpy.context.active_object
    floor.name = "floor"
    floor.data.materials.append(mat("#6f8a5e"))
    bpy.ops.object.empty_add(type="PLAIN_AXES", location=(0, 0, 0.95))
    target = bpy.context.active_object
    target.name = "cam_target"
    bpy.ops.object.camera_add(location=(0, -6, 1.1))
    cam = bpy.context.active_object
    cam.data.lens = 50
    con = cam.constraints.new("TRACK_TO")
    con.target = target
    con.track_axis = "TRACK_NEGATIVE_Z"
    con.up_axis = "UP_Y"
    sc.camera = cam
    return cam, target


def render_view(cam, target, name, cam_loc, look_at=(0, 0, 0.95), lens=50):
    cam.location = cam_loc
    cam.data.lens = lens
    target.location = look_at
    bpy.context.view_layer.update()
    bpy.context.scene.render.filepath = os.path.join(PREVIEW_DIR, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("rendered", name)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    hero = merge_by_material(build_asahi())
    export_glb(hero, "hero_asahi.glb")
    print("asahi tris:", tri_count(hero))

    oni = merge_by_material(build_oni())
    export_glb(oni, "enemy_oni.glb")
    print("oni tris:", tri_count(oni))

    hero.root.location = (-1.0, 0, 0)
    oni.root.location = (1.0, 0, 0)
    cam, target = setup_render()
    render_view(cam, target, "lineup_front", (0, -6.2, 1.2), look_at=(0, 0, 1.05))
    render_view(cam, target, "lineup_three_quarter", (4.0, -4.6, 1.8), look_at=(0, 0, 1.05))

    for keep, hide, cx in ((hero, oni, -1.0), (oni, hero, 1.0)):
        hide.root.hide_render = True
        for p in hide.parts:
            p.hide_render = True
        render_view(cam, target, f"{keep.name.lower()}_side", (cx + 5.0, 0, 1.1), look_at=(cx, 0, 1.05))
        render_view(cam, target, f"{keep.name.lower()}_back", (cx, 5.0, 1.1), look_at=(cx, 0, 1.05))
        render_view(cam, target, f"{keep.name.lower()}_front", (cx, -4.2, 1.2), look_at=(cx, 0, 1.05), lens=60)
        hide.root.hide_render = False
        for p in hide.parts:
            p.hide_render = False

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(PROJECT, "blender", "characters.blend"))


if __name__ == "__main__":
    main()
