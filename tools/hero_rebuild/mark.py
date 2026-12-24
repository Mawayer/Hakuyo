"""Marks the hero's skin and hair in hero.glb, so that toon.gdshader can shade each in its own colour (D206).

    python tools/hero_rebuild/mark.py [hero.glb]

The second UV set holds it: x = 1 on skin, y = 1 on hair, 0 on everything else. A piece of the texture sheet that hangs
on the head is hair if its paint is blue, else skin; one that hangs on a hand is skin. Everything else in the file keeps
its bytes. Run it after glbout.py; new_head/build.py marks its own head, whose hair is not blue (D212); running it twice changes nothing. Needs numpy and Pillow.
"""
import json
import os
import struct
import sys

import numpy as np
from PIL import Image

HERO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "characters", "hero", "hero.glb")
KINDS = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def load(path):
    raw = open(path, "rb").read()
    n = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + n]), raw[28 + n:]


def read(doc, body, i):
    a = doc["accessors"][i]
    v = doc["bufferViews"][a["bufferView"]]
    w = WIDTH[a["type"]]
    return np.frombuffer(body, KINDS[a["componentType"]], a["count"] * w, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, w)


def pieces(count, faces):
    """The number of the texture piece each vertex belongs to."""
    up = np.arange(count)

    def top(i):
        while up[i] != i:
            up[i] = up[up[i]]
            i = up[i]
        return i
    for a, b, c in faces:
        r = top(a)
        up[top(b)] = r
        up[top(c)] = r
    return np.array([top(i) for i in range(count)])


def marks(doc, body, sheet):
    prim = doc["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    uv, joints, weights = (read(doc, body, at[k]) for k in ("TEXCOORD_0", "JOINTS_0", "WEIGHTS_0"))
    faces = read(doc, body, prim["indices"]).reshape(-1, 3).astype(int)
    bones = [doc["nodes"][i]["name"] for i in doc["skins"][0]["joints"]]
    hang = np.zeros((len(uv), len(bones)))
    for k in range(4):
        np.add.at(hang, (np.arange(len(uv)), joints[:, k]), weights[:, k])
    piece = pieces(len(uv), faces)
    out = np.zeros((len(uv), 2), "<f4")
    spots = np.random.default_rng(1).dirichlet([1, 1, 1], 24)
    size = np.array(sheet.shape[1::-1])
    for p in np.unique(piece):
        mine = piece == p
        bone = bones[hang[mine].sum(0).argmax()]
        if bone == "Head":
            px = ((uv[faces[piece[faces[:, 0]] == p]][:, None] * spots[None, :, :, None]).sum(2).reshape(-1, 2) * size).astype(int)
            r, _g, b = np.median(sheet[px[:, 1].clip(0, size[1] - 1), px[:, 0].clip(0, size[0] - 1)], 0)
            out[mine, 1 if b >= r else 0] = 1
        elif bone in ("LeftHand", "RightHand"):
            out[mine, 0] = 1
    return out


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else HERO
    doc, body = load(path)
    sheet = np.asarray(Image.open(os.path.join(os.path.dirname(path), "hero_Material_0_baseColor.png")).convert("RGB"))
    out = marks(doc, body, sheet)
    at = doc["meshes"][0]["primitives"][0]["attributes"]
    if "TEXCOORD_1" in at:
        if (read(doc, body, at["TEXCOORD_1"]) == out).all():
            return print("already marked")
        sys.exit("marked differently: start from the unmarked model")
    body = body[:doc["buffers"][0]["byteLength"]]
    body += b"\0" * (-len(body) % 4)
    doc["bufferViews"].append({"buffer": 0, "byteOffset": len(body), "byteLength": out.nbytes, "target": 34962})
    doc["accessors"].append({"bufferView": len(doc["bufferViews"]) - 1, "componentType": 5126, "count": len(out), "type": "VEC2"})
    at["TEXCOORD_1"] = len(doc["accessors"]) - 1
    body += out.tobytes()
    doc["buffers"][0]["byteLength"] = len(body)
    head = json.dumps(doc, separators=(",", ":"), ensure_ascii=False).encode()
    head += b" " * (-len(head) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(head) + len(body)) + struct.pack("<II", len(head), 0x4E4F534A) + head
                + struct.pack("<II", len(body), 0x004E4942) + body)
    print("skin %d, hair %d, of %d vertices" % (out[:, 0].sum(), out[:, 1].sum(), len(out)))


if __name__ == "__main__":
    main()
