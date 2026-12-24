"""Clay, cloth and paint for the people of the valley, on top of Blender.

Everything is modelled where it stands in the game: x to their left, y up, z to
the front, metres. Soft things (faces, hair, hands, boots) are blended out of
simple shapes and thinned by Blender; cloth is lofted; then one picture is
painted for the whole body, with shadows baked by Cycles. make_people.py says
who they are.
"""
import math

import bpy
import bmesh  # comes with bpy, so after it
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

TAU = math.tau
X, Y, Z = np.eye(3)


def v3(*a):
    return np.array(a, float)


def unit(a):
    a = np.asarray(a, float)
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


def step(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bell(x, wide):
    return np.exp(-(np.asarray(x) / wide) ** 2)


# ---------- colour ----------

def col(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def mix(a, b, t):
    t = np.asarray(t, float)
    return a + (b - a) * (t[..., None] if t.ndim else t)


def _hash(i):
    return np.modf(np.abs(np.sin(i @ v3(127.1, 311.7, 74.7)) * 43758.5453))[0]


def noise(p):
    i = np.floor(p)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = 0
    for c in range(8):
        o = v3(c & 1, c >> 1 & 1, c >> 2 & 1)
        out = out + np.prod(np.where(o > 0, f, 1 - f), axis=-1) * _hash(i + o)
    return out


# ---------- clay ----------

def ell(c, r, turn=None):
    c, r = np.asarray(c, float), np.asarray(r, float)

    def f(p):
        q = p - c
        if turn is not None:
            q = q @ turn
        a = np.linalg.norm(q / r, axis=-1)
        b = np.linalg.norm(q / (r * r), axis=-1)
        return a * (a - 1) / np.maximum(b, 1e-6)
    return f


def lock(path, radii, flat=1.0, out=None):
    """A strand: thick and thin along a path, flattened toward `out` (a point it lies around, or a direction list)."""
    path = np.asarray(path, float)
    n = len(path)
    radii = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(radii)), radii)
    if flat != 1.0:
        ways = unit(path - np.asarray(out, float)) if np.ndim(out) == 1 else unit(out)

    def f(p):
        best = np.full(len(p), 9.0)
        for i in range(n - 1):
            a, b = path[i], path[i + 1]
            ab = b - a
            t = np.clip((p - a) @ ab / max(ab @ ab, 1e-12), 0, 1)
            q = p - (a + t[:, None] * ab)
            r = radii[i] + (radii[i + 1] - radii[i]) * t
            if flat != 1.0:
                w = unit(ways[i] + ways[i + 1])
                along = q @ w
                k = np.sqrt(np.maximum((q * q).sum(-1) - along ** 2, 0) + (along / flat) ** 2)
                d = (k - r) * (flat * 0.5 + 0.5)
            else:
                d = np.linalg.norm(q, axis=-1) - r
            best = np.minimum(best, d)
        return best
    return f


def rbox(c, half, r, turn=None):
    c, half = np.asarray(c, float), np.asarray(half, float)

    def f(p):
        q = p - c
        if turn is not None:
            q = q @ turn
        q = np.abs(q) - half + r
        return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
    return f


def join(k, *fs):
    def f(p):
        d = fs[0](p)
        for g in fs[1:]:
            e = g(p)
            h = np.maximum(k - np.abs(d - e), 0) / k if k > 0 else 0
            d = np.minimum(d, e) - h * h * k * 0.25
        return d
    return f


def cut(k, a, *bs):
    def f(p):
        d = a(p)
        for b in bs:
            e = -b(p)
            h = np.maximum(k - np.abs(d - e), 0) / k
            d = np.maximum(d, e) + h * h * k * 0.25
        return d
    return f


def curve(points, n=9):
    """Catmull-Rom through the points."""
    p = np.asarray(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    m = len(p) - 3
    for t in np.linspace(0, m, n):
        i = min(int(t), m - 1)
        u = t - i
        a, b, c, d = p[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
    return np.array(out)


def turned(x=0, y=0, z=0):
    a, b, c = np.radians([x, y, z])
    rx = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    ry = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    rz = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return ry @ rx @ rz


def nets(f, lo, hi, h):
    """The skin of a clay shape."""
    axes = [np.arange(a, b + h, h) for a, b in zip(lo, hi)]
    n = [len(a) for a in axes]
    g = np.stack(np.meshgrid(*axes, indexing="ij"), -1).reshape(-1, 3)
    d = np.concatenate([f(part) for part in np.array_split(g, max(1, len(g) // 150000))]).reshape(n)
    s = d < 0
    count = np.zeros([k - 1 for k in n])
    at = np.zeros([k - 1 for k in n] + [3])
    idx = np.stack(np.meshgrid(*[np.arange(k - 1) for k in n], indexing="ij"), -1)
    corner = lambda a, o: a[o[0]:n[0] - 1 + o[0], o[1]:n[1] - 1 + o[1], o[2]:n[2] - 1 + o[2]]
    for ax in range(3):
        for c in range(4):
            o = [0, 0, 0]
            o[(ax + 1) % 3], o[(ax + 2) % 3] = c & 1, c >> 1
            e = list(o)
            e[ax] = 1
            da, db = corner(d, o), corner(d, e)
            hit = (da < 0) != (db < 0)
            t = np.where(hit, da / np.where(hit, da - db, 1), 0)
            q = idx + np.array(o, float)
            q[..., ax] += t
            at += q * hit[..., None]
            count += hit
    live = count > 0
    ids = -np.ones(live.shape, int)
    ids[live] = np.arange(live.sum())
    verts = at[live] / count[live][:, None] * h + np.asarray(lo)
    faces = []
    for ax in range(3):
        b, c = (ax + 1) % 3, (ax + 2) % 3
        sl = [slice(1, -1)] * 3
        sl[ax] = slice(0, -1)
        up = list(sl)
        up[ax] = slice(1, None)
        s0, s1 = s[tuple(sl)], s[tuple(up)]
        for flip in (False, True):
            where = np.argwhere((s0 & ~s1) if not flip else (~s0 & s1)) + np.array([0 if k == ax else 1 for k in range(3)])
            if len(where) == 0:
                continue
            eb, ec = np.eye(3, dtype=int)[b], np.eye(3, dtype=int)[c]
            q = np.stack([ids[tuple((where - o).T)] for o in (eb * 0, eb, eb + ec, ec)], 1)
            faces.append(q if not flip else q[:, ::-1])
    faces = np.vstack(faces)
    for _ in range(2):                                    # settle onto the true surface
        e = h * 0.2
        grad = np.stack([f(verts + ax * e) - f(verts - ax * e) for ax in (X, Y, Z)], -1)
        verts = verts - unit(grad) * np.clip(f(verts), -h, h)[:, None]
    return verts, faces


# ---------- Blender ----------

def to_blender(p):
    p = np.asarray(p)
    return np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1)


def from_blender(p):
    return np.stack([p[:, 0], p[:, 2], -p[:, 1]], 1)


def new_mesh(v, f, name="m"):
    m = bpy.data.meshes.new(name)
    m.from_pydata(to_blender(v).tolist(), [], [list(map(int, q)) for q in f])
    m.update()
    return m


def new_object(mesh, name="o"):
    o = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(o)
    return o


def thin(v, f, target):
    """Blender's decimate, down to about `target` triangles."""
    tris = sum(len(q) - 2 for q in f)
    o = new_object(new_mesh(v, f))
    if tris > target:
        mod = o.modifiers.new("d", "DECIMATE")
        mod.ratio = target / tris
    got = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    out = np.array([p.co[:] for p in got.vertices])
    faces = [list(p.vertices) for p in got.polygons]
    bpy.data.objects.remove(o)
    return from_blender(out), faces


def clay(f, lo, hi, h, target):
    return thin(*nets(f, lo, hi, h), target)


def block(size, at, turn=None, bevel=0.006):
    """A box with softened edges."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for p in bm.verts:
        p.co = [p.co[0] * size[0], p.co[1] * size[1], p.co[2] * size[2]]
    if bevel:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=1, affect="EDGES", profile=0.5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.verts.index_update()
    v = np.array([p.co[:] for p in bm.verts])
    f = [[p.index for p in q.verts] for q in bm.faces]
    bm.free()
    return v @ (turn if turn is not None else np.eye(3)).T + np.asarray(at, float), f


def merge(*pieces):
    vs, fs, n = [], [], 0
    for v, f in pieces:
        vs.append(v)
        fs += [[i + n for i in q] for q in f]
        n += len(v)
    return np.vstack(vs), fs


# ---------- cloth ----------

def grid_faces(rows, sides, closed=True, flip=False):
    f = []
    for r in range(rows - 1):
        for s in range(sides if closed else sides - 1):
            t = (s + 1) % sides
            q = [r * sides + s, r * sides + t, (r + 1) * sides + t, (r + 1) * sides + s]
            f.append(q[::-1] if flip else q)
    return f


class Loft:
    """A shape round the body. Rows are [y, half width, half depth, x, z]; `box` squares it off; `fold(a, y)` widens it."""

    def __init__(self, rows, box=2.2, fold=None):
        self.rows = np.array([list(r) + [0] * (5 - len(r)) for r in rows], float)
        order = np.argsort(self.rows[:, 0])
        self.rows = self.rows[order]
        self.box, self.fold = box, fold

    def row(self, y):
        """Smooth between the rows, never overshooting."""
        k, r = self.rows[:, 0], self.rows[:, 1:]
        y = np.clip(np.asarray(y, float), k[0], k[-1])
        i = np.clip(np.searchsorted(k, y, side="right") - 1, 0, len(k) - 2)
        dk = np.maximum(np.diff(k), 1e-6)[:, None]
        s = np.diff(r, axis=0) / dk
        m = np.vstack([s[:1], np.where(s[1:] * s[:-1] > 0, 2 * s[1:] * s[:-1] / np.where(s[1:] + s[:-1] == 0, 1, s[1:] + s[:-1]), 0), s[-1:]])
        t = ((y - k[i]) / dk[i, 0])[..., None]
        w = dk[i]
        return (2 * t ** 3 - 3 * t ** 2 + 1) * r[i] + (t ** 3 - 2 * t ** 2 + t) * w * m[i] + (-2 * t ** 3 + 3 * t ** 2) * r[i + 1] + (t ** 3 - t ** 2) * w * m[i + 1]

    def at(self, a, y, out=0.0):
        a, y = np.broadcast_arrays(np.asarray(a, float), np.asarray(y, float))
        r = self.row(y)
        s, c = np.sin(a), np.cos(a)
        e = 2 / self.box
        k = 1.0 if self.fold is None else self.fold(a, y)
        k = np.asarray(k) * np.ones_like(a)
        x = np.sign(s) * np.abs(s) ** e * (r[..., 0] * k + out)
        z = np.sign(c) * np.abs(c) ** e * (r[..., 1] * k + out)
        return np.stack([x + r[..., 2], y * np.ones_like(a), z + r[..., 3]], -1)

    def mesh(self, ys, sides=28, top=True, bottom=True, tuck=0.0):
        """ys from the bottom up. `tuck` turns the hem under, so cloth looks thick."""
        a = np.arange(sides) * TAU / sides
        rings = [self.at(a, y) for y in ys]
        if tuck:
            y = ys[0]
            rings = [self.at(a, y + 0.03, -tuck * 1.6), self.at(a, y + 0.002, -tuck)] + rings
        v = np.vstack(rings)
        f = grid_faces(len(rings), sides)
        if top:
            f.append(list(range(len(v) - sides, len(v))))
        if bottom and not tuck:
            f.append(list(range(sides))[::-1])
        return v, f

    def panel(self, left, right, y0, y1, out, thick, nu=8, nv=8, lift=None):
        """A piece of cloth lying on this one, between two angles, from y0 up to y1 (numbers or functions)."""
        u, t = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv))
        fun = lambda g, k: g(k) if callable(g) else np.full_like(k, g)
        lo, hi = fun(y0, u), fun(y1, u)
        y = lo + (hi - lo) * t
        a = fun(left, t) + (fun(right, t) - fun(left, t)) * u
        more = lift(u, t) if lift else 0
        return slab(self.at(a, y, out + thick + more), self.at(a, y, out + more))

    def strap(self, points, wide, thick, out=0.0, n=10):
        """A band laid along [angle, y] points."""
        q = curve([[a, y, 0] for a, y in points], n)
        mid = self.at(q[:, 0], q[:, 1], out)
        up = self.at(q[:, 0], q[:, 1], out + 0.02)
        return band(mid, unit(up - mid), wide, thick)

    def belt(self, y, tall, thick, out=0.0, sides=28):
        a = np.arange(sides) * TAU / sides
        rings = [self.at(a, y - tall / 2, out - 0.004), self.at(a, y - tall / 2, out + thick * 0.7), self.at(a, y - tall / 2 + tall * 0.16, out + thick), self.at(a, y + tall / 2 - tall * 0.16, out + thick), self.at(a, y + tall / 2, out + thick * 0.7), self.at(a, y + tall / 2, out - 0.004)]
        return np.vstack(rings), grid_faces(6, sides)


def slab(outer, inner):
    """Two sheets of points and the edge between them. Outer faces out when u runs left and v up."""
    nv, nu = outer.shape[:2]
    v = np.vstack([outer.reshape(-1, 3), inner.reshape(-1, 3)])
    k = nu * nv
    f = grid_faces(nv, nu, closed=False)
    f += [[i + k for i in q[::-1]] for q in f]
    rim = list(range(nu)) + [r * nu + nu - 1 for r in range(1, nv)] + [(nv - 1) * nu + c for c in range(nu - 2, -1, -1)] + [r * nu for r in range(nv - 2, 0, -1)]
    for i, a in enumerate(rim):
        b = rim[(i + 1) % len(rim)]
        f.append([b, a, a + k, b + k])
    return v, f


def frame(path, out=None):
    way = unit(np.gradient(path, axis=0))
    out = np.asarray(out if out is not None else [0, 0, 1], float) * np.ones_like(path)
    side = unit(np.cross(way, out))
    return way, side, unit(np.cross(side, way))


def band(path, out, wide, thick):
    """A strap: rounded a little on top."""
    way, side, up = frame(path, out)
    w = np.broadcast_to(np.asarray(wide, float), len(path))[:, None] / 2
    cols = [side * w * -1, side * w * -0.95 + up * thick * 0.75, side * w * -0.6 + up * thick, side * w * 0.6 + up * thick, side * w * 0.95 + up * thick * 0.75, side * w]
    n = len(path)
    v = np.stack([path + c for c in cols], 1).reshape(-1, 3)
    f = [q[::-1] for q in grid_faces(n, 6, closed=True)]
    return v, fix(v, f + [list(range(6)), list(range(6 * n - 6, 6 * n))[::-1]])


def sweep(path, rx, rz=None, sides=8, out=None, box=2.0, sharp_tip=False):
    """A tube along a path; `rx` across and `rz` toward `out` may change on the way."""
    path = np.asarray(path, float)
    n = len(path)
    fit = lambda r: np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(r)), r) if np.ndim(r) else np.full(n, float(r))
    rx = fit(rx)
    rz = rx if rz is None else fit(rz)
    _, side, up = frame(path, out)
    a = np.arange(sides) * TAU / sides
    s, c = np.sin(a), np.cos(a)
    e = 2 / box
    s, c = np.sign(s) * np.abs(s) ** e, np.sign(c) * np.abs(c) ** e
    v = np.concatenate([path[i] + side[i] * (s * rx[i])[:, None] + up[i] * (c * rz[i])[:, None] for i in range(n)])
    return v, fix(v, grid_faces(n, sides) + [list(range(sides))[::-1], list(range(len(v) - sides, len(v)))])


def fix(v, f):
    """Faces outward."""
    bm = bmesh.new()
    ps = [bm.verts.new(p) for p in v]
    keep = []
    for q in f:
        try:
            bm.faces.new([ps[i] for i in q])
        except ValueError:
            pass
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.verts.index_update()
    keep = [[p.index for p in q.verts] for q in bm.faces]
    bm.free()
    return keep


# ---------- a person ----------

class Part:
    def __init__(self, geo, paint, hold, fine=1.0, angle=50, ao=1.0, twin=False, name="", form=None, clean=False, drop=None):
        self.drop = drop                                  # (middle, way it faces) -> True for what no pose ever shows
        self.form, self.clean = form, clean               # the clay it was cut from, for true smooth shading; clean: no mottling
        self.v, self.f = geo
        self.paint, self.hold, self.fine, self.angle, self.ao, self.twin, self.name = paint, hold, fine, angle, ao, twin, name


def flat_mesh(parts):
    vs, fs, owner, n = [], [], [], 0
    for i, p in enumerate(parts):
        vs.append(p.v)
        for q in p.f:
            fs.append([k + n for k in q])
            owner.append(i)
        n += len(p.v)
    return np.vstack(vs), fs, np.array(owner)


def lay_out(parts, margin):
    """One flat plan for all the parts; finer ones get more of it."""
    big = []
    for i, p in enumerate(parts):
        q = Part((p.v * p.fine + v3(i * 6.0, 0, 0), p.f), None, None)
        big.append(q)
    v, f, _ = flat_mesh(big)
    o = new_object(new_mesh(v, f))
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(72), island_margin=0.0, area_weight=0.3, correct_aspect=False, scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=margin, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    layer = o.data.uv_layers.active.data
    uv = np.array([l.uv[:] for l in layer])
    bpy.data.objects.remove(o)
    return uv


def curvature(v, f):
    """How much each corner stands out, about -1..1."""
    normal = np.zeros_like(v)
    edges = set()
    for q in f:
        p = v[q]
        n = np.cross(p[1] - p[0], p[2] - p[0]) + (np.cross(p[2] - p[0], p[3] - p[0]) if len(q) == 4 else 0)
        for i, a in enumerate(q):
            normal[a] += n
            b = q[(i + 1) % len(q)]
            edges.add((min(a, b), max(a, b)))
    normal = unit(normal)
    e = np.array(list(edges))
    way = unit(v[e[:, 1]] - v[e[:, 0]])
    s, c = np.zeros(len(v)), np.zeros(len(v))
    np.add.at(s, e[:, 0], -(way * normal[e[:, 0]]).sum(-1))
    np.add.at(s, e[:, 1], (way * normal[e[:, 1]]).sum(-1))
    np.add.at(c, e[:, 0], 1)
    np.add.at(c, e[:, 1], 1)
    s = s / np.maximum(c, 1)
    broad = s.copy()                                      # only what stands out from its surroundings
    for _ in range(6):
        t = np.zeros(len(v))
        np.add.at(t, e[:, 0], broad[e[:, 1]])
        np.add.at(t, e[:, 1], broad[e[:, 0]])
        broad = 0.5 * broad + 0.5 * t / np.maximum(c, 1)
    return s - broad


class Person:
    def __init__(self, name, bones):
        self.name, self.bones, self.parts = name, bones, []
        self.big, self.down = 1.0, 0.0                    # the head, made bigger and set lower at the end
        self.reach, self.ground, self.over, self.near = 0.22, True, 2, 0.07   # how far shadows look, a floor under it, painted how much finer

    def settled(self, p):
        """Where a place ends up: the head grows about the chin and sinks between the shoulders."""
        p = np.asarray(p, float)
        q = (p - v3(0, 1.43, 0)) * self.big + v3(0, 1.43 - self.down, 0)
        return p + (q - p) * step(1.355, 1.455, p[..., 1:2])

    def hollow(self):
        """Leaves out what is never seen: skin under cloth, skull under hair."""
        v, f, owner = flat_mesh(self.parts + [Part((p.v * v3(-1, 1, 1), [q[::-1] for q in p.f]), None, None) for p in self.parts if p.twin])
        tree = BVHTree.FromPolygons([Vector(p) for p in v], f)
        k = np.arange(26) + 0.5                           # ways out, evenly over the half round
        up, turn = k / 26, k * 2.39996
        ways = np.stack([np.sqrt(1 - up * up) * np.cos(turn), up, np.sqrt(1 - up * up) * np.sin(turn)], 1)
        n, gone = 0, 0
        for p in self.parts:
            keep = []
            near = 0.04 if p.name in ("head", "hair", "tail", "beard", "locks") else self.near
            for q in p.f:
                c = p.v[q]
                w = unit(np.cross(c[1] - c[0], c[2] - c[0]) + (np.cross(c[2] - c[0], c[3] - c[0]) if len(q) == 4 else 0))
                a = unit(np.cross(w, X if abs(w[0]) < 0.8 else Y))
                m = np.stack([a, w, np.cross(a, w)])
                seen = p.name in ("eye", "lid", "mouth", "boot", "cuff")
                mid = c.mean(0)
                if p.drop and p.drop(mid, w):
                    continue
                spots = [mid] + ([c[i] * 0.93 + mid * 0.07 for i in range(len(q))] + [(c[i] + c[i - 1]) * 0.46 + mid * 0.08 for i in range(len(q))] if len(q) < 6 else [])
                for spot in spots:
                    if seen:
                        break
                    o = Vector(spot + w * 0.0012)
                    seen = any(tree.ray_cast(o, Vector(d), near)[0] is None for d in ways @ m)
                if seen:
                    keep.append(q)
            gone += len(p.f) - len(keep)
            used = np.unique([i for q in keep for i in q]).astype(int)
            back = -np.ones(len(p.v), int)
            back[used] = np.arange(len(used))
            p.v, p.f = p.v[used], [[int(back[i]) for i in q] for q in keep]
        self.parts = [p for p in self.parts if p.f]
        return gone

    def add(self, geo, paint, hold, **more):
        """`paint` is a colour or a function of (place, facing); `hold` says which bones carry a place. twin=True mirrors it."""
        self.parts.append(Part(geo, paint, hold, **more))
        return geo

    def finish(self, out, size=1024, samples=24):
        self.hollow()
        parts = self.parts
        v, f, owner = flat_mesh(parts)
        uv = lay_out(parts, 0.004)
        small, size = size, size * self.over              # painted at twice the size, for clean edges
        # the picture: which part, place, facing and curve sit under every dot
        mesh = new_mesh(self.settled(v), f, self.name)
        for q, o in zip(mesh.polygons, owner):
            q.use_smooth = True
        self._sharpen(mesh, f, owner)
        layer = mesh.uv_layers.new(name="uv")
        layer.data.foreach_set("uv", uv.ravel())
        bend = np.concatenate([curvature(p.v, p.f) for p in parts])
        mesh.calc_loop_triangles()
        tri = np.array([t.loops[:] for t in mesh.loop_triangles])
        tri_v = np.array([t.vertices[:] for t in mesh.loop_triangles])
        tri_p = owner[np.array([t.polygon_index for t in mesh.loop_triangles])]
        normal = from_blender(np.array([n.vector[:] for n in mesh.corner_normals]))
        who = -np.ones((size, size), int)
        place, facing, curve_ = np.zeros((size, size, 3)), np.zeros((size, size, 3)), np.zeros((size, size))
        for t in range(len(tri)):
            p = uv[tri[t]] * size - 0.5
            lo = np.maximum(np.floor(p.min(0)).astype(int) - 1, 0)
            hi = np.minimum(np.ceil(p.max(0)).astype(int) + 2, size)
            if (hi <= lo).any():
                continue
            gx, gy = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1]))
            d = (p[1, 1] - p[2, 1]) * (p[0, 0] - p[2, 0]) + (p[2, 0] - p[1, 0]) * (p[0, 1] - p[2, 1])
            if abs(d) < 1e-9:
                continue
            a = ((p[1, 1] - p[2, 1]) * (gx - p[2, 0]) + (p[2, 0] - p[1, 0]) * (gy - p[2, 1])) / d
            b = ((p[2, 1] - p[0, 1]) * (gx - p[2, 0]) + (p[0, 0] - p[2, 0]) * (gy - p[2, 1])) / d
            w = np.stack([a, b, 1 - a - b], -1)
            slack = 0.75 / max(math.sqrt(abs(d)), 1.0)
            inside = (w > -slack).all(-1)
            strict = (w >= -1e-6).all(-1)
            take = inside & (strict | (who[gy, gx] < 0))
            if not take.any():
                continue
            yy, xx, ww = gy[take], gx[take], np.clip(w[take], 0, 1)
            ww /= ww.sum(-1, keepdims=True)
            who[yy, xx] = tri_p[t]
            place[yy, xx] = ww @ v[tri_v[t]]
            facing[yy, xx] = ww @ normal[tri[t]]
            curve_[yy, xx] = ww @ bend[tri_v[t]]
        shade = self._shadows(mesh, small, samples).repeat(self.over, 0).repeat(self.over, 1)
        pic = np.zeros((size, size, 3))
        for i, p in enumerate(parts):
            here = who == i
            if not here.any():
                continue
            at, n = place[here], unit(facing[here])
            c = p.paint(at, n) if callable(p.paint) else np.tile(p.paint, (len(at), 1))
            pic[here] = finish_paint(c, at, n, curve_[here], 1 - (1 - shade[here]) * p.ao, p.clean)
        done = who >= 0
        for _ in range(12):                              # let the colour run past the seams
            grown, seen = np.zeros_like(pic), np.zeros((size, size))
            for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
                m = np.roll(done, (dy, dx), (0, 1))
                grown += np.roll(pic, (dy, dx), (0, 1)) * m[..., None]
                seen += m
            new = ~done & (seen > 0)
            pic[new] = grown[new] / seen[new][:, None]
            done |= new
        pic[~done] = pic[done].mean(0)
        if self.over == 2:
            pic = (pic[::2, ::2] + pic[1::2, ::2] + pic[::2, 1::2] + pic[1::2, 1::2]) / 4
        self._export(out, parts, uv, pic, small)
        used = (who >= 0).mean()
        return used

    def _sharpen(self, mesh, f, owner):
        angles = np.array([math.radians(p.angle) for p in self.parts])
        polys = mesh.polygons
        by_edge = {}
        for q in polys:
            for k in q.edge_keys:
                by_edge.setdefault(k, []).append(q.index)
        mesh.update()
        sharp = np.zeros(len(mesh.edges), bool)
        for e in mesh.edges:
            two = by_edge.get(e.key, [])
            if len(two) == 2:
                sharp[e.index] = polys[two[0]].normal.angle(polys[two[1]].normal, 0) > angles[owner[two[0]]]
        attr = mesh.attributes.get("sharp_edge") or mesh.attributes.new("sharp_edge", "BOOLEAN", "EDGE")
        attr.data.foreach_set("value", sharp)
        mesh.update()
        if any(p.form for p in self.parts):               # shade these as the clay was, not as the triangles are
            n = np.array([q.vector[:] for q in mesh.corner_normals])
            of = np.repeat(owner, [len(q) for q in f])
            corner = np.array([i for q in f for i in q])
            start = 0
            for i, p in enumerate(self.parts):
                if p.form:
                    side = v3(-1, 1, 1) if getattr(p, "mirrored", False) else v3(1, 1, 1)
                    at, e = p.v * side, 0.002
                    g = unit(np.stack([p.form(at + ax * e) - p.form(at - ax * e) for ax in (X, Y, Z)], -1)) * side
                    n[of == i] = to_blender(g)[corner[of == i] - start]
                start += len(p.v)
            mesh.normals_split_custom_set(n.tolist())

    def _shadows(self, mesh, size, samples):
        o = new_object(mesh.copy(), "bake")
        others = []
        for p in self.parts:
            if p.twin:
                others.append(new_object(new_mesh(self.settled(p.v * v3(-1, 1, 1)), [q[::-1] for q in p.f])))
        ground = None if not self.ground else new_object(new_mesh(np.array([[-2, 0, -2], [-2, 0, 2], [2, 0, 2], [2, 0, -2]], float), [[0, 1, 2, 3]]))
        img = bpy.data.images.new("ao", size, size, float_buffer=True)
        mat = bpy.data.materials.new("ao")
        mat.use_nodes = True
        node = mat.node_tree.nodes.new("ShaderNodeTexImage")
        node.image = img
        mat.node_tree.nodes.active = node
        o.data.materials.clear()
        o.data.materials.append(mat)
        scene = bpy.context.scene
        scene.render.engine = "CYCLES"
        scene.cycles.device = "CPU"
        scene.cycles.samples = samples
        if scene.world is None:
            scene.world = bpy.data.worlds.new("w")
        scene.world.light_settings.distance = self.reach
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.bake(type="AO", margin=2, use_clear=True)
        px = np.empty(size * size * 4, np.float32)
        img.pixels.foreach_get(px)
        for q in others + [o] + ([ground] if ground else []):
            bpy.data.objects.remove(q)
        a = px.reshape(size, size, 4)[..., 0]
        return a * 0.5 + (np.roll(a, 1, 0) + np.roll(a, -1, 0) + np.roll(a, 1, 1) + np.roll(a, -1, 1)) * 0.125

    def _export(self, out, parts, uv, pic, size):
        # twins share the paint of the side they mirror
        whole, uvs, n = [], [], 0
        for p in parts:
            k = sum(len(q) for q in p.f)
            whole.append(p)
            uvs.append(uv[n:n + k])
            if p.twin:
                q = Part((p.v * v3(-1, 1, 1), [list(reversed(t)) for t in p.f]), p.paint, p.hold, angle=p.angle, form=p.form)
                q.mirrored = True
                back, m = [], 0
                for t in p.f:
                    back.append(uv[n + m:n + m + len(t)][::-1])
                    m += len(t)
                whole.append(q)
                uvs.append(np.vstack(back))
            n += k
        v, f, owner = flat_mesh(whole)
        mesh = new_mesh(self.settled(v), f, self.name)
        for q in mesh.polygons:
            q.use_smooth = True
        keep, self.parts = self.parts, whole
        self._sharpen(mesh, f, owner)
        self.parts = keep
        mesh.uv_layers.new(name="uv").data.foreach_set("uv", np.vstack(uvs).ravel())
        o = new_object(mesh, self.name)
        for b in self.bones:
            o.vertex_groups.new(name=b[0])
        n = 0
        for p in whole:
            for i, at in enumerate(p.v):
                for bone, w in p.hold(at).items():
                    if w > 0.001:
                        o.vertex_groups[bone].add([n + i], w, "REPLACE")
            n += len(p.v)
        arm = bpy.data.armatures.new("bones")
        rig = new_object(arm, "Rig")
        bpy.context.view_layer.objects.active = rig
        bpy.ops.object.mode_set(mode="EDIT")
        for name, above, at in self.bones:
            b = arm.edit_bones.new(name)
            b.head = to_blender(self.settled(np.array([at])))[0]
            b.tail = b.head + type(b.head)((0, 0, 0.05))       # all upright: no turn of their own in the game
            b.roll = 0
            if above:
                b.parent = arm.edit_bones[above]
        bpy.ops.object.mode_set(mode="OBJECT")
        o.parent = rig
        o.modifiers.new("rig", "ARMATURE").object = rig
        # the paint
        img = bpy.data.images.new(self.name, size, size)
        img.pixels.foreach_set(np.dstack([np.clip(pic, 0, 1), np.ones((size, size))]).astype(np.float32).ravel())
        img.filepath_raw = str(out / f"{self.name}.png")
        img.file_format = "PNG"
        img.save()
        bpy.ops.object.select_all(action="DESELECT")
        rig.select_set(True)
        o.select_set(True)
        bpy.ops.export_scene.gltf(filepath=str(out / f"{self.name}.glb"), use_selection=True, export_yup=True, export_skins=True, export_animations=False, export_materials="NONE", export_apply=False)
        self.tris = sum(len(q) - 2 for q in f)
        self.verts = len(v)
        self.table = {}
        for p in whole:
            self.table[p.name] = self.table.get(p.name, 0) + sum(len(q) - 2 for q in p.f)


def finish_paint(c, at, n, bend, shade, clean=False):
    """What a brush would do to every surface alike: mottling, lit edges, warm shadows, lighter toward the top."""
    c = np.clip(c, 0, 1)
    if clean:
        return np.clip(mix(c * v3(0.72, 0.58, 0.56), c, step(0.0, 0.85, shade)), 0, 1)
    blot = noise(at * 23) * 0.6 + noise(at * 61 + 5) * 0.4 - 0.5
    c = c * (1 + blot * 0.07)[:, None]
    c = mix(c, np.clip(c * 1.22 + 0.04, 0, 1), np.clip(bend * 3.0 - 0.10, 0, 1) * 0.7)
    c = c * (1 - np.clip(-bend * 3.0, 0, 1) * 0.30)[:, None]
    c = c * (0.93 + 0.09 * n[:, 1])[:, None]
    dark = c * np.array([0.40, 0.33, 0.40])
    c = mix(dark, c, step(0.05, 0.92, shade))
    return np.clip(c, 0, 1)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
