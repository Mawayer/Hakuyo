"""Changes single colours of pack 39's weapons. Their texture is a grid of 8 x 4 plain swatches.

    python tools/gear_art/repaint.py        then reimport in Godot

After the critique for D182: Stormfork keeps yellow for its edges only, and Shrine-Iron is a mid slate, because
its near-black blades turned into dark bars at game size. Running it again changes nothing. Needs numpy and PIL.
"""
import io
import json
import os
import struct

import numpy as np
from PIL import Image

import glb

PROPS = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "props")
SHRINE = {(0, 0): "4a5676", (0, 3): "6a7ba0", (0, 5): "5b6a8c"}
COLOURS = {  # model -> {(row, column): colour}
    "p5_stormfork": {(3, 2): "8a6fe0", (3, 1): "6a4cc4"},
    "p4_shrine_iron": SHRINE, "s4_shrine_iron": SHRINE, "s4_shrine_iron_dual": SHRINE,
    "k3_shrine_iron": {(0, 5): "4f5d7e", (1, 5): "74303f"},
}


def main(name, colours):
    path = os.path.join(PROPS, name, name + ".glb")
    doc, blob = glb.load(path)
    at = doc["images"][0]["bufferView"]
    view = doc["bufferViews"][at]
    start = view.get("byteOffset", 0)
    px = np.array(Image.open(io.BytesIO(blob[start:start + view["byteLength"]])).convert("RGB")).astype(float)
    h, w = px.shape[0] // 4, px.shape[1] // 8
    for (row, col), hexed in colours.items():
        cell = px[row * h:(row + 1) * h, col * w:(col + 1) * w]
        want = np.array([int(hexed[i:i + 2], 16) for i in (0, 2, 4)], float)
        light = cell.mean(2) / cell.mean()  # keep the brushwork
        cell[:] = np.clip(want * light[..., None], 0, 255)
    png = io.BytesIO()
    Image.fromarray(px.round().astype(np.uint8)).save(png, "PNG", optimize=True)
    parts = []
    for i, v in enumerate(doc["bufferViews"]):
        o = v.get("byteOffset", 0)
        parts.append(png.getvalue() if i == at else blob[o:o + v["byteLength"]])
    out = b""
    for v, part in zip(doc["bufferViews"], parts):
        v["byteOffset"], v["byteLength"] = len(out), len(part)
        out += part + b"\0" * (-len(part) % 4)
    doc["buffers"][0]["byteLength"] = len(out)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(out)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text)
        f.write(struct.pack("<I4s", len(out), b"BIN\0") + out)
    print("repainted", name)


if __name__ == "__main__":
    for name, colours in COLOURS.items():
        main(name, colours)
