"""The three scrapers, made here from scratch: a thin sprung blade in a brass
socket on a turned handle. Blender +Y is forward, and the grip is at the origin.

    uv run --no-project --python 3.13 --with bpy --with numpy python assets/make_scrapers.py
"""
import math
import pathlib

import bpy
import bmesh

import smooth

MODELS = pathlib.Path(__file__).resolve().parent / "items"

MATERIALS = {
    "Steel • spring": ("9aa6b0", 0.55, 0.36, 0), "Steel • honed": ("dfe7ea", 0.6, 0.24, 0),
    "Brass • socket": ("c2923f", 0.55, 0.40, 0), "Brass • polished": ("eac06a", 0.5, 0.34, 0),
    "Wood • walnut": ("8a5432", 0.0, 0.62, 0), "Wood • smoked oak": ("55382a", 0.0, 0.6, 0),
    "Leather • cord": ("d0a06a", 0.0, 0.8, 0), "Stone • slate": ("4a5a68", 0.1, 0.55, 0),
    "Crystal • rune": ("5fd8ff", 0.0, 0.2, 1.5),
}
# half width of the blade by how far forward it is; where it starts to be honed; its tip
HAND = {"wide": [(0.150, 0.030), (0.200, 0.042), (0.250, 0.066), (0.310, 0.110), (0.370, 0.156), (0.430, 0.192), (0.490, 0.214), (0.543, 0.222)],
        "drop": 0.122, "rows": 26}
WIDE = {"wide": [(0.125, 0.034), (0.150, 0.060), (0.172, 0.130), (0.186, 0.220), (0.200, 0.290), (0.225, 0.318), (0.300, 0.324), (0.444, 0.330)],
        "drop": 0.097, "rows": 30}
KINDS = {"scraper": (HAND, "Steel • spring", "Steel • honed", "Wood • walnut"),
         "wide_scraper": (WIDE, "Steel • spring", "Steel • honed", "Wood • walnut"),
         "runed_scraper": (WIDE, "Stone • slate", "Crystal • rune", "Wood • smoked oak")}


def linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def material(name):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    code, metal, rough, glow = MATERIALS[name]
    colour = [linear(int(code[k:k + 2], 16) / 255) for k in (0, 2, 4)] + [1]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = colour
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if glow:
        b.inputs["Emission Color"].default_value = colour
        b.inputs["Emission Strength"].default_value = glow
    return m


def piece(points, faces, name):
    mesh = bpy.data.meshes.new("part")
    mesh.from_pydata(points, [], faces)
    work = bmesh.new()
    work.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(work, faces=work.faces)
    work.to_mesh(mesh)
    work.free()
    mesh.materials.append(material(name))
    o = bpy.data.objects.new("part", mesh)
    bpy.context.collection.objects.link(o)
    return o


def loft(rings, name, closed=False):
    """Skin over rings of points; the ends are closed off unless it runs in a circle."""
    n = len(rings[0])
    points = [p for r in rings for p in r]
    count = len(rings)
    faces = [(i % count * n + k, i % count * n + (k + 1) % n, (i + 1) % count * n + (k + 1) % n, (i + 1) % count * n + k)
             for i in range(count if closed else count - 1) for k in range(n)]
    if not closed:
        faces += [tuple(range(n)), tuple(range((count - 1) * n, count * n))]
    return piece(points, faces, name)


def oval(y, z, across, up, sides=24, square=2.0):
    out = []
    for k in range(sides):
        a = math.tau * k / sides
        c, s = math.cos(a), math.sin(a)
        out.append((across * math.copysign(abs(c) ** (2 / square), c), y, z + up * math.copysign(abs(s) ** (2 / square), s)))
    return out


def smoothly(table, y):
    """A soft curve through a table of (y, value)."""
    if y <= table[0][0]:
        return table[0][1]
    for k in range(len(table) - 1):
        (a, u), (b, v) = table[k], table[k + 1]
        if y <= b:
            before, after = table[max(k - 1, 0)], table[min(k + 2, len(table) - 1)]
            m0 = (v - before[1]) / max(b - before[0], 1e-6) * (b - a)
            m1 = (after[1] - u) / max(after[0] - a, 1e-6) * (b - a)
            t = (y - a) / (b - a)
            return (2 * t**3 - 3 * t**2 + 1) * u + (t**3 - 2 * t**2 + t) * m0 + (3 * t**2 - 2 * t**3) * v + (t**3 - t**2) * m1
    return table[-1][1]


def tube(path, radius, name, sides=8, closed=False):
    from mathutils import Vector
    path = [Vector(p) for p in path]
    rings = []
    for k, p in enumerate(path):
        ahead = path[(k + 1) % len(path)] if closed or k + 1 < len(path) else p
        behind = path[k - 1] if closed or k else p
        way = (ahead - behind).normalized()
        side = way.cross(Vector((0.13, 0.2, 0.97))).normalized()
        up = side.cross(way)
        rings.append([tuple(p + (side * math.cos(math.tau * j / sides) + up * math.sin(math.tau * j / sides)) * radius) for j in range(sides)])
    return loft(rings, name, closed)


class Blade:
    def __init__(self, shape):
        self.shape = shape
        self.first, self.last = shape["wide"][0][0], shape["wide"][-1][0]

    def half(self, y):
        return smoothly(self.shape["wide"], y)

    def rise(self, x, y):
        """The middle of the steel: it leaves the socket level and springs down to the stone."""
        t = (y - self.first) / (self.last - self.first)
        return -self.shape["drop"] * (0.62 * t + 0.38 * t * t) - 0.010 * t * (x / max(self.half(y), 0.01)) ** 2

    def thick(self, y):
        t = (y - self.first) / (self.last - self.first)
        honed = self.last - y
        return min(0.0042 - 0.0018 * t, 0.0005 + 0.0019 * honed / 0.030)

    def build(self, steel, edge):
        rows, columns = self.shape["rows"], 14
        ys = [self.first + (self.last - 0.030 - self.first) * k / rows for k in range(rows + 1)]
        self.sheet(ys, columns, steel)
        self.sheet([self.last - 0.030, self.last - 0.015, self.last], columns, edge)

    def sheet(self, ys, columns, name):
        rings = []
        for y in ys:
            w, h = self.half(y), self.thick(y)
            top = [(w * (2 * k / columns - 1), y) for k in range(columns + 1)]
            rings.append([(x, y, self.rise(x, y) + h) for x, y in top] + [(x, y, self.rise(x, y) - h) for x, y in reversed(top)])
        loft(rings, name)

    def line(self, path, width, name):
        """A mark let into the top of the steel."""
        points, faces = [], []
        for k, (x, y) in enumerate(path):
            a, b = path[max(k - 1, 0)], path[min(k + 1, len(path) - 1)]
            long = math.hypot(b[0] - a[0], b[1] - a[1])
            nx, ny = -(b[1] - a[1]) / long * width / 2, (b[0] - a[0]) / long * width / 2
            for s in (1, -1):
                u, v = x + nx * s, y + ny * s
                points.append((u, v, self.rise(u, v) + self.thick(v) + 0.0012))
            for s in (1, -1):
                u, v = x + nx * s, y + ny * s
                points.append((u, v, self.rise(u, v) + self.thick(v) - 0.0015))
            if k:
                i = 4 * k
                faces += [(i - 4, i - 3, i + 1, i), (i - 4, i, i + 2, i - 2), (i - 3, i - 1, i + 3, i + 1)]
        faces += [(0, 1, 3, 2), (len(points) - 4, len(points) - 3, len(points) - 1, len(points) - 2)]
        piece(points, faces, name)


def handle(wood):
    turned = [(-0.170, 0.006), (-0.169, 0.017), (-0.164, 0.025), (-0.153, 0.031), (-0.135, 0.0345), (-0.110, 0.0345), (-0.080, 0.0315),
              (-0.045, 0.0285), (-0.010, 0.0285), (0.025, 0.0305), (0.055, 0.0310), (0.080, 0.0285), (0.098, 0.0245)]
    loft([oval(y, 0, r, r * 0.88) for y, r in turned], wood)
    # a cord bound round the neck, and a loop to hang it by
    for turn in range(5):
        y = 0.040 + turn * 0.0085
        r = smoothly(turned, y)
        tube([(math.cos(a) * r, y + 0.0085 * a / math.tau, math.sin(a) * r * 0.88) for a in [math.tau * k / 24 for k in range(25)]], 0.0042, "Leather • cord", 6)
    tube([(math.sin(a) * 0.017, -0.190 - math.cos(a) * 0.027, 0.004 * math.sin(a)) for a in [math.tau * k / 20 for k in range(20)]], 0.0036, "Leather • cord", 6, True)
    loft([oval(y, 0, r, r * 0.88) for y, r in [(-0.150, 0.0325), (-0.149, 0.0350), (-0.142, 0.0362), (-0.135, 0.0365), (-0.134, 0.0345)]], "Brass • polished")


def socket(blade, wide):
    """From round on the wood to flat on the steel."""
    start, end = 0.086, 0.196 if not wide else 0.176
    rings = []
    for k in range(13):
        t = k / 12
        ease = t * t * (3 - 2 * t)
        y = start + (end - start) * t
        flat = 0.046 if not wide else 0.066
        z = blade.rise(0, max(y, blade.first)) * ease
        rings.append(oval(y, z, 0.0305 + (flat - 0.0305) * ease, 0.0268 + (0.0072 - 0.0268) * ease ** 0.8, 24, 2 + 1.6 * ease))
    loft(rings, "Brass • socket")
    loft([oval(y, 0, r, r * 0.88) for y, r in [(0.082, 0.029), (0.083, 0.0325), (0.087, 0.0340), (0.092, 0.0340), (0.096, 0.0325), (0.097, 0.029)]], "Brass • polished")
    y = end - 0.018
    for x in (-0.026, 0.026) if not wide else (-0.042, 0.0, 0.042):
        z = blade.rise(x, y) + 0.0088
        loft([[(x + math.cos(math.tau * j / 12) * r, y + math.sin(math.tau * j / 12) * r, z + h) for j in range(12)]
              for r, h in [(0.0066, -0.003), (0.0062, 0.0008), (0.0044, 0.0026), (0.0016, 0.0034)]], "Brass • polished")


def make(kind):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    shape, steel, edge, wood = KINDS[kind]
    blade = Blade(shape)
    blade.build(steel, edge)
    handle(wood)
    socket(blade, shape is WIDE)
    if kind == "scraper":         # the maker's mark: a leaf
        for side in (-1, 1):
            blade.line([(side * 0.017 * math.sin(math.pi * k / 10), 0.350 + 0.062 * k / 10) for k in range(11)], 0.0034, "Brass • polished")
        blade.line([(0, 0.336), (0, 0.396)], 0.0030, "Brass • polished")
    else:                         # its back is rolled over so that a hand can lean on it
        back = [(x, y) for x, y in ((blade.half(y) - 0.004, y) for y in [0.176 + 0.004 * k for k in range(9)])]
        for side in (-1, 1):
            tube([(side * x, y, blade.rise(x, y)) for x, y in back], 0.0068, "Brass • socket", 10)
        if kind == "wide_scraper":
            for off in (0.0, 0.010):
                blade.line([(x / 20 * 0.255, 0.372 + off) for x in range(-20, 21)], 0.0030, "Brass • polished")
    if kind == "runed_scraper":
        runes = [[[(0, 0), (0, 1)], [(0, 1), (0.5, 0.7), (0, 0.45)]], [[(0, 0), (0.25, 1), (0.5, 0)], [(0.1, 0.4), (0.4, 0.4)]],
                 [[(0.25, 0), (0.25, 1)], [(0, 0.7), (0.25, 1), (0.5, 0.7)]], [[(0, 0), (0.5, 0.5), (0, 1)], [(0.5, 0), (0, 0.5), (0.5, 1)]],
                 [[(0, 0), (0, 1)], [(0.5, 0), (0.5, 1)], [(0, 0.6), (0.5, 0.4)]]]
        for n, rune in enumerate(runes):
            for stroke in rune:
                blade.line([(-0.232 + n * 0.108 + u * 0.060, 0.268 + v * 0.082) for u, v in stroke], 0.0072, "Crystal • rune")
    parts = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = parts[0]
    obj.name = kind
    smooth.finish(obj)
    bpy.ops.export_scene.gltf(filepath=str(MODELS / f"{kind}.glb"), use_selection=True, export_yup=True)
    print("BUILT", kind, len(obj.data.polygons), [round(v, 3) for v in obj.dimensions])


if __name__ == "__main__":
    for kind in KINDS:
        make(kind)
