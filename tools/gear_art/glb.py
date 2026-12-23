"""Reads the hero's mesh and writes small one-material props as GLB. Only numpy is needed."""
import json
import struct

import numpy as np

KINDS = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTHS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def load(path):
    raw = open(path, "rb").read()
    size = struct.unpack("<I", raw[12:16])[0]
    return json.loads(raw[20:20 + size]), raw[28 + size:]


def accessor(doc, blob, index):
    a = doc["accessors"][index]
    view = doc["bufferViews"][a["bufferView"]]
    kind, wide = KINDS[a["componentType"]], WIDTHS[a["type"]]
    start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
    step = view.get("byteStride", 0) or kind().itemsize * wide
    rows = [np.frombuffer(blob, kind, wide, start + i * step) for i in range(a["count"])]
    return np.array(rows)


def save(path, name, verts, normals, uvs, tris, png):
    """One mesh, one material with one texture (png: the file's bytes)."""
    parts = [np.asarray(verts, np.float32).tobytes(), np.asarray(normals, np.float32).tobytes(),
             np.asarray(uvs, np.float32).tobytes(), np.asarray(tris, np.uint32).tobytes(), png]
    views, blob = [], b""
    for i, part in enumerate(parts):
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(part)})
        if i < 4:
            views[-1]["target"] = 34963 if i == 3 else 34962
        blob += part + b"\0" * (-len(part) % 4)
    lo, hi = np.min(verts, 0).astype(float).tolist(), np.max(verts, 0).astype(float).tolist()
    n = len(verts)
    doc = {
        "asset": {"version": "2.0", "generator": "Hakuyo tools/gear_art"},
        "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
        "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2},
                                                  "indices": 3, "material": 0}]}],
        "materials": [{"name": name, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0},
                                                              "metallicFactor": 0.0, "roughnessFactor": 1.0}}],
        "textures": [{"source": 0, "sampler": 0}], "samplers": [{"magFilter": 9729, "minFilter": 9987}],
        "images": [{"bufferView": 4, "mimeType": "image/png", "name": name}],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": n, "type": "VEC3", "min": lo, "max": hi},
            {"bufferView": 1, "componentType": 5126, "count": n, "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": n, "type": "VEC2"},
            {"bufferView": 3, "componentType": 5125, "count": int(np.size(tris)), "type": "SCALAR"}],
        "bufferViews": views, "buffers": [{"byteLength": len(blob)}],
    }
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as out:
        out.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
        out.write(struct.pack("<I4s", len(text), b"JSON") + text)
        out.write(struct.pack("<I4s", len(blob), b"BIN\0") + blob)
