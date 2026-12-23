"""Turns the Meshy turtle into game regions, the same way as prep_giant.py.

    pip install numpy mapbox_earcut pillow
    python3 -I godot/assets/prep_turtle.py

The model came with three tails. The two at the sides are cut away and closed
with stone, and the small one in the middle is drawn out into a proper tail.
Game coordinates: metres, head toward -z, his right toward +x, ground at y = 0.
"""
import io
import json
import pathlib
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import prep_giant as g

SOURCE = g.ROOT / "source_assets" / "meshy_stone_turtle.glb"
OUT = g.ROOT / "godot" / "assets" / "turtle"
SCALE = 80.0
SINK = 0.5                       # metres of him below the grass

# Borders in the source model's own coordinates (x, z); mirrored for his left. Head at +z.
FRONT = (0.666, 0.746, 0.472)    # beyond this line lies a front leg
FRONT_X = 0.235
BACK_X = 0.51                    # beyond this a back leg
BACK_Z = -0.19
NECK_Z = 0.49
HALF_Z = -0.15                   # front slope | back slope
SPARE = (0.68, -0.735, 0.742)    # beyond this a spare tail
SPARE_X = 0.17
TAIL_Z = -0.865                  # from here on the middle tail is drawn out
TAIL_LONGER, TAIL_WIDER = 3.0, 1.5


def classify(c):
    x, z = c[:, 0], c[:, 2]
    region = np.where(z > HALF_Z, "shell_b", "shell_f").astype(object)
    region[(z > NECK_Z) & (np.abs(x) < FRONT_X)] = "head"
    for sign, side in ((-1.0, "r"), (1.0, "l")):   # game x is the source's, mirrored
        s = x * sign
        region[(s * FRONT[0] + z * FRONT[1] > FRONT[2]) & (s > FRONT_X) & (z > 0.0)] = "leg_f" + side
        region[(s > BACK_X) & (z < BACK_Z) & (z > -0.62)] = "leg_b" + side
        region[(s * SPARE[0] + z * SPARE[1] > SPARE[2]) & (s > SPARE_X) & (z < -0.6)] = "gone_" + side
    return region


def cut_planes():
    planes = [(0, 1, v) for v in (NECK_Z, HALF_Z, BACK_Z, 0.0, -0.6, -0.62)]
    for sign in (1.0, -1.0):
        planes += [(sign, 0, FRONT_X), (sign, 0, BACK_X), (sign, 0, SPARE_X),
                   (sign * FRONT[0], FRONT[1], FRONT[2]), (sign * SPARE[0], SPARE[1], SPARE[2])]
    return planes


def draw_out_tail(pos, normal):
    m = (pos[:, 2] < TAIL_Z) & (np.abs(pos[:, 0]) < 0.16)
    f = np.clip((TAIL_Z - pos[m, 2]) / 0.03, 0, 1)
    wide = 1 + (TAIL_WIDER - 1) * f
    middle = -0.17
    pos[m, 0] *= wide
    pos[m, 1] = middle + (pos[m, 1] - middle) * wide
    pos[m, 2] = TAIL_Z - (TAIL_Z - pos[m, 2]) * TAIL_LONGER
    normal[m, 2] /= TAIL_LONGER
    normal[m] /= np.linalg.norm(normal[m], axis=1, keepdims=True)


def height_grid(p, faces, low, size):
    """The top of a shape over a one metre grid, sampled over its triangles."""
    top = np.full(size, -9.0)
    a, b, c = (p[faces[:, k]] for k in range(3))
    for u in np.linspace(0, 1, 9):
        for v in np.linspace(0, 1 - u, 9):
            q = a + (b - a) * u + (c - a) * v
            i = np.clip(np.floor(q[:, 0] - low[0]).astype(int), 0, size[0] - 1)
            j = np.clip(np.floor(q[:, 2] - low[1]).astype(int), 0, size[1] - 1)
            np.maximum.at(top, (i, j), q[:, 1])
    return top


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    pos, normal, uv, tri, picture = g.read_glb(SOURCE)
    image = Image.open(io.BytesIO(picture)).convert("RGB")
    image.thumbnail((2048, 2048), Image.LANCZOS)
    image.save(OUT / "stone.jpg", quality=86)
    pos, normal = pos.copy(), normal.copy()
    draw_out_tail(pos, normal)
    g.classify = classify
    planes = cut_planes()
    floor = pos[:, 1].min()
    pos, normal, uv, tri, weld, origin = g.slice_mesh(pos, normal, uv, tri, planes)
    first = np.zeros(weld.max() + 1, int)
    first[weld] = np.arange(len(weld))
    welded = pos[first]
    never = 1e9
    region = g.regions_at(pos[tri].mean(1), never)
    ends, end_region, end_facing = g.stone_ends(welded, weld[tri], planes, never)
    _, both = np.unique(np.round(np.concatenate([welded[weld[tri]], ends]).reshape(-1, 3), 5), axis=0, return_inverse=True)
    joined = g.join_islands(np.concatenate([region, end_region]), both.reshape(-1, 3))
    region, end_region = joined[:len(tri)], joined[len(tri):]
    names = [n for n in sorted(set(region)) if not n.startswith("gone")]
    for name in names:
        for _ in range(3):
            have = np.concatenate([welded[weld[tri[region == name]]], ends[end_region == name]]).reshape(-1, 3)
            at, ids = np.unique(np.round(have, 5), axis=0, return_inverse=True)
            fills = g.closing_faces(g.loops_of(ids.reshape(-1, 3)), at)
            if not fills:
                break
            for rim, faces, out in fills:
                ends = np.concatenate([ends, rim[faces]])
                end_region = np.concatenate([end_region, np.full(len(faces), name, dtype=object)])
                end_facing = np.concatenate([end_facing, np.tile(out, (len(faces), 1))])

    def to_game(p):
        return np.stack([-p[:, 0], p[:, 1] - floor, -p[:, 2]], -1) * SCALE - [0, SINK, 0]

    # crevices, as on the giant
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
    for _ in range(3):
        s = np.zeros(len(welded))
        np.add.at(s, a, hollow[b])
        hollow = 0.4 * hollow + 0.6 * s / np.maximum(degree, 1)
    crevice = np.clip(hollow * 5.0 + 0.1, 0, 1)
    game = to_game(welded)
    thick = np.clip(0.16 + 0.3 * g.value_noise(game, 0.45, 51) - 0.3 * np.clip(crevice - 0.15, 0, 1), 0.07, 0.44)
    cursed = np.clip((g.value_noise(game, 0.14, 61) * 0.8 + crevice * 0.55 - 0.62) * 5.0, 0, 1)

    shell = np.isin(region, ["shell_f", "shell_b"])
    low, size = (-64, -84), (128, 184)
    top = height_grid(game, weld[tri[shell]], low, size)
    plain = tri[:, 0][np.argsort(crevice[weld[tri[:, 0]]])[len(tri) // 3]]
    info = {"regions": {}, "edge": edge * SCALE, "low": low, "size": size, "top": np.round(top.reshape(-1), 1).tolist()}
    for name in names:
        used, local = np.unique(tri[region == name], return_inverse=True)
        faces = local.reshape(-1, 3)
        w = weld[used]
        p, q = game[w], uv[used]
        n = normal[used] * [-1, 1, -1]
        colour = np.stack([np.zeros(len(used)), crevice[w], thick[w], cursed[w]], -1)
        mine = end_region == name
        if mine.any():
            rows, index = np.unique(np.concatenate([ends[mine].reshape(-1, 3), np.repeat(end_facing[mine], 3, 0)], 1).round(6),
                                    axis=0, return_inverse=True)
            base, k = len(p), len(rows)
            p = np.concatenate([p, to_game(rows[:, :3])])
            n = np.concatenate([n, rows[:, 3:] * [-1, 1, -1]])
            q = np.concatenate([q, np.tile(uv[plain], (k, 1))])
            colour = np.concatenate([colour, np.tile([1.0, 0.1, 0.0, 0.0], (k, 1))])
            faces = np.concatenate([faces, base + index.reshape(-1, 3)])
        merged = np.unique(np.round(p, 3), axis=0, return_index=True, return_inverse=True)
        open_ = [round(float(np.linalg.norm(np.cross(p[merged[1][l]] - p[merged[1][l]].mean(0),
                 np.roll(p[merged[1][l]], -1, 0) - p[merged[1][l]].mean(0)).sum(0)) / 2), 2)
                 for l in g.loops_of(merged[2].reshape(-1)[faces])]
        g.write_glb(OUT / f"{name}.glb", name, {"POSITION": p, "NORMAL": n, "TEXCOORD_0": q,
                    "TEXCOORD_1": np.zeros((len(p), 2)), "COLOR_0": colour}, faces)
        info["regions"][name] = {"min": p.min(0).round(2).tolist(), "max": p.max(0).round(2).tolist()}
        print(f"{name:8s} {len(p):6d} verts {len(faces):6d} tris", info["regions"][name], "gaps", sorted(open_)[-3:])
    (OUT / "turtle.json").write_text(json.dumps(info, separators=(",", ":")))
    print("mean edge %.2f m" % info["edge"])


if __name__ == "__main__":
    main()
