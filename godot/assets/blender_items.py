"""Builds the equipment models and every upgrade icon with Blender.  Deterministic.

    pip install bpy        (Python 3.13)
    python3 godot/assets/blender_items.py [--icons-only NAME ...]

Models: forward is Blender +Y (Godot -Z), up is +Z, the grip sits at the origin.
"""
import math
import pathlib
import random
import sys

import bpy
from mathutils import Matrix, Vector

HERE = pathlib.Path(__file__).resolve().parent
MODELS = HERE / "items"
ICONS = HERE / "icons"
rng = random.Random(5)

PALETTE = {  # colour, metallic, roughness, glow
    "wood": ((0.23, 0.11, 0.045), 0.0, 0.7, 0.0),
    "darkwood": ((0.10, 0.045, 0.022), 0.0, 0.75, 0.0),
    "brass": ((0.66, 0.42, 0.10), 0.85, 0.32, 0.0),
    "copper": ((0.55, 0.20, 0.09), 0.85, 0.35, 0.0),
    "iron": ((0.20, 0.21, 0.23), 0.8, 0.42, 0.0),
    "leather": ((0.17, 0.07, 0.03), 0.0, 0.6, 0.0),
    "tan": ((0.45, 0.24, 0.09), 0.0, 0.65, 0.0),
    "cloth": ((0.50, 0.40, 0.24), 0.0, 0.95, 0.0),
    "green": ((0.07, 0.17, 0.08), 0.0, 0.9, 0.0),
    "blue": ((0.04, 0.08, 0.30), 0.0, 0.85, 0.0),
    "red": ((0.36, 0.04, 0.03), 0.0, 0.8, 0.0),
    "straw": ((0.62, 0.46, 0.17), 0.0, 0.8, 0.0),
    "stone": ((0.25, 0.19, 0.13), 0.0, 0.9, 0.0),
    "skin": ((0.55, 0.27, 0.16), 0.0, 0.6, 0.0),
    "crystal": ((0.18, 0.75, 1.0), 0.0, 0.15, 2.2),
    "violet": ((0.55, 0.22, 1.0), 0.0, 0.15, 2.2),
    "gold": ((1.0, 0.68, 0.18), 0.0, 0.2, 2.0),
    "wing": ((0.70, 0.95, 1.0), 0.0, 0.2, 0.9),
}
materials = {}


def material(name):
    if name not in materials:
        colour, metallic, rough, glow = PALETTE[name]
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*colour, 1)
        b.inputs["Metallic"].default_value = metallic
        b.inputs["Roughness"].default_value = rough
        if glow:
            b.inputs["Emission Color"].default_value = (*colour, 1)
            b.inputs["Emission Strength"].default_value = glow
        materials[name] = m
    return materials[name]


def finish(obj, mat, bevel=0.0, smooth=True):
    obj.data.materials.clear()
    obj.data.materials.append(material(mat))
    if bevel:
        mod = obj.modifiers.new("bevel", "BEVEL")
        mod.width, mod.segments = bevel, 2
    if smooth:
        for p in obj.data.polygons:
            p.use_smooth = True
        if bevel == 0.0:
            obj.data.set_sharp_from_angle(angle=math.radians(35))
    return obj


def rod(a, b, r1, mat, r2=None, sides=16, bevel=0.004):
    a, b = Vector(a), Vector(b)
    d = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=r1, radius2=r1 if r2 is None else r2, depth=d.length)
    o = bpy.context.object
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = d.to_track_quat("Z", "Y")
    o.location = (a + b) / 2
    return finish(o, mat, bevel)


def box(at, size, mat, rot=(0, 0, 0), bevel=0.008):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.location, o.rotation_euler = at, rot
    return finish(o, mat, bevel)


def ball(at, r, mat, scale=(1, 1, 1), sub=3, facet=False):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1 if facet else sub, radius=r)
    o = bpy.context.object
    o.location, o.scale = at, scale
    return finish(o, mat, smooth=not facet)


def ring(at, major, minor, mat, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=32, minor_segments=8)
    o = bpy.context.object
    o.location, o.rotation_euler = at, rot
    return finish(o, mat)


def tube(points, radius, mat):
    curve = bpy.data.curves.new("t", "CURVE")
    curve.dimensions, curve.bevel_depth, curve.bevel_resolution, curve.use_fill_caps = "3D", radius, 3, True
    s = curve.splines.new("BEZIER")
    s.bezier_points.add(len(points) - 1)
    for p, co in zip(s.bezier_points, points):
        p.co = co
        p.handle_left_type = p.handle_right_type = "AUTO"
    o = bpy.data.objects.new("t", curve)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(material(mat))
    return o


def crystal(at, r, mat="crystal", stretch=1.6):
    return ball(at, r, mat, (1, 1, stretch), facet=True)


def bristles(centre, spread_x, spread_y, length, n, mat="straw", disc=False):
    for _ in range(n):
        if disc:
            a, d = rng.random() * math.tau, math.sqrt(rng.random())
            x, y = math.cos(a) * d * spread_x, math.sin(a) * d * spread_x
        else:
            x, y = rng.uniform(-spread_x, spread_x), rng.uniform(-spread_y, spread_y)
        p = Vector(centre) + Vector((x, y, 0))
        tip = p + Vector((x * 0.25 + rng.uniform(-0.008, 0.008), y * 0.25 + rng.uniform(-0.008, 0.008), -length))
        rod(p, tip, 0.006, mat, 0.003, 5, 0.0)


def wraps(a, b, r, mat="leather", n=6):
    a, b = Vector(a), Vector(b)
    q = (b - a).to_track_quat("Z", "Y").to_euler()
    for i in range(n):
        ring(a.lerp(b, (i + 0.5) / n), r, 0.006, mat, q)


def engraving(centre, width, mat="gold", n=5):
    for i in range(n):
        x = centre[0] + (i - (n - 1) / 2) * width / n
        box((x, centre[1], centre[2]), (0.006, 0.030, 0.003), mat, (0, 0, rng.uniform(-0.6, 0.6)), 0.0)


# ---------- equipment ----------
def glove():
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(HERE / "giant" / "hand_r.glb"))
    hand = [o for o in set(bpy.data.objects) - before if o.type == "MESH"][0]
    hand.parent = None
    hand.matrix_world = Matrix.Identity(4)
    pts = [v.co.copy() for v in hand.data.vertices]
    wrist = Vector((43.835, -0.79, 5.191))        # game (x, y, z) as Blender (x, -z, y)
    elbow = Vector((33.962, -19.745, 8.02))
    turn = (wrist - elbow).normalized().rotation_difference(Vector((0, 1, 0))).to_matrix()
    roll = Matrix.Rotation(math.pi, 3, "Y")
    for v, p in zip(hand.data.vertices, pts):
        v.co = roll @ (turn @ (p - wrist)) * 0.0095
    finish(hand, "tan", smooth=True)
    rod((0, -0.07, 0), (0, 0.035, 0), 0.082, "leather", 0.072, 20)
    for y in (-0.055, 0.02):
        ring((0, y, 0), 0.079, 0.007, "brass", (math.pi / 2, 0, 0))
    box((0, -0.02, 0.078), (0.05, 0.05, 0.012), "brass")
    crystal((0, -0.02, 0.088), 0.012, "crystal", 0.7)


def scraper(wide=False):
    rod((0, -0.20, 0), (0, 0.26, 0), 0.024, "wood")
    wraps((0, -0.18, 0), (0, -0.03, 0), 0.025)
    ball((0, -0.21, 0), 0.032, "brass")
    rod((0, 0.22, 0), (0, 0.33, 0), 0.03, "brass", 0.022)
    w = 0.46 if wide else 0.17
    box((0, 0.36, -0.006), (w * 0.7, 0.07, 0.018), "iron", (math.radians(-6), 0, 0))
    box((0, 0.43, -0.018), (w, 0.10, 0.008), "iron", (math.radians(-12), 0, 0), 0.002)
    for x in (-w * 0.28, 0, w * 0.28):
        ball((x, 0.355, 0.008), 0.009, "brass")
    if wide:
        rod((-0.11, 0.05, 0.02), (0.11, 0.05, 0.02), 0.018, "darkwood")
        for x in (-0.11, 0.11):
            ball((x, 0.05, 0.02), 0.026, "brass")
            tube([(x * 0.8, 0.05, 0.02), (x * 1.2, 0.2, 0.015), (x * 1.6, 0.34, 0)], 0.008, "iron")
        engraving((0, 0.36, 0.006), 0.22)


def stone_brush():
    box((0, 0.12, -0.02), (0.17, 0.34, 0.06), "wood", bevel=0.025)
    box((0, 0.12, 0.012), (0.12, 0.28, 0.012), "darkwood")
    bristles((0, 0.12, -0.05), 0.075, 0.155, 0.085, 260)
    for y in (0.0, 0.24):
        rod((0, y, 0.01), (0, y, 0.085), 0.014, "brass")
    tube([(0, -0.02, 0.085), (0, 0.12, 0.105), (0, 0.26, 0.085)], 0.022, "leather")
    for y in (-0.035, 0.275):
        box((0, y, -0.012), (0.18, 0.018, 0.05), "brass")


def rotary(enchanted=False):
    r = 0.17 if enchanted else 0.13
    rod((0, -0.2, 0.05), (0, 0.22, 0.02), 0.022, "wood")
    wraps((0, -0.18, 0.048), (0, -0.04, 0.04), 0.024)
    rod((0, 0.22, 0.02), (0, 0.30, 0.0), 0.016, "brass")
    rod((0, 0.32, 0.02), (0, 0.32, -0.04), r, "darkwood", r * 0.95, 32, 0.01)
    ring((0, 0.32, -0.01), r, 0.012, "brass")
    bristles((0, 0.32, -0.04), r * 0.9, r * 0.9, 0.07, 220 if enchanted else 150, "straw", True)
    rod((0, 0.32, 0.02), (0, 0.32, 0.07), 0.045, "brass")
    for i in range(10):  # the drive gear
        a = i / 10 * math.tau
        box((math.cos(a) * 0.06, 0.32 + math.sin(a) * 0.06, 0.045), (0.022, 0.016, 0.02), "brass", (0, 0, a))
    ring((0, 0.32, 0.045), 0.052, 0.008, "brass")
    if enchanted:
        crystal((0, 0.32, 0.105), 0.035)
        for i in range(6):
            a = i / 6 * math.tau
            crystal((math.cos(a) * r, 0.32 + math.sin(a) * r, 0.018), 0.014, "crystal", 1.2)
        ring((0, 0.32, 0.105), 0.07, 0.005, "gold")
    else:
        tube([(0.05, 0.2, 0.04), (0.11, 0.2, 0.05), (0.11, 0.14, 0.05)], 0.008, "iron")
        rod((0.11, 0.14, 0.035), (0.11, 0.14, 0.085), 0.014, "wood")


def vacuum(cyclone=False):
    k = 1.3 if cyclone else 1.0
    rod((0, 0.04, 0), (0, 0.30, 0), 0.04 * k, "brass", 0.035 * k, 24)
    rod((0, 0.30, 0), (0, 0.46, 0), 0.035 * k, "brass", 0.10 * k, 28, 0.0)
    ring((0, 0.46, 0), 0.10 * k, 0.012, "copper", (math.pi / 2, 0, 0))
    for i in range(7):  # leather bellows
        y = -0.02 - i * 0.026
        rod((0, y, 0), (0, y - 0.016, 0), 0.075 * k, "leather", 0.062 * k, 20)
    ball((0, -0.25, -0.02), 0.10 * k, "green" if cyclone else "cloth", (1, 1.15, 1))
    ring((0, -0.19, -0.01), 0.075 * k, 0.008, "brass", (math.pi / 2, 0, 0))
    rod((0, 0.02, -0.04), (0, 0.0, -0.16), 0.022, "wood")
    wraps((0, 0.012, -0.08), (0, 0.003, -0.14), 0.023, n=4)
    for y in (0.09, 0.2):
        ring((0, y, 0), 0.043 * k, 0.007, "iron", (math.pi / 2, 0, 0))
    if cyclone:
        pts = [(math.cos(t * 0.9) * (0.05 + t * 0.006), 0.05 + t * 0.022, math.sin(t * 0.9) * (0.05 + t * 0.006)) for t in range(18)]
        tube(pts, 0.008, "gold")
        crystal((0, 0.1, 0.085), 0.03)
        for x in (-0.07, 0.07):
            rod((x, -0.08, 0), (x, 0.1, 0), 0.016, "copper")
    else:
        crystal((0, 0.14, 0.055), 0.018)


def sprayer(enchanted=False):
    tank = "crystal" if enchanted else "copper"
    rod((0, -0.24, -0.02), (0, -0.02, -0.02), 0.08, tank, sides=24, bevel=0.03)
    for y in (-0.21, -0.13, -0.05):
        ring((0, y, -0.02), 0.083, 0.009, "brass" if enchanted else "leather", (math.pi / 2, 0, 0))
    rod((0, -0.02, -0.02), (0, 0.1, 0), 0.03, "brass", 0.018)
    rod((0, 0.1, 0), (0, 0.48, 0), 0.016, "brass")
    rod((0, -0.02, -0.08), (0, 0.02, -0.18), 0.022, "wood")
    wraps((0, 0.0, -0.1), (0, 0.012, -0.16), 0.023, n=4)
    rod((0, -0.13, 0.06), (0, -0.13, 0.14), 0.01, "iron")
    rod((-0.06, -0.13, 0.14), (0.06, -0.13, 0.14), 0.016, "wood")
    tube([(0, -0.2, 0.05), (0.09, -0.05, 0.07), (0.04, 0.12, 0.02)], 0.012, "leather")
    if enchanted:
        for i in range(3):
            a = i / 3 * math.tau + math.pi / 2
            tube([(0, 0.44, 0), (math.cos(a) * 0.05, 0.5, math.sin(a) * 0.05), (math.cos(a) * 0.035, 0.57, math.sin(a) * 0.035)], 0.009, "gold")
        crystal((0, 0.54, 0), 0.028)
        ring((0, 0.3, 0), 0.045, 0.006, "gold", (math.pi / 2, 0, 0))
    else:
        rod((0, 0.48, 0), (0, 0.54, 0), 0.022, "brass", 0.038)
        ring((0, 0.54, 0), 0.038, 0.006, "iron", (math.pi / 2, 0, 0))


def staff(ancient=False):
    """Held upright: the shaft runs along +Z."""
    pts = [(0, 0, -0.45), (0.012, 0.008, -0.18), (-0.008, -0.004, 0.1), (0.014, 0.004, 0.36), (0, 0, 0.52)]
    tube(pts, 0.03 if ancient else 0.024, "darkwood" if ancient else "wood")
    wraps((0, 0, -0.08), (0, 0, 0.1), 0.033 if ancient else 0.028)
    ball((0, 0, -0.46), 0.038, "brass")
    if ancient:
        box((0, 0, 0.56), (0.14, 0.09, 0.09), "stone", bevel=0.02)
        engraving((0, -0.047, 0.56), 0.11, "gold")
        for x in (-0.07, 0.07):
            tube([(x, 0, 0.57), (x * 1.6, 0, 0.68), (x * 0.5, 0, 0.79)], 0.022, "stone")
        crystal((0, 0, 0.71), 0.055, "gold", 1.5)
        for k, rot in enumerate(((0.5, 0, 0), (-0.6, 0.4, 0), (1.5, 0.2, 0))):
            ring((0, 0, 0.71), 0.14 + k * 0.012, 0.007, "brass", rot)
        for i in range(4):
            a = i / 4 * math.tau
            crystal((math.cos(a) * 0.17, math.sin(a) * 0.17, 0.66), 0.018, "violet")
    else:
        for x in (-1, 1):
            tube([(0, 0, 0.5), (x * 0.08, 0, 0.58), (x * 0.075, 0, 0.68), (x * 0.03, 0, 0.73)], 0.014, "wood")
        crystal((0, 0, 0.64), 0.045)
        ring((0, 0, 0.64), 0.085, 0.006, "brass", (math.pi / 2, 0, 0))
        for x, mat in ((-0.02, "cloth"), (0.025, "blue")):
            tube([(x, 0, 0.47), (x * 5, -0.03, 0.34), (x * 4, -0.02, 0.2)], 0.006, mat)


# ---------- things that only appear as icons (and the pixie) ----------
def pixie(at=(0, 0, 0), k=1.0, mat="gold"):
    p = Vector(at)
    ball(p, 0.07 * k, mat)
    ball(p + Vector((0, 0, 0.09 * k)), 0.045 * k, mat)
    for x in (-1, 1):
        ball(p + Vector((x * 0.11 * k, 0, 0.05 * k)), 0.085 * k, "wing", (1, 0.12, 0.5))
        ball(p + Vector((x * 0.085 * k, 0, -0.03 * k)), 0.05 * k, "wing", (1, 0.12, 0.55))
        ball(p + Vector((x * 0.018 * k, -0.04 * k, 0.1 * k)), 0.008 * k, "darkwood")


def sack(mat="cloth", k=1.0, band="leather"):
    ball((0, 0, 0), 0.2 * k, mat, (1, 0.9, 0.95), 4)
    rod((0, 0, 0.15 * k), (0, 0, 0.27 * k), 0.07 * k, mat, 0.12 * k)
    ring((0, 0, 0.19 * k), 0.082 * k, 0.014 * k, band)


def backpack(mat="leather", tier=1):
    box((0, 0, 0), (0.34, 0.2, 0.4), mat, bevel=0.07)
    box((0, -0.02, 0.17), (0.36, 0.23, 0.1), "tan" if mat == "leather" else mat, bevel=0.04)
    box((0, -0.12, -0.07), (0.22, 0.05, 0.17), "tan", bevel=0.025)
    for x in (-0.09, 0.09):
        box((x, -0.14, 0.11), (0.03, 0.02, 0.16), "darkwood")
        box((x, -0.15, 0.06), (0.05, 0.02, 0.035), "brass")
    if tier >= 2:
        rod((-0.22, 0, 0.25), (0.22, 0, 0.25), 0.065, "green", sides=20, bevel=0.02)
        for x in (-0.17, 0.17):
            for z in (-0.17, 0.12):
                box((x, -0.09, z), (0.05, 0.06, 0.05), "iron")
    if tier >= 3:
        crystal((0, -0.16, -0.06), 0.045, "crystal", 1.3)
        ring((0, -0.155, -0.06), 0.07, 0.008, "gold", (math.pi / 2, 0, 0))


def compression():
    box((0, 0, 0), (0.28, 0.28, 0.28), "darkwood", bevel=0.02)
    for a in (-0.14, 0.14):
        for b in (-0.14, 0.14):
            box((a, b, 0), (0.045, 0.045, 0.3), "brass")
            box((a, 0, b), (0.045, 0.3, 0.045), "brass")
    crystal((0, -0.16, 0), 0.06, "violet", 1.2)
    for x in (-1, 1):
        tube([(x * 0.33, -0.1, 0.1), (x * 0.22, -0.14, 0.02), (x * 0.1, -0.17, 0)], 0.01, "violet")


def cauldron():
    ball((0, 0, 0), 0.22, "iron", (1, 1, 0.85), 4)
    ring((0, 0, 0.15), 0.16, 0.028, "iron")
    rod((0, 0, 0.14), (0, 0, 0.155), 0.15, "violet")
    for i in range(3):
        a = i / 3 * math.tau
        rod((math.cos(a) * 0.12, math.sin(a) * 0.12, -0.14), (math.cos(a) * 0.16, math.sin(a) * 0.16, -0.25), 0.028, "iron", 0.014)
    tube([(-0.21, 0, 0.1), (0, 0, 0.38), (0.21, 0, 0.1)], 0.014, "brass")
    for p in ((0.04, 0, 0.22), (-0.06, 0, 0.27), (0.01, 0, 0.31)):
        ball(p, 0.022, "violet")


def connection():
    box((0, 0, 0), (0.24, 0.1, 0.36), "stone", bevel=0.07)
    ring((0, -0.055, 0.03), 0.075, 0.012, "violet", (math.pi / 2, 0, 0))
    crystal((0, -0.06, 0.03), 0.028, "violet", 1.2)
    for z in (-0.09, -0.13):
        engraving((0, -0.052, z), 0.14, "violet")
    for x in (-0.22, 0.22):
        crystal((x, 0, 0.06), 0.035, "violet", 1.8)


def courier():
    pixie((0, 0, 0.14), 1.3, "gold")
    tube([(0, 0, 0.06), (0, 0, -0.04)], 0.006, "leather")
    sack("cloth", 0.55)
    for o in list(bpy.context.collection.objects)[-3:]:
        o.location.z -= 0.12


def swarm():
    for i, (x, z, k) in enumerate(((0, 0, 0.9), (-0.22, 0.14, 0.6), (0.23, 0.1, 0.65), (-0.17, -0.17, 0.55), (0.18, -0.18, 0.6), (0.02, 0.26, 0.5))):
        pixie((x, 0, z), k, "gold" if i % 2 else "crystal")


def companions():
    for x, z, k, m in ((-0.12, -0.04, 0.85, "crystal"), (0.12, 0.08, 0.85, "gold")):
        pixie((x, 0, z), k, m)


def bright_pixie():
    pixie((0, 0, 0), 1.6, "crystal")
    for i in range(5):
        a = i / 5 * math.tau
        crystal((math.cos(a) * 0.27, 0, 0.05 + math.sin(a) * 0.27), 0.018, "gold")


def greater_pixie():
    pixie((0, 0, 0), 1.7, "violet")
    ring((0, 0, 0.2), 0.07, 0.012, "gold", (0.3, 0, 0))
    for x in (-0.24, 0.24):
        crystal((x, 0, -0.1), 0.03, "violet")


def boot(wings=False, mat="leather"):
    box((0, 0.02, -0.12), (0.14, 0.3, 0.09), mat, bevel=0.04)
    box((0, 0.02, -0.175), (0.16, 0.32, 0.035), "darkwood")
    rod((0, -0.07, -0.11), (0, -0.08, 0.14), 0.075, mat, 0.085)
    ring((0, -0.08, 0.14), 0.085, 0.016, "tan")
    for z in (-0.04, 0.04):
        ring((0, -0.075, z), 0.08, 0.008, "brass")
    if wings:
        for x in (-1, 1):
            for i in range(3):
                ball((x * (0.13 + i * 0.015), -0.08 - i * 0.05, 0.03 + i * 0.055), 0.09 - i * 0.015, "wing", (0.15, 1, 0.3))


def shoes():
    boot()


def wind_boots():
    boot(True, "blue")


def sprint(level=1):
    boot(False, "tan" if level == 1 else "red")
    for i in range(3):
        z = 0.08 - i * 0.09
        tube([(0.02, -0.17, z), (0.02, -0.3 - i % 2 * 0.06, z)], 0.012, "crystal" if level > 1 else "cloth")


def quick_hand(level=1):
    glove()
    for o in bpy.context.collection.objects:
        if o.type == "MESH" and o.data.materials[0].name == "tan":
            o.data.materials[0] = material("skin")
    for i in range(1 + level):
        x = -0.09 + i * 0.09
        tube([(x, -0.11, 0.02), (x, -0.22, 0.02)], 0.009, "gold")


def climb_glove(level=1):
    glove()
    mat = ["", "iron", "brass", "gold"][level]
    for x in (-0.06, -0.025, 0.012, 0.048):
        tube([(x, 0.15, 0.015), (x * 1.1, 0.215, 0.012), (x * 1.15, 0.235, -0.035)], 0.008, mat)
    for i in range(level):
        ring((0, -0.09 - i * 0.026, 0), 0.084, 0.006, mat, (math.pi / 2, 0, 0))


def legs():
    boot(False, "leather")
    pts = [(math.cos(t * 1.2) * 0.07, math.sin(t * 1.2) * 0.07 - 0.02, -0.2 - t * 0.009) for t in range(22)]
    tube(pts, 0.012, "brass")


def dexterity():
    for i in range(12):
        a = i / 12 * math.tau
        box((math.cos(a) * 0.16, 0, math.sin(a) * 0.16), (0.05, 0.05, 0.05), "brass", (0, -a, 0))
    ring((0, 0, 0), 0.13, 0.035, "brass", (math.pi / 2, 0, 0))
    crystal((0, 0, 0), 0.06)


def spider_gloves():
    climb_glove(2)
    for o in bpy.context.collection.objects:
        if o.type == "MESH" and o.data.materials and o.data.materials[0].name == "tan":
            o.data.materials[0] = material("blue")
    for i in range(6):
        a = i / 6 * math.tau
        tube([(0, -0.02, 0.09), (math.cos(a) * 0.07, -0.02 + math.sin(a) * 0.07, 0.092)], 0.004, "wing")


def hook():
    rod((0, 0, -0.08), (0, 0, 0.2), 0.022, "iron")
    for i in range(3):
        a = i / 3 * math.tau
        tube([(0, 0, 0.18), (math.cos(a) * 0.1, math.sin(a) * 0.1, 0.2), (math.cos(a) * 0.14, math.sin(a) * 0.14, 0.1)], 0.018, "iron")
    ring((0, 0, -0.1), 0.035, 0.01, "brass", (math.pi / 2, 0, 0))
    tube([(0, 0, -0.13), (-0.12, 0, -0.2), (-0.02, 0, -0.27), (0.14, 0, -0.2)], 0.014, "cloth")


def cloak():
    for i in range(-4, 5):
        x = i * 0.052
        tube([(x * 0.3, 0, 0.22), (x * 0.8, 0.02 * (i % 2), 0.0), (x * 1.25, 0.03 * (i % 2), -0.22 - abs(i) * 0.006)], 0.033, "green")
    ring((0, -0.02, 0.23), 0.06, 0.018, "brass", (math.pi / 2, 0, 0))
    crystal((0, -0.05, 0.23), 0.022)


def levitation():
    crystal((0, 0, 0.04), 0.09, "violet", 1.7)
    for k, z in enumerate((-0.19, -0.24)):
        ring((0, 0, z), 0.14 - k * 0.05, 0.012, "gold")
    for x in (-1, 1):
        for i in range(3):
            ball((x * (0.16 + i * 0.035), 0, 0.06 - i * 0.065), 0.1 - i * 0.018, "wing", (1, 0.15, 0.3))


def pouch():
    sack("leather", 0.75, "brass")


def cloth_bag():
    sack("cloth", 1.0)


def bottomless():
    sack("blue", 1.1, "gold")
    for p in ((-0.1, -0.2, 0.0), (0.09, -0.19, -0.07), (0.02, -0.21, 0.08)):
        crystal(p, 0.018, "gold")


ITEMS = {  # name: (builder, export a model, icon view direction)
    "gloves": (glove, True), "scraper": (scraper, True), "wide_scraper": (lambda: scraper(True), True),
    "brush": (stone_brush, True), "rotary": (rotary, True), "rotary2": (lambda: rotary(True), True),
    "vacuum": (vacuum, True), "cyclone": (lambda: vacuum(True), True), "sprayer": (sprayer, True),
    "sprayer2": (lambda: sprayer(True), True), "wind_staff": (staff, True), "ancient_staff": (lambda: staff(True), True),
    "pixie": (pixie, True),
    "sprint": (sprint, False), "sprint2": (lambda: sprint(2), False), "quick1": (quick_hand, False), "quick2": (lambda: quick_hand(2), False),
    "boots": (shoes, False), "climb1": (climb_glove, False), "climb2": (lambda: climb_glove(2), False), "climb3": (lambda: climb_glove(3), False),
    "legs": (legs, False), "dexterity": (dexterity, False), "spider": (spider_gloves, False), "grapple": (hook, False),
    "cloak": (cloak, False), "wind_boots": (wind_boots, False), "levitation": (levitation, False),
    "pouch": (pouch, False), "cloth_bag": (cloth_bag, False), "backpack": (backpack, False), "backpack2": (lambda: backpack("leather", 2), False),
    "backpack3": (lambda: backpack("blue", 3), False), "bottomless": (bottomless, False), "compression": (compression, False),
    "portable": (cauldron, False), "connection": (connection, False),
    "pixie1": (pixie, False), "pixies": (companions, False), "courier": (courier, False), "bright": (bright_pixie, False),
    "swarm": (swarm, False), "greater": (greater_pixie, False),
}


def meshes():
    bpy.ops.object.select_all(action="DESELECT")
    for o in list(bpy.context.collection.objects):
        if o.type in {"MESH", "CURVE"}:
            o.select_set(True)
            bpy.context.view_layer.objects.active = o
    bpy.ops.object.convert(target="MESH")
    return [o for o in bpy.context.collection.objects if o.type == "MESH"]


def icon(name, objs):
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    low = Vector(map(min, zip(*pts)))
    high = Vector(map(max, zip(*pts)))
    middle = (low + high) / 2
    direction = Vector((1.0, -0.75, 0.6)).normalized()
    cam = bpy.data.cameras.new("c")
    cam.type = "ORTHO"
    eye = bpy.data.objects.new("c", cam)
    bpy.context.collection.objects.link(eye)
    eye.location = middle + direction * 4
    eye.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
    right = eye.rotation_euler.to_matrix() @ Vector((1, 0, 0))
    up = eye.rotation_euler.to_matrix() @ Vector((0, 1, 0))
    cam.ortho_scale = 1.12 * max(max((p - middle).dot(a) for p in pts) - min((p - middle).dot(a) for p in pts) for a in (right, up))
    for energy, rot in ((3.0, (0.7, 0.2, 0.6)), (1.2, (1.2, -0.6, -1.2))):
        sun = bpy.data.lights.new("s", "SUN")
        sun.energy = energy
        s = bpy.data.objects.new("s", sun)
        s.rotation_euler = rot
        bpy.context.collection.objects.link(s)
    scene = bpy.context.scene
    scene.camera = eye
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.cycles.seed = 1
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = 128
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.35, 0.38, 0.5, 1)
    scene.world = world
    scene.render.filepath = str(ICONS / f"{name}.png")
    bpy.ops.render.render(write_still=True)


def main():
    MODELS.mkdir(exist_ok=True)
    ICONS.mkdir(exist_ok=True)
    wanted = sys.argv[1:] or list(ITEMS)
    for name in wanted:
        builder, export = ITEMS[name]
        bpy.ops.wm.read_factory_settings(use_empty=True)
        materials.clear()
        rng.seed(name)
        builder()
        objs = meshes()
        if export:
            bpy.ops.object.select_all(action="DESELECT")
            for o in objs:
                o.select_set(True)
            bpy.context.view_layer.objects.active = objs[0]
            bpy.ops.export_scene.gltf(filepath=str(MODELS / f"{name}.glb"), use_selection=True, export_apply=True, export_yup=True)
        icon(name, objs)
        print("BUILT", name)


if __name__ == "__main__":
    main()
