"""Makes the cauldron the game uses from the Meshy one.

    pip install pillow; npm install gltfpack
    python3 -I godot/assets/prep_cauldron.py path/to/node_modules/.bin/gltfpack

Stands it on the ground, sizes it (see TALL), shrinks the pictures and thins the
mesh. The inside is hollow; the brew is made by the game (slice/brew.gd).
"""
import io
import json
import pathlib
import struct
import subprocess
import sys
import tempfile

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCE = ROOT / "source_assets" / "meshy_cauldron.glb"
OUT = ROOT / "godot" / "assets" / "cauldron" / "cauldron.glb"
SCALE, FLOOR = 2.3, 0.586        # brew.gd shrinks every pot again by CAULDRON_SIZE
KEEP = 0.07                      # of 176,000 triangles


def main():
    raw = SOURCE.read_bytes()
    n = struct.unpack("<I", raw[12:16])[0]
    doc, binary = json.loads(raw[20:20 + n]), raw[28 + n:]
    chunks, views, size = [], [], 0

    def store(data, view=None):
        nonlocal size
        data += b"\0" * (-len(data) % 4)
        views.append({**(view or {}), "buffer": 0, "byteOffset": size, "byteLength": len(data)})
        chunks.append(data)
        size += len(data)
        return len(views) - 1

    def picture(index, pixels):
        view = doc["bufferViews"][doc["images"][doc["textures"][index]["source"]]["bufferView"]]
        at = view.get("byteOffset", 0)
        im = Image.open(io.BytesIO(binary[at:at + view["byteLength"]])).convert("RGB")
        im.thumbnail((pixels, pixels), Image.LANCZOS)
        out = io.BytesIO()
        im.save(out, "JPEG", quality=88)
        return out.getvalue()

    material = doc["materials"][0]
    colour = picture(material["pbrMetallicRoughness"]["baseColorTexture"]["index"], 1024)
    bumps = picture(material["normalTexture"]["index"], 1024)
    for a in doc["accessors"]:
        v = doc["bufferViews"][a["bufferView"]]
        at = v.get("byteOffset", 0)
        a["bufferView"] = store(binary[at:at + v["byteLength"]], {k: v[k] for k in ("byteStride", "target") if k in v})
    doc["images"] = [{"mimeType": "image/jpeg", "bufferView": store(x)} for x in (colour, bumps)]
    doc["textures"] = [{"source": 0}, {"source": 1}]
    doc["materials"] = [{"name": "cauldron", "doubleSided": True, "normalTexture": {"index": 1}, "pbrMetallicRoughness":
                         {"baseColorTexture": {"index": 0}, "metallicFactor": 0.15, "roughnessFactor": 0.6}}]
    doc["nodes"] = [{"mesh": 0, "scale": [SCALE] * 3, "translation": [0, FLOOR * SCALE, 0]}]
    doc.pop("samplers", None)
    doc["bufferViews"], doc["buffers"] = views, [{"byteLength": size}]
    text = json.dumps(doc).encode()
    text += b" " * (-len(text) % 4)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        whole = pathlib.Path(tmp) / "in.glb"
        whole.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + size) + struct.pack("<I4s", len(text), b"JSON") + text
                          + struct.pack("<I4s", size, b"BIN\0") + b"".join(chunks))
        subprocess.run([sys.argv[1], "-i", str(whole), "-o", str(OUT), "-noq", "-si", str(KEEP)], check=True)
    print(OUT.name, OUT.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
