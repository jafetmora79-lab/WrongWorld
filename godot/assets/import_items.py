"""Turns the equipment pack in source_assets/equipment_pack/ into game models and icons.

    pip install bpy        (Python 3.13)
    python3 godot/assets/import_items.py [name ...]

Held tools are turned to point forward (Blender +Y, Godot -Z), scaled to hand
size and moved so the grip sits at the origin.
"""
import math
import pathlib
import sys

import bpy
from mathutils import Matrix, Vector

HERE = pathlib.Path(__file__).resolve().parent
PACK = HERE.parent.parent / "source_assets" / "equipment_pack" / "glb"
MODELS = HERE / "items"
ICONS = HERE / "icons"

RENAME = {"quick_i": "quick1", "quick_ii": "quick2", "climb_i": "climb1", "climb_ii": "climb2", "climb_iii": "climb3",
          "backpack": "backpack", "backpack_ii": "backpack2", "backpack_iii": "backpack3", "sprint_ii": "sprint2",
          "rotary_ii": "rotary2", "sprayer_ii": "sprayer2", "pixie_i": "pixie1"}

# name: (turn about X, turn about Z in degrees, scale, grip point in the turned model before scaling)
HELD = {
    "gloves": (0, 180, 0.3, (0.45, -0.45, 0.35)),
    "scraper": (90, 0, 0.55, (0, -0.99, 0.05)),
    "wide_scraper": (90, 0, 0.45, (0, -0.99, 0.05)),
    "brush": (0, 90, 0.3, (0, 0, 0.6)),
    "rotary": (0, 90, 0.3, (0, 0, 0.7)),
    "rotary2": (0, 90, 0.3, (0, 0, 0.8)),
    "vacuum": (0, 180, 0.38, (0, -0.1, 0.55)),
    "cyclone": (0, 180, 0.4, (0, -0.1, 0.5)),
    "sprayer": (0, 180, 0.38, (0, -0.2, 0.45)),
    "sprayer2": (0, 180, 0.36, (0, -0.2, 0.55)),
    "wind_staff": (0, 0, 0.55, (0, 0, 0.78)),
    "ancient_staff": (0, 0, 0.55, (0, 0, 0.78)),
    "pixie": (0, 180, 0.32, (0, 0, 0.45)),
}


def load(source):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(PACK / f"{source}.glb"))
    bpy.context.view_layer.update()
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    # bake every transform, so the pieces can be moved as one
    for o in meshes:
        world = o.matrix_world.copy()
        o.parent = None
        o.data = o.data.copy()
        o.data.transform(world)
        o.matrix_world = Matrix.Identity(4)
    for o in list(bpy.context.scene.objects):
        if o.type != "MESH":
            bpy.data.objects.remove(o)
    return meshes


def joined(meshes):
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()  # one mesh, one surface per material: far fewer draw calls
    return meshes[0]


def export_held(name, source):
    about_x, about_z, scale, grip = HELD[name]
    meshes = load(source)
    turn = Matrix.Rotation(math.radians(about_z), 4, "Z") @ Matrix.Rotation(math.radians(about_x), 4, "X")
    for o in meshes:
        o.data.transform(turn)
    if name == "gloves":  # the pack holds a pair: keep the right-hand one
        for o in list(meshes):
            if sum((v.co.x for v in o.data.vertices), 0.0) / len(o.data.vertices) < 0:
                meshes.remove(o)
                bpy.data.objects.remove(o)
    obj = joined(meshes)
    obj.data.transform(Matrix.Scale(scale, 4) @ Matrix.Translation(-Vector(grip)))
    obj.name = name
    bpy.ops.export_scene.gltf(filepath=str(MODELS / f"{name}.glb"), use_selection=True, export_yup=True)


def icon(name, source, tint=None):
    meshes = load(source)
    if tint:
        for m in bpy.data.materials:
            b = m.node_tree.nodes.get("Principled BSDF")
            if b and b.inputs["Emission Strength"].default_value > 0 and sum(b.inputs["Emission Color"].default_value[:3]) > 0:
                b.inputs["Base Color"].default_value = (*tint, 1)
                b.inputs["Emission Color"].default_value = (*tint, 1)
    pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    middle = (Vector(map(min, zip(*pts))) + Vector(map(max, zip(*pts)))) / 2
    direction = Vector((0.55, -1.0, 0.6)).normalized()
    cam = bpy.data.cameras.new("c")
    cam.type = "ORTHO"
    eye = bpy.data.objects.new("c", cam)
    bpy.context.collection.objects.link(eye)
    eye.location = middle + direction * 8
    eye.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
    axes = [eye.rotation_euler.to_matrix() @ Vector(a) for a in ((1, 0, 0), (0, 1, 0))]
    cam.ortho_scale = 1.1 * max(max((p - middle).dot(a) for p in pts) - min((p - middle).dot(a) for p in pts) for a in axes)
    for energy, rot in ((3.0, (0.7, 0.2, 0.6)), (1.2, (1.2, -0.6, -1.2))):
        sun = bpy.data.lights.new("s", "SUN")
        sun.energy = energy
        s = bpy.data.objects.new("s", sun)
        s.rotation_euler = rot
        bpy.context.collection.objects.link(s)
    scene = bpy.context.scene
    scene.camera = eye
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 20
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
    sources = {RENAME.get(p.stem, p.stem): p.stem for p in PACK.glob("*.glb")}
    # the pack's "greater" is a backpack; the upgrade is Greater pixies
    sources["greater"] = "pixie"
    for name in sys.argv[1:] or sorted(sources):
        if name in HELD:
            export_held(name, sources[name])
        icon(name, sources[name], (0.55, 0.2, 1.0) if name == "greater" else None)
        print("BUILT", name)


if __name__ == "__main__":
    main()
