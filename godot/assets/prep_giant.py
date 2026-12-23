"""Turns the Meshy giant into game regions. Deterministic.

    pip install numpy
    python3 -I godot/assets/prep_giant.py

The source is one fused mesh, so it is cut at the joints and the cuts are capped.
Game coordinates: metres, head toward +z, his right toward +x, ground at y = 0.

Per vertex: TEXCOORD_0 = stone texture, COLOR_0 = (no moss here, crevice,
moss thickness, cursed amount).
"""
import json
import pathlib
import struct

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


def classify(c):
    """Which region each triangle belongs to, from its centre in source coordinates."""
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
        region[outer] = "upperarm_" + side
        region[outer & ((s - ELBOW) @ (upper / np.linalg.norm(upper)) > 0)] = "forearm_" + side
        region[outer & ((s - WRIST) @ hand_dir > 0)] = "hand_" + side
    for name, side in (("leg_r", x < 0), ("leg_l", x >= 0)):
        region[(region == "leg") & side] = name
    return region


def cap(tri_weld, positions):
    """Fans that close the holes a cut leaves."""
    edges = np.concatenate([tri_weld[:, [0, 1]], tri_weld[:, [1, 2]], tri_weld[:, [2, 0]]])
    have = set(map(tuple, edges.tolist()))
    after = {}
    for a, b in edges.tolist():
        if (b, a) not in have:
            after.setdefault(b, []).append(a)  # walk the rim the other way round
    loops = []
    while after:
        start = next(iter(after))
        loop, at = [start], start
        while at in after:
            nxt = after[at].pop()
            if not after[at]:
                del after[at]
            at = nxt
            if at == start:
                break
            loop.append(at)
        if len(loop) >= 3:
            loops.append(loop)
    return loops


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
    _, first, weld = np.unique(np.round(pos, 5), axis=0, return_index=True, return_inverse=True)
    weld = weld.reshape(-1)
    welded = pos[first]

    scale = LENGTH / (pos[:, 2].max() - pos[:, 2].min())
    centres = pos[tri].mean(1)
    region = classify(centres)
    # the feet are cut from the legs: they stay as they lie while a leg rolls
    legs = {}
    for side in ("r", "l"):
        leg = region == "leg_" + side
        legs[side] = np.unique(tri[leg])
        region[leg & (centres[:, 2] * scale > ANKLE)] = "foot_" + side

    def to_game(p):
        return np.stack([-p[:, 0], p[:, 1], -p[:, 2]], -1) * scale

    # sink him until the right hand rests on the earth
    hand_low = np.percentile(pos[np.unique(tri[region == "hand_r"]), 1], 7)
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
    # thinner in the joints between stones, so the anatomy still reads under the coat
    thick = np.clip(0.14 + 0.3 * value_noise(game, 0.45, 51) - 0.3 * np.clip(crevice - 0.15, 0, 1), 0.07, 0.42)
    cursed = np.clip((value_noise(game, 0.14, 61) * 0.8 + crevice * 0.55 - 0.66) * 5.0, 0, 1)

    info = {"regions": {}, "scale": scale, "rings": {}, "from_whole_leg": {}}
    for side in ("r", "l"):
        # which points of the old whole leg each piece kept, so old saves still load
        for piece in ("leg_", "foot_"):
            used = np.unique(tri[region == piece + side])
            info["from_whole_leg"][piece + side] = np.searchsorted(legs[side], used).tolist()
        # the ring of points two pieces share is the joint: its middle and the way it faces
        for joint, a, b in (("wrist", "forearm_", "hand_"), ("elbow", "upperarm_", "forearm_"),
                            ("hip", "torso", "leg_"), ("ankle", "leg_", "foot_")):
            first = a if a == "torso" else a + side
            ring = game[np.intersect1d(weld[tri[region == first]], weld[tri[region == b + side]])]
            middle = (ring.min(0) + ring.max(0)) / 2
            normal_ = np.linalg.svd(ring - ring.mean(0))[2][2]
            info["rings"][f"{joint}_{side}"] = {"centre": middle.round(3).tolist(), "normal": normal_.round(4).tolist(), "points": len(ring)}
    for name in sorted(set(region)):
        faces = tri[region == name]
        used, local = np.unique(faces, return_inverse=True)
        faces = local.reshape(-1, 3)
        w = weld[used]
        p, n, q = game[w], to_game(normal[used]) / scale, uv[used]
        colour = np.stack([np.zeros(len(used)), crevice[w], thick[w], cursed[w]], -1)
        # close the cut faces; they never grow moss
        for loop in (cap(w[faces], p) if name in ("hand_r", "forearm_r") else []):
            ring = game[loop]
            middle = ring.mean(0)
            out = np.cross(ring - middle, np.roll(ring, -1, 0) - middle).sum(0)
            out /= np.linalg.norm(out) + 1e-9
            base = len(p)
            p = np.concatenate([p, ring, middle[None]])
            n = np.concatenate([n, np.tile(out, (len(ring) + 1, 1))])
            q = np.concatenate([q, np.tile(uv[used][0], (len(ring) + 1, 1))])
            colour = np.concatenate([colour, np.tile([1.0, 0.6, 0.2, 0.0], (len(ring) + 1, 1))])
            k = len(ring)
            faces = np.concatenate([faces, [[base + i, base + (i + 1) % k, base + k] for i in range(k)]])
        write_glb(OUT / f"{name}.glb", name, {"POSITION": p, "NORMAL": n, "TEXCOORD_0": q, "COLOR_0": colour}, faces)
        info["regions"][name] = {"verts": len(p), "tris": len(faces), "min": p.min(0).round(2).tolist(), "max": p.max(0).round(2).tolist()}
        print(f"{name:11s} {len(p):6d} verts {len(faces):6d} tris  y {p[:, 1].min():6.1f} {p[:, 1].max():6.1f}")

    joints = {}
    for key, at in (("shoulder", SHOULDER), ("elbow", ELBOW), ("wrist", WRIST)):
        near = np.linalg.norm(welded[:, [0, 2]] - at, axis=1) < 0.05
        y = (welded[near, 1].min() + welded[near, 1].max()) / 2
        joints[key] = (to_game(np.array([[at[0], y, at[1]]])) + lift)[0].round(3).tolist()
    info["joints_right"] = joints
    info["edge"] = edge * scale
    (OUT / "giant.json").write_text(json.dumps(info, indent=1))
    print("joints", joints, "mean edge %.2f m" % info["edge"])


if __name__ == "__main__":
    main()
