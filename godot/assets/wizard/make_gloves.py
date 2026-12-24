"""The gardening gloves the player wears: grown from the bare hands of arms.glb, so they bend
exactly as the hands do, but a thing of their own: thick leather, raised seams, a strap and a
flared cuff that goes over the sleeve.

    python make_gloves.py        (needs bpy and numpy)

UV: how far round to the palm (-1 back, 1 palm), how near a fingertip. UV2: metres along the
hand or round the cuff, and what it is (0 leather, 1 cuff, 2 strap, 3 buckle)."""
import bpy, numpy as np, pathlib, math
HERE = pathlib.Path(__file__).parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(HERE / "arms.glb"))
rig = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
src = [o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups][0]
m = src.data
co = np.array([v.co for v in m.vertices])
names = [g.name for g in src.vertex_groups]
W = np.zeros((len(co), len(names)))
for v in m.vertices:
    for g in v.groups: W[v.index, g.group] = g.weight
red = np.zeros(len(co)); 
for l, c in zip(m.loops, m.color_attributes[0].data): red[l.vertex_index] = max(red[l.vertex_index], c.color[0])
skin_face = np.array([all(m.color_attributes[0].data[i].color[0] > 0.5 for i in p.loop_indices) for p in m.polygons])
faces = np.array([list(p.vertices) for p in m.polygons])
_, first, weld = np.unique(np.round(co, 5), axis=0, return_index=True, return_inverse=True)
weld = weld.reshape(-1); co = co[first]; W = W[first]; faces = weld[faces]
bone = lambda n: np.array(rig.data.bones["mixamorig:" + n].head_local)
tail = lambda n: np.array(rig.data.bones["mixamorig:" + n].tail_local)
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

V, F, U, U2, WW, C = [], [], [], [], [], []
def put(v, f, u, u2, w, c):
    n = sum(len(x) for x in V)
    V.append(v); F.extend((np.asarray(f) + n).tolist()); U.append(u); U2.append(u2); WW.append(w); C.append(c)

def normals(v, f):
    n = np.zeros_like(v); k = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for i in range(3): np.add.at(n, f[:, i], k)
    return unit(n)

def ring_mean(x, e, n):
    s = np.zeros((n,) + x.shape[1:]); d = np.zeros(n)
    for a, b in ((0, 1), (1, 0)): np.add.at(s, e[:, a], x[e[:, b]]); np.add.at(d, e[:, a], 1)
    return s / np.maximum(d, 1).reshape((-1,) + (1,) * (x.ndim - 1))

def edges(f):
    return np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), axis=1), axis=0)

def divide(v, f, w):
    e = edges(f); key = {tuple(x): i + len(v) for i, x in enumerate(e.tolist())}
    g = lambda a, b: key[(min(a, b), max(a, b))]
    out = []
    for a, b, c in f.tolist():
        x, y, z = g(a, b), g(b, c), g(c, a); out += [[a, x, z], [x, b, y], [z, y, c], [x, y, z]]
    return np.concatenate([v, v[e].mean(1)]), np.array(out), np.concatenate([w, w[e].mean(1)])

for side, sign in (("Left", 1), ("Right", -1)):
    elbow, wrist = bone(side + "ForeArm"), bone(side + "Hand")
    axis = unit(wrist - elbow)
    along = lambda p: (p - elbow) @ axis
    out = unit(bone(side + "HandMiddle1") - wrist)
    face = np.cross(out, bone(side + "HandIndex1") - bone(side + "HandPinky1")); face = unit(face)
    if -face[1] < 0: face = -face                       # the palm looks forward, which is -y here
    mine = skin_face & (co[faces][:, :, 0].mean(1) * sign > 0) & (along(co[faces].mean(1)) > 0.222)
    f = faces[mine]; use, f = np.unique(f, return_inverse=True); f = f.reshape(-1, 3)
    v, w = co[use].copy(), W[use].copy()
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 2] != f[:, 0])]
    print(side, "hand", len(v), len(f))
    v, f, w = divide(v, f, w)
    e = edges(f)
    raw = v.copy()
    for i in range(14):                                   # nails, knuckles and wrinkles do not show through leather
        v += 0.55 * (ring_mean(v, e, len(v)) - v); v -= 0.56 * (ring_mean(v, e, len(v)) - v) * (i % 2 == 0)
    n = normals(v, f)
    for i in range(6): n = unit(n * 0.4 + ring_mean(n, e, len(v)) * 0.6)
    lost = np.clip(((raw - v) * n).sum(1), 0, 0.006)
    for i in range(8): lost = ring_mean(lost, e, len(v))
    turn = n @ face
    for i in range(3): turn = turn * 0.5 + ring_mean(turn, e, len(v)) * 0.5
    tip = np.zeros(len(v))
    for name in ("Index", "Middle", "Ring", "Pinky", "Thumb"):
        a, b = bone(f"{side}Hand{name}3"), tail(f"{side}Hand{name}3")
        t = ((v - a) @ unit(b - a)) / np.linalg.norm(b - a)
        near = w[:, names.index(f"mixamorig:{side}Hand{name}3")]
        tip = np.maximum(tip, np.clip(t, 0, 1.6) * smooth(0.3, 0.8, near))
    s = along(v)
    piping = 0.0030 * np.exp(-(turn / 0.13) ** 2) * smooth(0.27, 0.30, s)
    pad = 0.0022 * smooth(0.30, 0.48, turn) + 0.0016 * smooth(0.42, 0.52, tip)
    v = v + n * (0.0062 + lost + piping + pad)[:, None]
    hollow = ((ring_mean(v, e, len(v)) - v) * normals(v, f)).sum(1)
    for i in range(4): hollow = ring_mean(hollow, e, len(v))
    shade = np.clip(1 - np.clip(hollow, 0, 1) * 520, 0.35, 1)
    put(v, f, np.stack([turn, tip], 1), np.stack([s, 0 * s], 1), w, shade)

    # ---- the cuff: over the wrist and out over the sleeve
    x = unit(np.cross(axis, [0, 0, 1.0])); y = np.cross(axis, x)
    near = np.unique(faces[co[faces][:, :, 0].mean(1) * sign > 0])
    p = np.concatenate([co[near], v]); sp = along(p)
    ring = lambda at: p[np.abs(sp - at) < 0.008]
    def middle_of(at):
        q = ring(at) - elbow; a, b = q @ x, q @ y
        return x * (a.min() + a.max()) / 2 + y * (b.min() + b.max()) / 2
    low, high = middle_of(0.165), middle_of(0.236)
    centre = lambda at: low + (high - low) * float(smooth(0.165, 0.232, at))
    def under(at, wide=0.012):                            # what it has to clear at this distance from the elbow
        q = p[np.abs(sp - at) < wide] - elbow - centre(at)
        a = np.arctan2(q @ y, q @ x); r = np.hypot(q @ x, q @ y)
        bins = np.zeros(48)
        for i in range(48):
            k = np.abs(np.angle(np.exp(1j * (a - i / 48 * 2 * np.pi)))) < 0.16
            bins[i] = r[k].max() if k.any() else 0
        for _ in range(6): bins = np.maximum(bins, 0) * 0.5 + 0.25 * (np.roll(bins, 1) + np.roll(bins, -1))
        return bins
    print(side, "radii", [(a, round(float(under(a).min()), 3), round(float(under(a).max()), 3)) for a in (0.13, 0.16, 0.19, 0.21, 0.23, 0.25)])
    hand_i, fore_i = names.index(f"mixamorig:{side}Hand"), names.index(f"mixamorig:{side}ForeArm")
    def sweep(rows, kind, close=True):                    # rows: (distance from the elbow, clearance, flare)
        vv, uu, u2, ww, cc = [], [], [], [], []
        run = 0.0; before = None
        for at, gap, flare, dark in rows:
            r = under(min(at, 0.245)) if flare is None else flare
            for i in range(49):
                a = i / 48 * 2 * np.pi
                q = elbow + axis * at + centre(at) + (x * math.cos(a) + y * math.sin(a)) * (r[i % 48] + gap)
                vv.append(q); uu.append([-1, 0]); u2.append([i / 48, kind]); cc.append(dark)
                k = np.zeros(len(names)); h = float(smooth(0.205, 0.262, at)); k[hand_i], k[fore_i] = h, 1 - h; ww.append(k)
            m_ = np.array(vv[-49:]).mean(0); run += 0 if before is None else np.linalg.norm(m_ - before); before = m_
        N = len(rows); ff = []
        for j in range(N - 1):
            for i in range(48):
                a, b, c, d = j * 49 + i, j * 49 + i + 1, (j + 1) * 49 + i + 1, (j + 1) * 49 + i
                ff += [[a, b, c], [a, c, d]]
        ff = np.array(ff); vv = np.array(vv)
        mid = vv[ff].mean(1); nn = np.cross(vv[ff[:, 1]] - vv[ff[:, 0]], vv[ff[:, 2]] - vv[ff[:, 0]])
        return vv, ff, np.array(uu, float), np.array(u2, float), np.array(ww), np.array(cc, float)
    tight = under(0.236); cuff = np.maximum(under(0.185), under(0.165)); cuff = cuff * 0.5 + cuff.max() * 0.5
    mix = lambda t: tight * (1 - t) + cuff * t
    wall = [(0.262, -0.002, tight, .5), (0.259, 0.0045, tight, .7), (0.250, 0.005, tight, .9), (0.236, 0.005, tight, .8), (0.226, 0.007, mix(0.16), 1), (0.212, 0.010, mix(0.42), 1), (0.197, 0.013, mix(0.72), 1),
            (0.180, 0.014, mix(0.97), 1), (0.163, 0.017, mix(1.0), 1), (0.150, 0.018, mix(1.0), 1), (0.1475, 0.0205, mix(1.0), 1), (0.142, 0.0215, mix(1.0), 1), (0.1365, 0.0205, mix(1.0), 1), (0.135, 0.019, mix(1.0), .8),   # a rolled hem
            (0.1375, 0.0155, mix(1.0), .5), (0.150, 0.0135, mix(1.0), .35), (0.180, 0.008, mix(0.97), .2)]
    part = sweep(wall, 1); part[2][:, 1] = np.repeat([a[0] for a in wall], 49); put(*part)
    strap = [(0.2495, 0.004, tight, .5), (0.2490, 0.0092, tight, .9), (0.2470, 0.0104, tight, 1), (0.2310, 0.0104, mix(0.04), 1), (0.2290, 0.0095, mix(0.06), .9), (0.2285, 0.004, mix(0.06), .5)]
    part = sweep(strap, 2); part[2][:, 1] = np.repeat([a[0] for a in strap], 49); put(*part)
    # ---- a square buckle on the back of the wrist
    way = -face - axis * (-face @ axis); way = unit(way); a0 = math.atan2(way @ y, way @ x)
    across = np.cross(axis, way); i0 = int(round(a0 / (2 * np.pi) * 48)) % 48
    middle = elbow + axis * 0.239 + centre(0.239) + way * (tight[i0] + 0.0125)
    def bar(a, b, r):
        d = unit(b - a); u = unit(np.cross(d, way)); vv, ff = [], []
        for q in (a, b):
            for i in range(8): t = i / 8 * 2 * np.pi; vv.append(q + (u * math.cos(t) + np.cross(d, u) * math.sin(t)) * r)
        for i in range(8): j = (i + 1) % 8; ff += [[i, j, 8 + j], [i, 8 + j, 8 + i]]
        for i in range(1, 7): ff += [[0, i + 1, i], [8, 8 + i, 9 + i]]
        k = np.zeros((16, len(names))); k[:, hand_i] = 0.55; k[:, fore_i] = 0.45
        put(np.array(vv), np.array(ff), np.zeros((16, 2)), np.tile([0.0, 3.0], (16, 1)), k, np.ones(16))
    h, l = 0.0145, 0.0125
    P = [middle + axis * h * i + across * l * j for i, j in ((1, 1), (1, -1), (-1, -1), (-1, 1))]
    for i in range(4): bar(P[i], P[(i + 1) % 4], 0.0022)
    bar(middle + across * l, middle - across * l * 1.05 + way * 0.0015, 0.0015)

V = np.concatenate(V); F = np.array(F); U = np.concatenate(U); U2 = np.concatenate(U2); WW = np.concatenate(WW); C = np.concatenate(C)
me = bpy.data.meshes.new("gloves"); me.from_pydata(V.tolist(), [], F.tolist()); me.validate()
import bmesh
idx = np.array([l.vertex_index for l in me.loops])
for name, data in (("UVMap", U), ("What", U2)):
    layer = me.uv_layers.new(name=name); layer.data.foreach_set("uv", data[idx].astype(np.float32).ravel())
col = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT"); col.data.foreach_set("color", np.stack([C, C, C, np.ones_like(C)], 1).astype(np.float32).ravel())
for p in me.polygons: p.use_smooth = True
ob = bpy.data.objects.new("Gloves", me); bpy.context.scene.collection.objects.link(ob)
bpy.context.view_layer.objects.active = ob; ob.select_set(True)
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT")
for i, n in enumerate(names):
    k = np.nonzero(WW[:, i] > 1e-4)[0]
    g = ob.vertex_groups.new(name=n)
    for j in k: g.add([int(j)], float(WW[j, i]), "REPLACE")
ob.parent = rig; mod = ob.modifiers.new("Armature", "ARMATURE"); mod.object = rig
bpy.data.objects.remove(src)
for o in list(bpy.data.objects):
    if o.type == "MESH" and o != ob: bpy.data.objects.remove(o)
for img in list(bpy.data.images): bpy.data.images.remove(img)
bpy.ops.export_scene.gltf(filepath=str(HERE / "gloves.glb"), export_format="GLB", export_animations=False, export_materials="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_normals=True)
print("MADE", len(V), len(F))
