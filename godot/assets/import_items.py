"""Turns the equipment pack in source_assets/equipment_pack/ into game models (its pictures: make_pictures.py).

    uv run --no-project --python 3.13 --with bpy --with numpy python assets/import_items.py [name ...]

The scrapers are made in make_scrapers.py. Held tools are turned to point forward (Blender +Y, Godot -Z), scaled to hand
size and moved so the grip sits at the origin.
"""
import math
import pathlib
import sys

import bpy
from mathutils import Matrix, Vector

import smooth

HERE = pathlib.Path(__file__).resolve().parent
PACK = HERE.parent.parent / "source_assets" / "equipment_pack" / "glb"
MODELS = HERE / "items"

RENAME = {"quick_i": "quick1", "quick_ii": "quick2", "climb_i": "climb1", "climb_ii": "climb2", "climb_iii": "climb3",
          "backpack": "backpack", "backpack_ii": "backpack2", "backpack_iii": "backpack3", "sprint_ii": "sprint2",
          "rotary_ii": "rotary2", "sprayer_ii": "sprayer2", "pixie_i": "pixie1"}

# name: (turn about X, turn about Z in degrees, scale, grip point in the turned model before scaling)
HELD = {
    "gloves": (0, 180, 0.3, (0.45, -0.45, 0.35)),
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


# Things Bodkin sells that you never hold: they stand on his counter, front toward you.
SHOWN = {"cloth_bag": 0.50, "backpack": 0.52, "backpack2": 0.56, "backpack3": 0.58, "bottomless": 0.54, "compression": 0.46,
         "portable": 0.50, "connection": 0.52, "grapple": 0.50}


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
    smooth.finish(obj)
    bpy.ops.export_scene.gltf(filepath=str(MODELS / f"{name}.glb"), use_selection=True, export_yup=True)


def export_shown(name, source):
    obj = joined(load(source))
    corners = [v.co for v in obj.data.vertices]
    low = [min(c[k] for c in corners) for k in range(3)]
    high = [max(c[k] for c in corners) for k in range(3)]
    size = SHOWN[name] / max(high[k] - low[k] for k in range(3))
    middle = Vector([(low[k] + high[k]) / 2 for k in range(3)])
    obj.data.transform(Matrix.Scale(size, 4) @ Matrix.Translation(-middle))
    obj.name = name
    smooth.finish(obj)
    bpy.ops.export_scene.gltf(filepath=str(MODELS / f"{name}.glb"), use_selection=True, export_yup=True)


def main():
    MODELS.mkdir(exist_ok=True)
    sources = {RENAME.get(p.stem, p.stem): p.stem for p in PACK.glob("*.glb")}
    for name in sys.argv[1:] or sorted(sources):
        if name in HELD:
            export_held(name, sources[name])
        elif name in SHOWN:
            export_shown(name, sources[name])
        print("BUILT", name)


if __name__ == "__main__":
    main()
