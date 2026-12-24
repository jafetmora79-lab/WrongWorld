"""The pictures of everything you carry and can buy, rendered from the 3D models.

    uv run --no-project --python 3.13 --with bpy --with pillow --with numpy --with scipy python assets/make_pictures.py [name ...]

Small pictures need help to read: every edge is rounded and a little worn, there
is grain in the leather and wood, a bright light from behind cuts each one out of
its background, and a dark line runs round it.
"""
import math, pathlib, sys, tempfile
import bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image
from scipy import ndimage as nd

HERE = pathlib.Path(__file__).resolve().parent
PACK = HERE.parent.parent / "source_assets" / "equipment_pack" / "glb"
RENAME = {"quick_i": "quick1", "quick_ii": "quick2", "climb_i": "climb1", "climb_ii": "climb2", "climb_iii": "climb3",
          "backpack_ii": "backpack2", "backpack_iii": "backpack3", "sprint_ii": "sprint2",
          "rotary_ii": "rotary2", "sprayer_ii": "sprayer2", "pixie_i": "pixie1"}
SIZE = 224
BAGS = {"pouch": "pouch", "cloth_bag": "cloth_bag", "backpack": "backpack", "backpack2": "backpack_ii", "backpack3": "backpack_iii", "bottomless": "bottomless"}
STEPS = 5                    # pictures of a bag from empty to full
BAG = 208
# where to look from, if not from the front right and above; and how far to tip the thing over
VIEW = {"ancient_staff": ((0.3, -1, 0.15), 38), "wind_staff": ((0.3, -1, 0.15), 38), "scraper": ((0.45, -1, 0.35), 24), "wide_scraper": ((0.45, -1, 0.35), 14), "runed_scraper": ((0.45, -1, 0.35), 14),
        "cauldron": ((0.25, -1, 0.62), 0), "portable": ((0.35, -1, 0.7), 0)}


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    bpy.context.view_layer.update()
    return [o for o in bpy.context.scene.objects if o.type == "MESH"]


def points(meshes):
    out = []
    graph = bpy.context.evaluated_depsgraph_get()
    for o in meshes:
        e = o.evaluated_get(graph)
        out += [o.matrix_world @ v.co for v in e.data.vertices]
    return out


def weather(big, painted=False):
    """Rounded, worn edges and a little grain on every material."""
    for m in bpy.data.materials:
        if m.node_tree is None or m.name == "moss":
            continue
        t = m.node_tree
        b = next((n for n in t.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if b is None:
            continue
        glows = b.inputs["Emission Strength"].default_value > 0 and sum(b.inputs["Emission Color"].default_value[:3]) > 0.05
        if painted:
            b.inputs["Metallic"].default_value = 0.0
            continue
        colour = b.inputs["Base Color"].default_value[:]
        if glows:
            b.inputs["Emission Strength"].default_value = min(b.inputs["Emission Strength"].default_value, 1.6)
        bevel = t.nodes.new("ShaderNodeBevel")
        bevel.samples = 8
        bevel.inputs["Radius"].default_value = big * 0.014
        noise = t.nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 9.0 / big
        noise.inputs["Detail"].default_value = 6
        where = t.nodes.new("ShaderNodeTexCoord")
        t.links.new(where.outputs["Object"], noise.inputs["Vector"])
        bump = t.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.0 if glows else 0.16
        bump.inputs["Distance"].default_value = big * 0.02
        t.links.new(noise.outputs["Fac"], bump.inputs["Height"])
        t.links.new(bevel.outputs["Normal"], bump.inputs["Normal"])
        t.links.new(bump.outputs["Normal"], b.inputs["Normal"])
        # edges rubbed lighter: where the rounded surface leaves the flat one
        flat = t.nodes.new("ShaderNodeNewGeometry")
        dot = t.nodes.new("ShaderNodeVectorMath")
        dot.operation = "DOT_PRODUCT"
        t.links.new(bevel.outputs["Normal"], dot.inputs[0])
        t.links.new(flat.outputs["True Normal"], dot.inputs[1])
        worn = t.nodes.new("ShaderNodeMapRange")
        worn.inputs["From Min"].default_value = 0.995
        worn.inputs["From Max"].default_value = 0.86
        t.links.new(dot.outputs["Value"], worn.inputs["Value"])
        tone = t.nodes.new("ShaderNodeMapRange")          # patches darker and lighter
        tone.inputs["To Min"].default_value = 0.68
        tone.inputs["To Max"].default_value = 1.28
        t.links.new(noise.outputs["Fac"], tone.inputs["Value"])
        scale = t.nodes.new("ShaderNodeVectorMath")
        scale.operation = "SCALE"
        scale.inputs[0].default_value = colour[:3]
        t.links.new(tone.outputs["Result"], scale.inputs["Scale"])
        mix = t.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        t.links.new(worn.outputs["Result"], mix.inputs[0])
        t.links.new(scale.outputs["Vector"], mix.inputs[6])
        mix.inputs[7].default_value = [min(c * 1.7 + 0.07, 1.0) for c in colour[:3]] + [1]
        t.links.new(mix.outputs[2], b.inputs["Base Color"])
        b.inputs["Roughness"].default_value = 0.34 if b.inputs["Metallic"].default_value > 0.4 else 0.55


def light(kind, at, aim, energy, size, colour):
    lamp = bpy.data.lights.new("l", "AREA")
    lamp.energy, lamp.size, lamp.color = energy, size, colour
    o = bpy.data.objects.new("l", lamp)
    o.location = at
    o.rotation_euler = (aim - at).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(o)


def shoot(name, meshes, way, tip=0, painted=False, pts=None, done=None, size=SIZE, samples=28):
    pts = pts or points(meshes)
    low, high = Vector(map(min, zip(*pts))), Vector(map(max, zip(*pts)))
    middle, big = (low + high) / 2, (high - low).length
    if not painted:
        for o in meshes:                    # round what should be round
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.select_all(action="DESELECT")
            o.select_set(True)
            bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))
    weather(big, painted)
    way = Vector(way).normalized()
    cam = bpy.data.cameras.new("c")
    cam.type = "ORTHO"
    cam.clip_end = big * 20
    eye = bpy.data.objects.new("c", cam)
    bpy.context.collection.objects.link(eye)
    turn = (-way).to_track_quat("-Z", "Y").to_matrix() @ Matrix.Rotation(math.radians(tip), 3, "Z")
    x, y = turn @ Vector((1, 0, 0)), turn @ Vector((0, 1, 0))
    along = [[(p - middle).dot(a) for p in pts] for a in (x, y)]
    centre = middle + x * (max(along[0]) + min(along[0])) / 2 + y * (max(along[1]) + min(along[1])) / 2
    cam.ortho_scale = 1.06 * max(max(a) - min(a) for a in along)
    eye.matrix_world = Matrix.Translation(centre + way * big * 5) @ turn.to_4x4()
    unit = cam.ortho_scale
    e = unit * unit
    light("key", centre + (way * 1.5 - x * 1.2 + y * 1.7) * unit, centre, 62 * e, unit * 1.1, (1.0, 0.93, 0.82))
    light("fill", centre + (way * 1.6 + x * 1.7 - y * 0.2) * unit, centre, 17 * e, unit * 2.0, (0.75, 0.86, 1.0))
    light("rim", centre + (-way * 1.3 + x * 1.3 + y * 0.9) * unit, centre, 105 * e, unit * 0.8, (0.80, 0.93, 1.0))
    light("rim", centre + (-way * 1.3 - x * 1.4 + y * 0.6) * unit, centre, 70 * e, unit * 0.8, (1.0, 0.80, 0.52))
    s = bpy.context.scene
    s.camera = eye
    s.render.engine = "CYCLES"
    s.render.threads_mode = "FIXED"
    s.render.threads = 1
    s.cycles.samples = samples
    s.cycles.use_denoising = False
    s.cycles.max_bounces = 4
    s.render.film_transparent = True
    s.render.resolution_x = s.render.resolution_y = size * 2 - 24
    s.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.33, 0.36, 0.45, 1)
    s.world = world
    with tempfile.TemporaryDirectory() as folder:
        s.render.filepath = f"{folder}/a.png"
        bpy.ops.render.render(write_still=True)
        (done or finish)(name, Image.open(f"{folder}/a.png").convert("RGBA"))


def finish(name, im):
    """Centre it, draw the dark line round it, and shrink."""
    box = im.getchannel("A").point(lambda a: 255 if a > 20 else 0).getbbox()
    im = ringed(im.crop(box), SIZE)
    im.save(HERE / "icons" / f"{name}.png", optimize=True)
    print("BUILT", name)


def ringed(im, size):
    n = size * 2
    whole = Image.new("RGBA", (n, n))
    whole.paste(im, ((n - im.width) // 2, (n - im.height) // 2))
    d = np.asarray(whole).astype(float) / 255
    c, a = d[..., :3], d[..., 3]
    far = nd.distance_transform_edt(a < 0.5)
    line = np.clip(8.0 - far, 0, 1)[..., None]
    grey = c.mean(2, keepdims=True)
    c = np.clip(grey + (c - grey) * 1.14, 0, 1)
    out_a = np.maximum(a, line[..., 0])
    out = (c * a[..., None] + np.array([0.085, 0.05, 0.03]) * (out_a - a)[..., None]) / np.maximum(out_a, 1e-6)[..., None]
    im = Image.fromarray((np.dstack([out, out_a]) * 255 + 0.5).astype(np.uint8), "RGBA")
    return im.convert("RGBa").resize((size, size), Image.LANCZOS).convert("RGBA")


def tinted(colour):
    for m in bpy.data.materials:
        b = m.node_tree and m.node_tree.nodes.get("Principled BSDF")
        if b and b.inputs["Emission Strength"].default_value > 0 and sum(b.inputs["Emission Color"].default_value[:3]) > 0.05:
            b.inputs["Base Color"].default_value = (*colour, 1)
            b.inputs["Emission Color"].default_value = (*colour, 1)


def cauldron():
    meshes = load(HERE / "cauldron" / "cauldron.glb")
    pts = points(meshes)
    low, high = Vector(map(min, zip(*pts))), Vector(map(max, zip(*pts)))
    tall = high.z - low.z
    glow = bpy.data.materials.new("brew")
    glow.use_nodes = True
    t = glow.node_tree
    b = t.nodes["Principled BSDF"]
    noise = t.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 5 / tall
    noise.inputs["Distortion"].default_value = 2.5
    ramp = t.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0.38, 0.62
    ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[1].color = (0.03, 0.40, 0.01, 1), (0.40, 1.0, 0.06, 1)
    t.links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    t.links.new(ramp.outputs["Color"], b.inputs["Emission Color"])
    b.inputs["Emission Strength"].default_value = 0.62
    b.inputs["Base Color"].default_value = (0.02, 0.10, 0.01, 1)
    b.inputs["Roughness"].default_value = 0.5
    mid = (low + high) / 2
    wide = (high.x - low.x) * 0.34
    bpy.ops.mesh.primitive_cylinder_add(radius=wide, depth=0.01 * tall, vertices=64, location=(mid.x, mid.y, low.z + tall * 0.875))
    bpy.context.object.data.materials.append(glow)
    for dx, dy, r in ((-0.45, -0.3, 0.17), (0.25, -0.5, 0.12), (0.5, 0.05, 0.2), (-0.05, 0.2, 0.15), (-0.2, -0.65, 0.08)):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=r * wide, segments=32, ring_count=16, location=(mid.x + dx * wide, mid.y + dy * wide, low.z + tall * 0.885))
        bpy.ops.object.shade_smooth()
        bpy.context.object.data.materials.append(glow)
    shoot("cauldron", meshes, VIEW["cauldron"][0], 0, True)


def moss(at, core):
    """A leafy tuft at every point, growing away from the core."""
    rng = np.random.default_rng(5)
    n = len(at)
    out = at - core
    out /= np.linalg.norm(out, axis=1, keepdims=True) + 1e-6
    out += rng.normal(0, 0.55, (n, 3)) + [0, 0, 0.25]
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    side = np.cross(out, rng.normal(0, 1, (n, 3)))
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    up = np.cross(side, out)
    long = rng.uniform(0.09, 0.15, (n, 1))
    wide = long * rng.uniform(0.24, 0.34, (n, 1))
    # a leaf folded along its middle, its tip bending over
    v = np.stack([at, at + out * long * 0.5 + side * wide + up * wide * 0.35, at + out * long * 0.55,
                  at + out * long * 0.5 - side * wide + up * wide * 0.35, at + out * long + up * long * 0.18], 1)
    faces = [[k * 5 + i for i in f] for k in range(n) for f in ((0, 1, 2), (0, 2, 3), (2, 1, 4), (2, 4, 3))]
    mesh = bpy.data.meshes.new("moss")
    mesh.from_pydata(v.reshape(-1, 3).tolist(), [], faces)
    t = rng.beta(1.6, 1.6, (n, 1))
    tone = np.array([0.045, 0.17, 0.010]) * (1 - t) + np.array([0.33, 0.60, 0.045]) * t
    colour = np.repeat(np.hstack([tone, np.ones((n, 1))]), 5, axis=0)
    colour.reshape(n, 5, 4)[:, 0, :3] *= 0.35          # dark at the root
    mesh.color_attributes.new("tone", "FLOAT_COLOR", "POINT").data.foreach_set("color", colour.ravel())
    paint = bpy.data.materials.new("moss")
    paint.use_nodes = True
    b = paint.node_tree.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.6
    read = paint.node_tree.nodes.new("ShaderNodeVertexColor")
    read.layer_name = "tone"
    paint.node_tree.links.new(read.outputs["Color"], b.inputs["Base Color"])
    mesh.materials.append(paint)
    o = bpy.data.objects.new("moss", mesh)
    bpy.context.collection.objects.link(o)
    return o


def stuffed(name, share):
    """The bag with this much moss really in it: it wells up out of the mouth of a
    sack, and pushes up the flap of a backpack."""
    meshes = load(PACK / f"{BAGS[name]}.glb")
    rng = np.random.default_rng(3)
    lid = [o for o in meshes if "pocket" not in o.name and any(w in o.name for w in ("flap", "Flap", "handle", "lanket", "spiral"))]
    if not lid:
        if share > 0:
            wide = 0.20 + 0.18 * share ** 2
            top = 1.03 + 0.31 * share ** 1.3
            foot = min(1.0, top - 0.10)
            p = rng.normal(0, 1, (int(1100 + 1500 * share), 3))
            p /= np.linalg.norm(p, axis=1, keepdims=True)
            p *= rng.uniform(0.55, 1, (len(p), 1)) ** 0.5
            p[:, 2] = np.abs(p[:, 2])
            lumps = 1 + 0.10 * np.sin(p[:, 0] * 7 + 1) * np.cos(p[:, 1] * 6)
            at = np.column_stack([p[:, 0] * wide, 0.02 + p[:, 1] * wide, foot + p[:, 2] * (top - foot) * lumps])
            meshes.append(moss(at, np.array([0, 0.02, foot - 0.15])))
        return meshes
    main_flap = next(o for o in lid if o.name.startswith("Curved"))
    corners = points([main_flap])
    back, front = max(p.y for p in corners) - 0.04, min(p.y for p in corners)
    hinge = Vector((0, back, 0.98))
    angle = math.radians(36 * share)
    turn = Matrix.Translation(hinge) @ Matrix.Rotation(-angle, 4, "X") @ Matrix.Translation(-hinge)
    for o in lid:
        o.matrix_world = turn @ o.matrix_world
    bpy.context.view_layer.update()
    if share > 0:
        n = int(2500 + 3500 * share)
        x = rng.uniform(-0.49, 0.49, n)
        t = rng.uniform(0, 1, n)                     # from the hinge to the front
        t = np.where(rng.uniform(0, 1, n) < 0.6, 1 - (1 - t) * 0.22, t)
        u = rng.uniform(0, 1, n)
        deep = back - front - 0.14
        room = math.tan(angle) * deep * t * 0.86
        bulge = 0.10 * share * np.sin(np.pi * np.clip(u, 0, 1)) * (t > 0.7)
        lump = 1 + 0.12 * np.sin(x * 13 + 2)
        at = np.column_stack([x, back - deep * t - bulge * lump, 1.0 + room * u])
        # some of it spills over the front edge
        spill = rng.uniform(0, 1, n) < 0.16 * share
        hang = 0.13 * share * (0.5 + 0.5 * np.sin(x * 9 + 1)) * rng.uniform(0, 1, n)
        at[spill, 1] = front + 0.06
        at[spill, 2] = 1.03 - hang[spill]
        meshes.append(moss(at, np.array([0, back, 0.85])))
    return meshes


def bag(name):
    """assets/icons/bags/<name>.png: the same bag from empty to full, side by side."""
    frame = points(stuffed(name, 0.0)) + points(stuffed(name, 1.0))
    frame = [p.copy() for p in frame]
    strip = Image.new("RGBA", (BAG * STEPS, BAG))
    for k in range(STEPS):
        shoot(name, stuffed(name, k / (STEPS - 1)), (0.55, -1.0, 0.6), 0, False, frame,
              lambda _, im: strip.paste(ringed(im, BAG), (BAG * k, 0)), BAG, 20)
    (HERE / "icons" / "bags").mkdir(exist_ok=True)
    strip.save(HERE / "icons" / "bags" / f"{name}.png", optimize=True)
    print("BUILT", name, "from empty to full")


def main():
    sources = {RENAME.get(p.stem, p.stem): p.stem for p in PACK.glob("*.glb")}
    sources["greater"] = "pixie"            # the pack's own is a backpack; the upgrade is Greater pixies
    sources["spider"] = "climb_iii"         # and this one a vacuum
    for name in sys.argv[1:] or [*sorted(sources), "runed_scraper", "cauldron", *("bag:" + b for b in BAGS)]:
        if name.startswith("bag:"):
            bag(name[4:])
            continue
        if name == "cauldron":
            cauldron()
            continue
        if name.endswith("scraper"):        # our own (make_scrapers.py), stood on end
            meshes = load(HERE / "items" / f"{name}.glb")
            for o in meshes:
                o.matrix_world = Matrix.Rotation(math.radians(90), 4, "X") @ o.matrix_world
            bpy.context.view_layer.update()
        else:
            meshes = load(PACK / f"{sources[name]}.glb")
        if name == "greater":
            tinted((0.55, 0.2, 1.0))
        if name == "spider":
            tinted((0.62, 0.10, 1.0))
        way, tip = VIEW.get(name, ((0.55, -1.0, 0.6), 0))
        shoot(name, meshes, way, tip)


if __name__ == "__main__":
    main()
