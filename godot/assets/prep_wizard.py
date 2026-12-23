"""Makes the player's own arms from the rigged Meshy wizard. (It also writes
wizard.glb, which the game no longer uses: delete it after a run.)

    pip install pillow; npm install gltfpack
    python3 -I godot/assets/prep_wizard.py path/to/node_modules/.bin/gltfpack

Keeps the colour picture only, at 1024 px, and thins the mesh. The arms are the
wizard's own, cut out with their bones, so the fingers can close.
"""
import io
import json
import pathlib
import struct
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCE = ROOT / "source_assets" / "meshy_wizard.glb"
OUT = ROOT / "godot" / "assets" / "wizard"
ARM = ("Arm", "ForeArm", "Hand", "Bone_035", "Bone_037", "Bone_039", "Bone_041")


def rebuild(doc, binary, faces=None, clips=(), bound=None):
    doc = json.loads(json.dumps(doc))
    chunks, views, size = [], [], 0

    def store(raw, view=None):
        nonlocal size
        raw += b"\0" * (-len(raw) % 4)
        views.append({**(view or {}), "buffer": 0, "byteOffset": size, "byteLength": len(raw)})
        chunks.append(raw)
        size += len(raw)
        return len(views) - 1

    material = doc["materials"][0]
    colour = material["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    view = doc["bufferViews"][doc["images"][doc["textures"][colour]["source"]]["bufferView"]]
    start = view.get("byteOffset", 0)
    picture = Image.open(io.BytesIO(binary[start:start + view["byteLength"]])).convert("RGB")
    picture.thumbnail((1024, 1024), Image.LANCZOS)
    jpeg = io.BytesIO()
    picture.save(jpeg, "JPEG", quality=88)
    for a in doc["accessors"]:
        v = doc["bufferViews"][a["bufferView"]]
        at = v.get("byteOffset", 0)
        a["bufferView"] = store(binary[at:at + v["byteLength"]], {k: v[k] for k in ("byteStride", "target") if k in v})
    prim = doc["meshes"][0]["primitives"][0]
    if faces is not None:
        a = doc["accessors"][prim["indices"]]
        a.update(bufferView=store(faces.astype("<u4").tobytes()), componentType=5125, count=int(faces.size), byteOffset=0)
        for k in ("min", "max"):
            a.pop(k, None)
    if bound is not None:
        joints, weights, cloth = bound
        count = len(joints)
        for key, data, ctype, kind in (("JOINTS_0", joints.astype("<u2"), 5123, "VEC4"), ("WEIGHTS_0", weights.astype("<f4"), 5126, "VEC4"),
                                       ("COLOR_0", cloth.astype("<f4"), 5126, "VEC4")):
            prim["attributes"][key] = len(doc["accessors"])
            doc["accessors"].append({"bufferView": store(data.tobytes()), "componentType": ctype, "count": count, "type": kind})
    doc["images"] = [{"mimeType": "image/jpeg", "bufferView": store(jpeg.getvalue())}]
    doc["textures"] = [{"source": 0}]
    doc["materials"] = [{"name": "wizard", "doubleSided": True, "pbrMetallicRoughness":
                         {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 0.85}}]
    doc["animations"] = [a for a in doc.get("animations", []) if a["name"] in clips]
    if not doc["animations"]:
        del doc["animations"]
    doc["bufferViews"], doc["buffers"] = views, [{"byteLength": size}]
    text = json.dumps(doc).encode()
    text += b" " * (-len(text) % 4)
    return (struct.pack("<4sII", b"glTF", 2, 28 + len(text) + size) + struct.pack("<I4s", len(text), b"JSON") + text
            + struct.pack("<I4s", size, b"BIN\0") + b"".join(chunks))


def dress(pos, uv, joints, weights, names, inverse, doc, binary):
    """New joint weights for the arms, and which of three things each point is:
    skin, cuff or sleeve (red, green, blue). The wizard's own weights and paint
    blur into each other at the cuff, which tears when seen from this close."""
    smooth = lambda a, b, x: (lambda f: f * f * (3 - 2 * f))(np.clip((x - a) / (b - a), 0, 1))
    where = {n: np.linalg.inv(m.reshape(4, 4).T)[:3, 3] for n, m in zip(names, inverse)}
    material = doc["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    view = doc["bufferViews"][doc["images"][doc["textures"][material]["source"]]["bufferView"]]
    start = view.get("byteOffset", 0)
    paint = np.asarray(Image.open(io.BytesIO(binary[start:start + view["byteLength"]])).convert("RGB")) / 255.0
    rows = np.clip((uv[:, 1] * paint.shape[0]).astype(int), 0, paint.shape[0] - 1)
    cols = np.clip((uv[:, 0] * paint.shape[1]).astype(int), 0, paint.shape[1] - 1)
    c = paint[rows, cols]
    joints, weights = joints.copy(), weights.copy()
    cloth = np.zeros((len(pos), 4))
    cloth[:, 3] = 1
    for side, sign in (("Left", 1), ("Right", -1)):
        elbow, wrist = where[side + "ForeArm"], where[side + "Hand"]
        axis = (wrist - elbow) / np.linalg.norm(wrist - elbow)
        mine = pos[:, 0] * sign > 0
        along = (pos - elbow) @ axis      # metres down the forearm; the wrist is at 0.2
        skin = mine & (((c[:, 0] > 0.75) & (c[:, 0] - c[:, 1] > 0.15) & (along > 0.17)) | (along > 0.24))
        cuff = mine & ~skin & (c[:, 2] <= c[:, 0]) & (along > 0.0)
        cloth[skin, 0] = 1
        cloth[cuff, 1] = 1
        cloth[mine & ~skin & ~cuff, 2] = 1
        upper, fore, hand = (names.index(side + n) for n in ("Arm", "ForeArm", "Hand"))
        sleeve = mine & ~skin
        joints[sleeve] = [upper, fore, 0, 0]
        f = smooth(-0.07, 0.03, along[sleeve])
        weights[sleeve] = np.stack([1 - f, f, 0 * f, 0 * f], -1)
        base = skin & (along < 0.27)      # the wrist, before any finger begins
        joints[base] = [fore, hand, 0, 0]
        f = smooth(0.185, 0.25, along[base])
        weights[base] = np.stack([1 - f, f, 0 * f, 0 * f], -1)
        rest = skin & ~base
        ours = np.array([n.startswith(side + "Hand") for n in names])[joints[rest]]
        w = weights[rest] * ours
        weights[rest] = w / np.maximum(w.sum(1, keepdims=True), 1e-6)
        lost = np.nonzero(rest)[0][w.sum(1) < 1e-3]
        joints[lost], weights[lost] = [hand, 0, 0, 0], [1, 0, 0, 0]
    return joints, weights, cloth


def main():
    d = SOURCE.read_bytes()
    n = struct.unpack("<I", d[12:16])[0]
    doc, binary = json.loads(d[20:20 + n]), d[28 + n:]

    def get(i):
        a = doc["accessors"][i]
        v = doc["bufferViews"][a["bufferView"]]
        t = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[a["componentType"]]
        w = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        return np.frombuffer(binary, t, a["count"] * w, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, w)

    prim = doc["meshes"][0]["primitives"][0]
    faces = get(prim["indices"]).reshape(-1, 3)
    joints, weights = get(prim["attributes"]["JOINTS_0"]), get(prim["attributes"]["WEIGHTS_0"])
    names = [doc["nodes"][j]["name"].replace("mixamorig:", "") for j in doc["skins"][0]["joints"]]
    in_arm = np.array([n in ARM or any(n[len(s):].startswith(ARM[:3]) for s in ("Left", "Right") if n.startswith(s)) for n in names])
    share = (in_arm[joints] * weights).sum(1)
    arm_faces = faces[(share[faces] > 0.6 * weights.sum(1)[faces]).all(1)]
    bound = dress(get(prim["attributes"]["POSITION"]), get(prim["attributes"]["TEXCOORD_0"]), joints, weights, names,
                  get(doc["skins"][0]["inverseBindMatrices"]), doc, binary)
    OUT.mkdir(parents=True, exist_ok=True)
    pack = str(pathlib.Path(sys.argv[1]).resolve())
    with tempfile.TemporaryDirectory() as tmp:
        for name, some, clips, keep, cloth in (("wizard", None, ("Walking",), 0.17, None), ("arms", arm_faces, (), 0.8, bound)):
            path = pathlib.Path(tmp) / f"{name}.glb"
            path.write_bytes(rebuild(doc, binary, some, clips, cloth))
            subprocess.run([pack, "-i", str(path), "-o", str(OUT / f"{name}.glb"), "-si", str(keep), "-noq", "-kn", "-ke"], check=True, cwd=tmp)
            print(name, (OUT / f"{name}.glb").stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
