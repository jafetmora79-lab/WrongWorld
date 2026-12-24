"""Turns the Meshy giant into game regions. Deterministic.

    pip install numpy mapbox_earcut
    python3 -I godot/assets/prep_giant.py

The source is one fused, sealed mesh. It is sliced along flat planes at the
joints, and every piece is closed with stone where it was sliced, so no piece is
ever hollow however far it turns.
Game coordinates: metres, head toward +z, his right toward +x, ground at y = 0.

Per vertex: TEXCOORD_0 = stone texture, COLOR_0 = (no moss here, crevice,
moss thickness, cursed amount).
"""
import json
import pathlib
import struct

import mapbox_earcut
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCE = ROOT / "source_assets" / "meshy_stone_giant.glb"
OUT = ROOT / "godot" / "assets" / "giant"
LENGTH = 150.0

# Joints in the source model's own coordinates (x, z), his right side.  Head is at -z.
SHOULDER = np.array([-0.33, -0.43])
ELBOW = np.array([-0.43, -0.25])
WRIST = np.array([-0.555, -0.01])
HIP_Z = 0.17
ANKLE = 61.0          # metres down the body (game -z) where a foot begins
NECK_Z = -0.50


def read_glb(path):
    d = path.read_bytes()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    binary = d[20 + n + 8:]

    def get(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        t = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a["componentType"]]
        w = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        off = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(binary, t, a["count"] * w, off).reshape(-1, w)

    p = j["meshes"][0]["primitives"][0]
    base = j["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    image = j["images"][j["textures"][base]["source"]]
    view = j["bufferViews"][image["bufferView"]]
    start = view.get("byteOffset", 0)
    picture = binary[start:start + view["byteLength"]]
    return (get(p["attributes"]["POSITION"]).astype(float), get(p["attributes"]["NORMAL"]).astype(float),
            get(p["attributes"]["TEXCOORD_0"]).astype(float), get(p["indices"]).reshape(-1, 3).astype(int), picture)


def value_noise(p, scale, seed):
    q = p * scale
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)

    def h(dx, dy, dz):
        n = (i[:, 0] + dx) * 374761393 + (i[:, 1] + dy) * 668265263 + (i[:, 2] + dz) * 1274126177 + seed * 1013
        n = (n ^ (n >> 13)) * 1103515245
        return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0

    x = lambda a, b: a + (b - a) * f[:, 0]
    y = lambda a, b: a + (b - a) * f[:, 1]
    return (y(x(h(0, 0, 0), h(1, 0, 0)), x(h(0, 1, 0), h(1, 1, 0))) * (1 - f[:, 2])
            + y(x(h(0, 0, 1), h(1, 0, 1)), x(h(0, 1, 1), h(1, 1, 1))) * f[:, 2])


def classify(c, scale=None):
    """Which region each triangle belongs to, from its centre in source coordinates.
    The line through the armpit runs on through the inside of the forearm. Given the
    scale, what it cut off there goes with the arm; without, it is left on his body,
    as it was when the oldest saves were made."""
    x, z = c[:, 0], c[:, 2]
    region = np.full(len(c), "torso", dtype=object)
    region[z < NECK_Z] = "head"
    region[(z < -0.36) & (np.abs(x) < 0.2)] = "head"  # the beard lies on the chest
    region[(z > HIP_Z) & (np.abs(x) < 0.36)] = "leg"
    for sign, side in ((1.0, "r"), (-1.0, "l")):
        s = np.stack([x * sign, z], -1)
        upper = ELBOW - SHOULDER
        fore = WRIST - ELBOW
        hand_dir = fore / np.linalg.norm(fore)
        # the arm is whatever lies outward of the line through the armpit
        outer = (s[:, 0] < SHOULDER[0] + 0.02 + (s[:, 1] - SHOULDER[1]) * -0.28) & (z > NECK_Z - 0.02) & (z < 0.4)
        if scale is not None:
            below = (s - ELBOW) @ (upper / np.linalg.norm(upper)) > 0
            # between hip and forearm there is open air: this line runs through it
            outer |= below & (z < 0.4) & (np.abs(x) * scale > 19.5 + (18 + z * scale) * 0.25)
        region[outer] = "upperarm_" + side
        region[outer & ((s - ELBOW) @ (upper / np.linalg.norm(upper)) > 0)] = "forearm_" + side
        region[outer & ((s - WRIST) @ hand_dir > 0)] = "hand_" + side
    for name, side in (("leg_r", x < 0), ("leg_l", x >= 0)):
        region[(region == "leg") & side] = name
    return region


class Settle:
    """Lays him down. The source is a standing figure tipped over, so his head and
    shoulders hang in the air while his legs are buried. Every point is moved
    straight down (or up) by an amount that varies smoothly over the ground, so
    his back, head, arms and heels all rest on the earth. Cuts stay flat."""

    STEP = 1.0

    def __init__(self, game, arm):
        self.z = np.arange(game[:, 2].min() - 1, game[:, 2].max() + 2, self.STEP)
        self.body = self._profile(game[~arm], -2.5)
        self.arm = self._profile(game[arm], -1.2)

    def _profile(self, p, rest_at):
        band = 2.5
        low = np.array([np.percentile(p[near, 1], 3) if (near := np.abs(p[:, 2] - z) < band).sum() > 20 else np.nan
                        for z in self.z])
        have = ~np.isnan(low)
        low = np.interp(self.z, self.z[have], low[have])
        kernel = np.exp(-0.5 * (np.arange(-18, 19) / 6.0) ** 2)
        low = np.convolve(np.pad(low, 18, mode="edge"), kernel / kernel.sum(), "valid")
        return low - rest_at

    def drop(self, x, z):
        w = np.clip((np.abs(x) - 18.0) / 10.0, 0, 1)
        w = w * w * (3 - 2 * w)
        return np.interp(z, self.z, self.body) * (1 - w) + np.interp(z, self.z, self.arm) * w

    def points(self, p):
        out = p.copy()
        out[:, 1] -= self.drop(p[:, 0], p[:, 2])
        return out

    def normals(self, p, n):
        e = 0.5
        gx = (self.drop(p[:, 0] + e, p[:, 2]) - self.drop(p[:, 0] - e, p[:, 2])) / (2 * e)
        gz = (self.drop(p[:, 0], p[:, 2] + e) - self.drop(p[:, 0], p[:, 2] - e)) / (2 * e)
        out = np.stack([n[:, 0] + n[:, 1] * gx, n[:, 1], n[:, 2] + n[:, 1] * gz], -1)
        return out / (np.linalg.norm(out, axis=1, keepdims=True) + 1e-9)


def cut_planes(ankle_z):
    """Every border between regions, as (nx, nz, d): points where nx*x + nz*z = d."""
    planes = [(1, 0, v) for v in (-0.36, -0.2, 0.0, 0.2, 0.36)]
    planes += [(0, 1, v) for v in (NECK_Z - 0.02, NECK_Z, -0.36, HIP_Z, 0.4, ankle_z)]
    upper = ELBOW - SHOULDER
    fore = WRIST - ELBOW
    for sign in (1.0, -1.0):
        planes.append((sign, 0.28, SHOULDER[0] + 0.02 + SHOULDER[1] * 0.28))
        for joint, along in ((ELBOW, upper), (WRIST, fore)):
            n = along / np.linalg.norm(along)
            planes.append((sign * n[0], n[1], joint @ n))
    return planes


def slice_mesh(pos, normal, uv, tri, planes):
    """Splits every triangle that crosses a plane, so borders between regions are
    straight. Returns the new mesh and, per vertex, the source point it came from."""
    pos, normal, uv = list(pos), list(normal), list(uv)
    _, weld = np.unique(np.round(np.array(pos), 5), axis=0, return_inverse=True)
    point = weld.reshape(-1).tolist()      # which welded point each vertex is
    origin = list(point)                   # which source point it stands for
    points = max(point) + 1
    for nx, nz, d in planes:
        p = np.array(pos)
        dist = p[:, 0] * nx + p[:, 2] * nz - d
        dist[np.abs(dist) < 6e-4] = 0.0
        crossing = (dist[tri].min(1) < 0) & (dist[tri].max(1) > 0)
        out = [tri[~crossing]]
        made, on_edge, new = {}, {}, []

        def between(a, b):
            nonlocal points
            if point[a] > point[b]:
                a, b = b, a
            if (a, b) not in made:
                edge = (point[a], point[b])
                if edge not in on_edge:
                    on_edge[edge] = points
                    points += 1
                f = dist[a] / (dist[a] - dist[b])
                made[(a, b)] = len(pos)
                pos.append(pos[a] + (pos[b] - pos[a]) * f)
                normal.append(normal[a] + (normal[b] - normal[a]) * f)
                uv.append(uv[a] + (uv[b] - uv[a]) * f)
                point.append(on_edge[edge])
                origin.append(origin[a] if f < 0.5 else origin[b])
            return made[(a, b)]

        for t in tri[crossing]:
            sides = ([], [])
            for k in range(3):
                a, b = int(t[k]), int(t[(k + 1) % 3])
                if dist[a] >= 0:
                    sides[0].append(a)
                if dist[a] <= 0:
                    sides[1].append(a)
                if dist[a] * dist[b] < 0:
                    m = between(a, b)
                    sides[0].append(m)
                    sides[1].append(m)
            for poly in sides:
                new += [[poly[0], poly[i], poly[i + 1]] for i in range(1, len(poly) - 1)]
        out.append(np.array(new, int).reshape(-1, 3))
        tri = np.concatenate(out)
    return (np.array(pos), np.array(normal), np.array(uv), tri, np.array(point), np.array(origin))


def join_islands(region, t):
    """A scrap a cut left on the wrong side of a joint goes back to its neighbour."""
    for _ in range(3):
        sides = {}
        for f, (a, b, c) in enumerate(t.tolist()):
            for e in ((a, b), (b, c), (c, a)):
                sides.setdefault((min(e), max(e)), []).append(f)
        parent = list(range(len(t)))

        def find(i):
            while parent[i] != i:
                parent[i] = parent[parent[i]]
                i = parent[i]
            return i

        borders = []
        for faces in sides.values():
            first = {}
            for f in faces:
                if region[f] in first:
                    parent[find(f)] = find(first[region[f]])
                else:
                    borders += [(other, f) for other in first.values()]
                    first[region[f]] = f
        roots = np.array([find(i) for i in range(len(t))])
        size = np.bincount(roots, minlength=len(t))
        biggest = {}
        for i in np.unique(roots):
            if size[i] > size[biggest.get(region[i], i)] or region[i] not in biggest:
                biggest[region[i]] = i
        touching = {}
        for a, b in borders:
            for x, y in ((a, b), (b, a)):
                if roots[x] != biggest[region[x]]:
                    touching.setdefault(roots[x], {}).setdefault(region[y], 0)
                    touching[roots[x]][region[y]] += 1
        if not touching:
            break
        for root, near in touching.items():
            region[roots == root] = max(near, key=near.get)
    return region


def loops_of(tri_point):
    """The rims of the open edges, each walked the way its closing face must wind."""
    edges = np.concatenate([tri_point[:, [0, 1]], tri_point[:, [1, 2]], tri_point[:, [2, 0]]])
    count = {}
    for e in map(tuple, edges.tolist()):
        count[e] = count.get(e, 0) + 1
    after = {}
    for (a, b), n in count.items():
        for _ in range(n - count.get((b, a), 0)):
            after.setdefault(b, []).append(a)
    loops = []
    while after:
        start = next(iter(after))
        path, at = [start], start
        while at in after:
            nxt = after[at].pop()
            if not after[at]:
                del after[at]
            at = nxt
            if at in path:  # a closed ring: keep it, carry on with the rest
                k = path.index(at)
                loops.append(path[k:])
                del path[k + 1:]
                if k == 0 and at not in after:
                    break
            else:
                path.append(at)
    return [l for l in loops if len(l) >= 3]


def regions_at(points, ankle_z, scale=None):
    """The region any point inside him belongs to."""
    region = classify(points, scale)
    # the feet are cut from the legs: they stay as they lie while a leg rolls
    for side in ("r", "l"):
        region[(region == "leg_" + side) & (points[:, 2] > ankle_z)] = "foot_" + side
    return region


def stone_ends(welded, t, planes, ankle_z, scale):
    """The flat faces that close every cut. Each is the true cross-section of the
    sealed source on that plane, so the pieces on both sides get the same shape.
    Returns corners (n, 3, 3), the piece each belongs to and its outward normal."""
    corners, owner, facing = [], [], []
    centre = welded[t].mean(1)
    for nx, nz, d in planes:
        dist = welded[:, 0] * nx + welded[:, 2] * nz - d
        on = np.abs(dist) < 2.5e-3
        side = t[centre[:, 0] * nx + centre[:, 2] * nz - d > 0]
        rims = [l for l in loops_of(side) if on[l].all()]
        for p, faces, _ in closing_faces(rims, welded):
            flat = slice_mesh(p, np.zeros_like(p), p[:, :2], faces, planes)
            tris = flat[0][flat[3]]
            axis = np.array([nx, 0.0, nz]) / np.hypot(nx, nz)
            mid = tris.mean(1)
            behind, ahead = (regions_at(mid + axis * way, ankle_z, scale) for way in (-2e-4, 2e-4))
            cross = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]) @ axis
            forward = np.where((cross > 0)[:, None, None], tris, tris[:, ::-1])
            for i in np.nonzero((behind != ahead) & (np.abs(cross) > 1e-10))[0]:
                corners += [forward[i], forward[i][::-1]]
                owner += [behind[i], ahead[i]]
                facing += [axis, -axis]
    return np.array(corners), np.array(owner, dtype=object), np.array(facing)


def closing_faces(loops, where):
    """Triangles filling the rims, as (points, faces, outward normal) per patch."""
    rims = []
    for loop in loops:
        p = where[loop]
        area = np.cross(p - p.mean(0), np.roll(p, -1, 0) - p.mean(0)).sum(0)
        size = np.linalg.norm(area)
        if size > 1e-9:
            out = area / size
            rims.append((size, out, out @ p.mean(0), loop))
    rims.sort(key=lambda r: -r[0])
    patches = []
    for size, out, depth, loop in rims:
        u = np.cross(out, [0.0, 1.0, 0.0] if abs(out[1]) < 0.9 else [1.0, 0.0, 0.0])
        u /= np.linalg.norm(u)
        v = np.cross(out, u)
        flat = np.stack([where[loop] @ u, where[loop] @ v], -1)
        # a rim lying inside a bigger one on the same cut, winding the other way, is a hole in it
        for patch in patches:
            if out @ patch["out"] < -0.99 and abs((where[loop] @ patch["out"]).mean() - patch["depth"]) < 1e-3:
                edge = patch["flat"][0]
                q = np.stack([where[loop] @ patch["u"], where[loop] @ patch["v"]], -1)
                x, y = q[0]
                e = np.roll(edge, -1, 0)
                cross = (edge[:, 1] > y) != (e[:, 1] > y)
                xs = edge[:, 0] + (y - edge[:, 1]) / np.where(e[:, 1] == edge[:, 1], 1, e[:, 1] - edge[:, 1]) * (e[:, 0] - edge[:, 0])
                if (cross & (xs > x)).sum() % 2 == 1:
                    patch["loop"] += loop
                    patch["flat"].append(q)
                    break
        else:
            patches.append({"out": out, "depth": depth, "u": u, "v": v, "loop": list(loop), "flat": [flat]})
    result = []
    for patch in patches:
        flat = np.concatenate(patch["flat"])
        ends = np.cumsum([len(f) for f in patch["flat"]]).astype(np.uint32)
        faces = mapbox_earcut.triangulate_float64(flat, ends).astype(int).reshape(-1, 3)
        if len(faces) == 0:
            continue
        p = where[patch["loop"]]
        facing = np.cross(p[faces[:, 1]] - p[faces[:, 0]], p[faces[:, 2]] - p[faces[:, 0]]) @ patch["out"]
        faces[facing < 0] = faces[facing < 0][:, ::-1]
        result.append((p, faces, patch["out"]))
    return result


def write_glb(path, name, attrs, faces):
    views, accessors, mapping, blobs, offset = [], [], {}, [], 0
    for key, data in list(attrs.items()) + [("indices", faces.reshape(-1))]:
        if key == "indices":
            raw, ctype, kind, target = data.astype("<u4").tobytes(), 5125, "SCALAR", 34963
        else:
            raw, ctype, target = data.astype("<f4").tobytes(), 5126, 34962
            kind = {2: "VEC2", 3: "VEC3", 4: "VEC4"}[data.shape[1]]
        views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(raw), "target": target})
        acc = {"bufferView": len(views) - 1, "componentType": ctype, "count": int(len(data)), "type": kind}
        if key == "POSITION":
            acc["min"], acc["max"] = data.min(0).tolist(), data.max(0).tolist()
        accessors.append(acc)
        if key != "indices":
            mapping[key] = len(accessors) - 1
        blobs.append(raw)
        offset += len(raw)
    doc = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
           "meshes": [{"name": name, "primitives": [{"attributes": mapping, "indices": len(accessors) - 1}]}],
           "buffers": [{"byteLength": offset}], "bufferViews": views, "accessors": accessors}
    text = json.dumps(doc).encode()
    text += b" " * (-len(text) % 4)
    body = b"".join(blobs)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(body))
                     + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(body), b"BIN\0") + body)


def main():
    pos, normal, uv, tri, picture = read_glb(SOURCE)
    (OUT / "stone.jpg").write_bytes(picture)
    scale = LENGTH / (pos[:, 2].max() - pos[:, 2].min())
    source = (pos, tri)
    planes = cut_planes(ANKLE / scale)
    pos, normal, uv, tri, weld, origin = slice_mesh(pos, normal, uv, tri, planes)
    first = np.zeros(weld.max() + 1, int)
    first[weld] = np.arange(len(weld))
    welded = pos[first]

    centres = pos[tri].mean(1)
    region = regions_at(centres, ANKLE / scale, scale)
    # the joints and the way he lies are measured on the first cut, so nothing else moves
    first_cut = join_islands(regions_at(centres, ANKLE / scale), weld[tri])
    ends, end_region, end_facing = stone_ends(welded, weld[tri], planes, ANKLE / scale, scale)
    # scraps cut off on the wrong side of a joint (with their ends) rejoin their neighbour
    _, both = np.unique(np.round(np.concatenate([welded[weld[tri]], ends]).reshape(-1, 3), 5), axis=0, return_inverse=True)
    joined = join_islands(np.concatenate([region, end_region]), both.reshape(-1, 3))
    region, end_region = joined[:len(tri)], joined[len(tri):]
    # whatever a corner between two cuts still leaves open is filled as well
    for name in sorted(set(region)):
        for _ in range(3):
            have = np.concatenate([welded[weld[tri[region == name]]], ends[end_region == name]]).reshape(-1, 3)
            at, ids = np.unique(np.round(have, 5), axis=0, return_inverse=True)
            fills = closing_faces(loops_of(ids.reshape(-1, 3)), at)
            if not fills:
                break
            for rim, faces, out in fills:
                extra = rim[faces]
                ends = np.concatenate([ends, extra])
                end_region = np.concatenate([end_region, np.full(len(extra), name, dtype=object)])
                end_facing = np.concatenate([end_facing, np.tile(out, (len(extra), 1))])

    def to_game(p):
        return np.stack([-p[:, 0], p[:, 1], -p[:, 2]], -1) * scale

    # sink him until the right hand rests on the earth
    old = classify(source[0][source[1]].mean(1))
    hand_low = np.percentile(source[0][np.unique(source[1][old == "hand_r"]), 1], 7)
    lift = np.array([0.0, -hand_low * scale - 0.4, 0.0])

    # crevices: how far each vertex lies below its neighbours, smoothed
    wn = np.zeros_like(welded)
    np.add.at(wn, weld, normal)
    wn /= np.linalg.norm(wn, axis=1, keepdims=True) + 1e-9
    t = weld[tri]
    a = np.concatenate([t[:, 0], t[:, 1], t[:, 2], t[:, 1], t[:, 2], t[:, 0]])
    b = np.concatenate([t[:, 1], t[:, 2], t[:, 0], t[:, 0], t[:, 1], t[:, 2]])
    degree = np.bincount(a, minlength=len(welded))
    total = np.zeros_like(welded)
    np.add.at(total, a, welded[b])
    delta = total / np.maximum(degree, 1)[:, None] - welded
    edge = np.linalg.norm(welded[a] - welded[b], axis=1).mean()
    hollow = np.einsum("ij,ij->i", delta, wn) / edge
    for _ in range(5):
        s = np.zeros(len(welded))
        np.add.at(s, a, hollow[b])
        hollow = 0.4 * hollow + 0.6 * s / np.maximum(degree, 1)
    crevice = np.clip(hollow * 5.0 + 0.1, 0, 1)

    game = to_game(welded) + lift
    arm = np.zeros(len(welded), bool)
    arm[weld[tri[np.array([r.split("_")[0] in ("upperarm", "forearm", "hand") for r in first_cut])]]] = True
    settle = Settle(game, arm)
    upright = game
    game = settle.points(game)
    # thinner in the joints between stones, so the anatomy still reads under the coat
    thick = np.clip(0.14 + 0.3 * value_noise(game, 0.45, 51) - 0.3 * np.clip(crevice - 0.15, 0, 1), 0.07, 0.42)
    cursed = np.clip((value_noise(game, 0.14, 61) * 0.8 + crevice * 0.55 - 0.66) * 5.0, 0, 1)

    info = {"regions": {}, "scale": scale, "rings": {}}
    for side in ("r", "l"):
        # the ring of points two pieces share is the joint: its middle and the way it faces
        for joint, a, b in (("wrist", "forearm_", "hand_"), ("elbow", "upperarm_", "forearm_"),
                            ("hip", "torso", "leg_"), ("ankle", "leg_", "foot_")):
            first = a if a == "torso" else a + side
            ring = game[np.intersect1d(weld[tri[first_cut == first]], weld[tri[first_cut == b + side]])]
            middle = (ring.min(0) + ring.max(0)) / 2
            normal_ = np.linalg.svd(ring - ring.mean(0))[2][2]
            info["rings"][f"{joint}_{side}"] = {"centre": middle.round(3).tolist(), "normal": normal_.round(4).tolist(), "points": len(ring)}
    # Saves list moss point by point. These say which source point every saved
    # entry stood for, before and after the cuts, so old progress still loads.
    _, source_weld = np.unique(np.round(source[0], 5), axis=0, return_inverse=True)
    source_weld = source_weld.reshape(-1)
    feet = old.copy()
    for side in ("r", "l"):
        feet[(old == "leg_" + side) & (source[0][source[1]].mean(1)[:, 2] * scale > ANKLE)] = "foot_" + side
    kept = {"old": {}, "old_whole": {}}
    for key, regions in (("old", feet), ("old_whole", old)):
        for name in sorted(set(regions)):
            kept[key][name] = source_weld[np.unique(source[1][regions == name])]
    stone_at = source[1][:, 0][np.argsort(crevice[weld[source[1][:, 0]]])[len(source[1]) // 3]]
    stone_uv = uv[stone_at]
    for name in sorted(set(region)):
        faces = tri[region == name]
        used, local = np.unique(faces, return_inverse=True)
        faces = local.reshape(-1, 3)
        w = weld[used]
        p, n, q = game[w], settle.normals(upright[w], to_game(normal[used]) / scale), uv[used]
        colour = np.stack([np.zeros(len(used)), crevice[w], thick[w], cursed[w]], -1)
        came_from = origin[used]
        # close the cuts with bare stone; it never grows moss
        mine = end_region == name
        if mine.any():
            rows, index = np.unique(np.concatenate([ends[mine].reshape(-1, 3), np.repeat(end_facing[mine], 3, 0)], 1).round(6),
                                    axis=0, return_inverse=True)
            base, k = len(p), len(rows)
            flat = settle.points(to_game(rows[:, :3]) + lift)
            out = settle.normals(to_game(rows[:, :3]) + lift, to_game(rows[:, 3:]) / scale)
            p = np.concatenate([p, flat])
            n = np.concatenate([n, out])
            q = np.concatenate([q, np.tile(stone_uv, (k, 1))])
            colour = np.concatenate([colour, np.tile([1.0, 0.1, 0.0, 0.0], (k, 1))])
            came_from = np.concatenate([came_from, np.full(k, -1)])
            faces = np.concatenate([faces, base + index.reshape(-1, 3)])
        welded_here = np.unique(np.round(p, 3), axis=0, return_index=True, return_inverse=True)
        left = loops_of(welded_here[2].reshape(-1)[faces])
        gap = [np.linalg.norm(np.cross(p[welded_here[1][l]] - p[welded_here[1][l]].mean(0),
                                       np.roll(p[welded_here[1][l]], -1, 0) - p[welded_here[1][l]].mean(0)).sum(0)) / 2 for l in left]
        left = [round(float(g), 2) for g in sorted(gap, reverse=True)[:4]]
        # each point carries its source id, whatever order the engine keeps them in
        ids = np.where(came_from < 0, 0, came_from + 1)
        tag = np.stack([ids % 256, ids // 256], -1).astype(float)
        write_glb(OUT / f"{name}.glb", name, {"POSITION": p, "NORMAL": n, "TEXCOORD_0": q, "TEXCOORD_1": tag, "COLOR_0": colour}, faces)
        info["regions"][name] = {"verts": len(p), "tris": len(faces), "min": p.min(0).round(2).tolist(), "max": p.max(0).round(2).tolist()}
        print(f"{name:11s} {len(p):6d} verts {len(faces):6d} tris  y {p[:, 1].min():6.1f} {p[:, 1].max():6.1f}  largest gaps (m2) {left}")

    joints = {}
    for key, at in (("shoulder", SHOULDER), ("elbow", ELBOW), ("wrist", WRIST)):
        near = np.linalg.norm(welded[:, [0, 2]] - at, axis=1) < 0.05
        y = (welded[near, 1].min() + welded[near, 1].max()) / 2
        joints[key] = settle.points(to_game(np.array([[at[0], y, at[1]]])) + lift)[0].round(3).tolist()
    info["joints_right"] = joints
    info["edge"] = edge * scale
    (OUT / "giant.json").write_text(json.dumps(info, indent=1))
    points = {key: {name: ids.tolist() for name, ids in value.items()} for key, value in kept.items()}
    (OUT / "moss_points.json").write_text(json.dumps(points, separators=(",", ":")))
    print("joints", joints, "mean edge %.2f m" % info["edge"])


if __name__ == "__main__":
    main()
