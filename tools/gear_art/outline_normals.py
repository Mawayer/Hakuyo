"""Gives crisp-edged props an unbroken ink outline.

    python tools/gear_art/outline_normals.py assets/props/p1_driftwood/p1_driftwood.glb ...

The outline is the model pushed out along its normals. Where an edge is hard, each side has its own normal and
the outline tears open. This stores one shared direction per point in the vertex colour, which
shaders/outline.gdshader pushes along instead; the shading keeps its facets. Alpha thins the line where prongs or
steps are too close for it. White means "none stored".
Safe to run again. numpy only.
"""
import json
import os
import struct
import sys

import numpy as np

import glb


def shared(v, tri):
    _, at = np.unique(v.round(5), axis=0, return_inverse=True)
    at = at.ravel()
    out = np.zeros((at.max() + 1, 3))
    a, b, c = v[tri[:, 0]], v[tri[:, 1]], v[tri[:, 2]]
    n = np.cross(b - a, c - a)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    for k, (p, q, r) in enumerate(((a, b, c), (b, c, a), (c, a, b))):  # weighed by the corner's angle
        s, t = q - p, r - p
        cos = (s * t).sum(1) / np.maximum(np.linalg.norm(s, axis=1) * np.linalg.norm(t, axis=1), 1e-12)
        np.add.at(out, at[tri[:, k]], n * np.arccos(np.clip(cos, -1, 1))[:, None])
    long = np.linalg.norm(out, axis=1, keepdims=True)
    return (out / np.maximum(long, 1e-12))[at], (long.ravel() > 1e-6)[at]


WIDTH = 0.016  # outline.gdshader's outline_width, metres
SIZE = {"p": 1.1, "s": 0.496, "k": 0.36}  # how long a unit is in the game: pike, blade, kite


def room(v, n, tri, unit, kite):
    """The share of the outline's width that fits before it runs into the next prong or step (0 to 1)."""
    a, e, g = v[tri[:, 0]], v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]]
    out = np.ones(len(v))
    for i in range(len(v)):
        h = np.cross(n[i], g)
        det = (e * h).sum(1)
        ok = np.abs(det) > 1e-12
        inv = np.where(ok, 1 / np.where(ok, det, 1), 0)
        s = v[i] - a
        u = (s * h).sum(1) * inv
        q = np.cross(s, e)
        w = (q * n[i]).sum(1) * inv
        t = (g * q).sum(1) * inv
        hit = t[ok & (u >= 0) & (w >= 0) & (u + w <= 1) & (t > 1e-3)]
        if len(hit):
            out[i] = np.clip(hit.min() * unit * 0.3 / WIDTH, 0.2, 1)
    if kite:  # the emblem on its face is drawn by its colours: ink there only scratches it
        turn = np.arctan2(v[:, 1], v[:, 0])
        far = np.hypot(v[:, 0], v[:, 1])
        for i in range(len(v)):
            near = np.abs(np.angle(np.exp(1j * (turn - turn[i])))) < 0.12
            if far[i] < 0.9 * far[near].max():
                out[i] = 0
    return out


def main(path):
    kind = os.path.basename(path)[0]
    doc, blob = glb.load(path)
    size = doc["buffers"][0]["byteLength"]
    blob = blob[:size] + b"\0" * (-size % 4)
    p = doc["meshes"][0]["primitives"][0]
    v = glb.accessor(doc, blob, p["attributes"]["POSITION"]).astype(float)
    tri = glb.accessor(doc, blob, p["indices"]).reshape(-1, 3).astype(int)
    n, ok = shared(v, tri)
    plain = glb.accessor(doc, blob, p["attributes"]["NORMAL"])
    n = np.where(ok[:, None], n, plain)
    rgba = np.c_[np.round((n * 0.5 + 0.5) * 255), np.round(room(v, n, tri, SIZE[kind], kind == "k") * 255)].astype(np.uint8)
    if "COLOR_0" in p["attributes"]:
        view = doc["bufferViews"][doc["accessors"][p["attributes"]["COLOR_0"]]["bufferView"]]
        at = view["byteOffset"]
        blob = blob[:at] + rgba.tobytes() + blob[at + rgba.nbytes:]
    else:
        doc["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": rgba.nbytes, "target": 34962})
        doc["accessors"].append({"bufferView": len(doc["bufferViews"]) - 1, "componentType": 5121, "normalized": True,
                                 "count": len(rgba), "type": "VEC4"})
        p["attributes"]["COLOR_0"] = len(doc["accessors"]) - 1
        blob += rgba.tobytes()
    doc["buffers"][0]["byteLength"] = len(blob)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as out:
        out.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
        out.write(struct.pack("<I4s", len(text), b"JSON") + text)
        out.write(struct.pack("<I4s", len(blob), b"BIN\0") + blob)


if __name__ == "__main__":
    for path in sys.argv[1:]:
        main(path)
        print("outline directions:", path)
