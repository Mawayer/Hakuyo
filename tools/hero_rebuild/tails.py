"""Lays the scarf's two tails on the hero's back in hero.glb, so that they don't sink into it when he moves (D211).

    python tools/hero_rebuild/tails.py [hero.glb]

Each point of a tail goes a few millimetres outside the coat's back at that spot, and bends with the same bones as the
coat right there; under the collar it holds to the collar. They end above the reach of his heels when he runs. The tails
keep their triangles and their paint. Everything else in the file keeps its bytes. Run it after glbout.py; running it twice changes nothing.
tools/gear_art/tail_check.py measures the result. Needs numpy.
"""
import json
import os
import struct
import sys

import numpy as np

HERO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "characters", "hero", "hero.glb")
KINDS = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
COLLAR = (642, 344, 1018, 470)  # their places on the 1024 px texture sheet (body.py)
TAILS = [(642, 476, 1018, 566), (642, 570, 1018, 652)]  # the long one, the short one
RING = 8  # points around a tail, the last on top of the first: two inside, five outside
BULGE = np.array([-1, -1, .35, 1, 1.12, 1, .35, -1]) * .0068  # how far each stands out from the middle of the cloth
# metres from the coat to the middle of the cloth, by height: the short tail starts under the long one
ENDS = [.420, .440]  # how low each hangs on the standing model, in metres: just above the heels of a run
LIFT = [([.36, .60, .69], [.0105, .0105, .0100]), ([.38, .57, .64, .69], [.0105, .0105, .0030, .0010])]


def view(doc, body, i):
    a = doc["accessors"][i]
    v = doc["bufferViews"][a["bufferView"]]
    w = WIDTH[a["type"]]
    return np.frombuffer(body, KINDS[a["componentType"]], a["count"] * w, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, w)


def back(points, corners):
    """The rearmost surface at each (x, y): its z, its triangle and the three shares of that triangle's corners."""
    a, b, c = (corners[:, i, :2] for i in range(3))
    size = (b[:, 1] - c[:, 1]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 1] - c[:, 1])
    flat = np.abs(size) < 1e-12
    size = np.where(flat, 1.0, size)
    out = []
    for x, y in points:
        u = ((b[:, 1] - c[:, 1]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (y - c[:, 1])) / size
        v = ((c[:, 1] - a[:, 1]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (y - c[:, 1])) / size
        share = np.stack([u, v, 1 - u - v], 1)
        z = np.where((share.min(1) >= -1e-6) & ~flat, (share * corners[:, :, 2]).sum(1), np.inf)
        i = int(z.argmin())
        out.append((z[i], i, share[i]))
    return np.array([o[0] for o in out]), np.array([o[1] for o in out]), np.array([o[2] for o in out])


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else HERO
    raw = bytearray(open(path, "rb").read())
    n = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20 + n])
    body = memoryview(raw)[28 + n:]
    prim = doc["meshes"][0]["primitives"][0]
    pos, nor, uv, joints, weights = (view(doc, body, prim["attributes"][k]) for k in ("POSITION", "NORMAL", "TEXCOORD_0", "JOINTS_0", "WEIGHTS_0"))
    faces = view(doc, body, prim["indices"]).reshape(-1, 3).astype(int)
    names = [doc["nodes"][j]["name"] for j in doc["skins"][0]["joints"]]
    sheet = uv * 1024

    def patch(box):
        return ((sheet > np.array(box[:2]) - 1) & (sheet < np.array(box[2:]) + 1)).all(1)

    full = np.zeros((len(pos), len(names)))
    for k in range(4):
        np.add.at(full, (np.arange(len(pos)), joints[:, k]), weights[:, k])
    tails = [np.flatnonzero(patch(box)) for box in TAILS]
    coat = faces[~(np.isin(faces, np.concatenate(tails)).any(1) | patch(COLLAR)[faces].any(1))]
    collar = np.eye(len(names))[names.index("Spine")]
    for ids, end, (heights, lifts) in zip(tails, ENDS, LIFT):
        assert len(ids) % RING == 1, "a tail is rings of %d points and one at its tip" % RING
        old = pos[ids].astype(float)
        new = old.copy()
        top, low = old[:, 1].max(), old[:, 1].min()
        if abs(low - end) > 1e-5:
            new[:, 1] = (top - (top - old[:, 1]) * (top - end) / (top - low)).astype(np.float32)
        z, tri, share = back(new[:, :2], pos[coat].astype(float))
        w = (full[coat[tri]] * share[:, :, None]).sum(1)
        ring = np.arange(len(ids) - 1).reshape(-1, RING)
        # a cloth doesn't follow every crease under it: even out along and across, never below the coat
        flat = z[ring].copy()
        for _ in range(3):
            q = np.pad(flat, ((1, 1), (0, 0)), "edge")
            flat = np.minimum(flat, (q[:-2] + 2 * flat + q[2:]) / 4)
        new[ring, 2] = np.minimum(flat, flat.mean(1, keepdims=True) + .004) - np.interp(new[ring, 1], heights, lifts) - BULGE
        new[-1, 2] = new[ring[-1], 2].mean()
        w[-1] = w[ring[-1]].mean(0)
        held = np.clip((new[:, 1] - .625) / .03, 0, 1)[:, None]
        w = w * (1 - held) + collar * held
        pick = np.argsort(-w, 1)[:, :4]
        top = np.take_along_axis(w, pick, 1)
        top[top < .01] = 0
        top /= top.sum(1, keepdims=True)
        pick[top == 0] = 0
        pos[ids] = new
        joints[ids] = pick
        weights[ids] = top
        # smooth normals over the points that share a place
        mine = faces[np.isin(faces, ids).all(1)]
        p = pos.astype(float)
        turn = np.cross(p[mine[:, 1]] - p[mine[:, 0]], p[mine[:, 2]] - p[mine[:, 0]])
        _, same = np.unique(new.round(6), axis=0, return_inverse=True)
        same = same.ravel()
        at = np.zeros(len(pos), int)
        at[ids] = same
        total = np.zeros((same.max() + 1, 3))
        for k in range(3):
            np.add.at(total, at[mine[:, k]], turn)
        nor[ids] = (total / np.maximum(np.linalg.norm(total, axis=1, keepdims=True), 1e-12))[same]
        print("tail of %d points: moved %.1f mm at most" % (len(ids), 1000 * np.abs(new - old).max()))
    a = doc["accessors"][prim["attributes"]["POSITION"]]
    lo, hi = pos.min(0), pos.max(0)
    assert np.allclose(lo, a["min"], atol=1e-5) and np.allclose(hi, a["max"], atol=1e-5), "the model's box grew"
    open(path, "wb").write(raw)


if __name__ == "__main__":
    main()
