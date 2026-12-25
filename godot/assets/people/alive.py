"""Gives a finished figure a face that can move and clothes that can be dyed:
python3 godot/assets/people/alive.py [name ...]      (needs only numpy; run after make_people.py)

Writes two more things into each corner of the mesh, for shaders/person.gdshader:
  second UV  where it lies on the face at rest: across, and up from the lids' hinge, in metres,
             so the painted brows and smile can be slid about on the skin
  colour     red: the front of the head, green: cloth, that may be dyed
"""
import json
import pathlib
import struct
import sys

import numpy as np

FOLK = pathlib.Path(__file__).resolve().parent.parent / "folk"
PEOPLE = ["basket_lady", "blacksmith", "blonde_lady", "bodkin", "boy", "cap_man", "evil_wizard", "farmer", "fine_bodkin", "girl", "good_wizard", "headscarf_lady", "old_lady", "old_man", "scarf_lady", "shawl_lady", "traveller", "vest_man"]
KINDS = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def alive(path):
    raw = path.read_bytes()
    size = struct.unpack("<I", raw[12:16])[0]
    doc = json.loads(raw[20:20 + size])
    data = bytearray(raw[20 + size + 8:])

    def read(n):
        a = doc["accessors"][n]
        view = doc["bufferViews"][a["bufferView"]]
        kind, wide = KINDS[a["componentType"]], WIDE[a["type"]]
        assert view.get("byteStride", 0) in (0, wide * kind().itemsize)
        return np.frombuffer(bytes(data), kind, a["count"] * wide, view.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(a["count"], wide)

    def write(values, kind, shape, extra):
        while len(data) % 4:
            data.append(0)
        doc["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": values.nbytes, "target": 34962})
        data.extend(values.tobytes())
        doc["accessors"].append({"bufferView": len(doc["bufferViews"]) - 1, "componentType": kind, "count": len(values), "type": shape, **extra})
        return len(doc["accessors"]) - 1

    meshes = [m for m in doc["meshes"]]
    assert len(meshes) == 1 and len(meshes[0]["primitives"]) == 1, path
    had = meshes[0]["primitives"][0]["attributes"]
    skin = doc["skins"][0]
    names = [doc["nodes"][j]["name"] for j in skin["joints"]]
    binds = read(skin["inverseBindMatrices"]).reshape(-1, 4, 4)
    joint = {n: -binds[k][3, :3] for k, n in enumerate(names)}
    p, js, ws = read(had["POSITION"]), read(had["JOINTS_0"]), read(had["WEIGHTS_0"]).astype(float)
    ws = ws / np.maximum(ws.sum(1, keepdims=True), 1e-6)
    share = lambda bones: sum((ws * (js == names.index(b))).sum(1) for b in bones)
    head = share(["Head"])
    out = np.zeros((len(p), 4))
    out[:, 0] = head * (p[:, 2] > joint["Head"][2] + 0.02)
    out[:, 1] = 1 - np.clip(share(["Head", "Neck", "Lids", "Mouth", "Beard", "Hat", "HandR", "HandL"]), 0, 1)
    out[:, 3] = 1
    out = np.round(out * 255).astype(np.uint8)
    # half a metre to either side is 0..1, which is what the game stores it as
    face = np.clip(np.stack([p[:, 0], p[:, 1] - joint["Lids"][1]], 1) + 0.5, 0, 1).astype(np.float32)
    if "COLOR_0" in had:                                    # done before: in the old ones' place
        for key, values in (("COLOR_0", out), ("TEXCOORD_1", face)):
            at = doc["bufferViews"][doc["accessors"][had[key]]["bufferView"]]["byteOffset"]
            data[at:at + values.nbytes] = values.tobytes()
    else:
        had["COLOR_0"] = write(out, 5121, "VEC4", {"normalized": True})
        had["TEXCOORD_1"] = write(face, 5126, "VEC2", {})
    while len(data) % 4:
        data.append(0)
    doc["buffers"][0]["byteLength"] = len(data)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(data)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(data), b"BIN\0") + bytes(data))
    return len(p), "corners, mouth", (joint["Mouth"] - joint["Lids"]).round(3)


if __name__ == "__main__":
    for name in sys.argv[1:] or PEOPLE:
        print("ALIVE", name, *alive(FOLK / f"{name}.glb"))
