"""How deep the held things and the shoulder pads go into the hero's body in every action of the class film.

    .\\tools\\godot.ps1 --headless --fixed-fps 60 --quit-after 9000 '--' --class-film --record=<poses.jsonl> --wear=<items>
    python tools/gear_art/fit_check.py <poses.jsonl> [step] [--weapon=p1_driftwood,pike/pike] [--offhand=..] [--shield=..] [--fit=fit_driftwood_guard]

The body is the hero's own mesh, skinned in every recorded frame; a point of the prop is inside when the mesh
winds around it. Depth is the way to the nearest body vertex. The fist around a grip doesn't count.
A fitted piece (--fit, tools/gear_art/fitted.py) bends with the same bones, so it is skinned as well; where it goes
under the coat in the resting pose already (its hidden edges) is not counted.
Prints the worst depth in millimetres per action. numpy only, about a minute.
"""
import json
import os
import sys
from concurrent.futures import ProcessPoolExecutor

os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")  # the frames already run side by side
import numpy as np

import glb

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TYPES = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def accessor(doc, blob, i):
    a = doc["accessors"][i]
    v = doc["bufferViews"][a["bufferView"]]
    dt = np.dtype(TYPES[a["componentType"]])
    w = WIDTH[a["type"]]
    start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    step = v.get("byteStride", dt.itemsize * w)
    raw = np.frombuffer(blob, "u1")[start:start + step * (a["count"] - 1) + dt.itemsize * w]
    rows = np.lib.stride_tricks.as_strided(raw, (a["count"], dt.itemsize * w), (step, 1)).copy()
    return rows.view(dt).reshape(a["count"], w)


def mesh(path):
    doc, blob = glb.load(path)
    p = doc["meshes"][0]["primitives"][0]
    get = lambda k: accessor(doc, blob, p["attributes"][k])
    return doc, blob, get, accessor(doc, blob, p["indices"]).reshape(-1, 3).astype(int)


def prop_points(name):
    path = os.path.join(ROOT, "assets", "props", *(name.split("/") if "/" in name else [name, name])) + ".glb"
    _, _, get, tri = mesh(path)
    v = get("POSITION").astype(float)
    a = v[tri]
    pts = np.concatenate([v, a.mean(1), (a[:, 0] + a[:, 1]) / 2, (a[:, 1] + a[:, 2]) / 2])
    pts = np.unique(pts.round(3), axis=0)
    return pts[:: max(1, len(pts) // 500)]


class Body:
    def __init__(self):
        doc, blob, get, self.tri = mesh(os.path.join(ROOT, "assets", "characters", "hero", "hero.glb"))
        skin = doc["skins"][0]
        self.names = [doc["nodes"][j]["name"] for j in skin["joints"]]
        self.bind = accessor(doc, blob, skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
        self.pos = np.c_[get("POSITION"), np.ones(len(get("POSITION")))].astype(float)
        self.nor = get("NORMAL").astype(float)
        self.joints = get("JOINTS_0").astype(int)
        w = get("WEIGHTS_0").astype(float)
        self.weights = w / w.sum(1, keepdims=True)
        self.part = self.joints[np.arange(len(w)), w.argmax(1)]

    def pose(self, bones):
        m = self.now = np.stack([xform(bones[n]) @ b for n, b in zip(self.names, self.bind)])
        mv = (m[self.joints] * self.weights[..., None, None]).sum(1)
        v = np.einsum("nij,nj->ni", mv, self.pos)[:, :3]
        n = np.einsum("nij,nj->ni", mv[:, :3, :3], self.nor)
        return v, n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


class Fitted:
    """Points on a fitted piece's outer side, with the bones of each."""

    def __init__(self, name, body):
        _, _, get, tri = mesh(os.path.join(ROOT, "assets", "props", name, name + ".glb"))
        v, j, w = get("POSITION").astype(float), get("JOINTS_0").astype(int), get("WEIGHTS_0").astype(float)
        full = np.zeros((len(v), len(body.names)))
        for k in range(4):
            np.add.at(full, (np.arange(len(v)), j[:, k]), w[:, k])
        share = np.concatenate([np.eye(3), [[1 / 3] * 3, [0.5, 0.5, 0], [0, 0.5, 0.5], [0.5, 0, 0.5]]])
        p = np.einsum("kc,tcj->tkj", share, v[tri]).reshape(-1, 3)
        b = np.einsum("kc,tcj->tkj", share, full[tri]).reshape(-1, len(body.names))
        _, once = np.unique(p.round(4), axis=0, return_index=True)
        self.p, self.b = np.c_[p[once], np.ones(len(once))], b[once]
        rest = body.pos[:, :3].astype(np.float32)
        out = np.concatenate([winding(self.p[k:k + 64, :3].astype(np.float32), rest[body.tri]) for k in range(0, len(once), 64)]) < 0.5
        self.p, self.b = self.p[out], self.b[out]

    def pose(self, m):
        return np.einsum("nb,bij,nj->ni", self.b, m, self.p)[:, :3]


def xform(a):
    m = np.eye(4)
    m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = a[0:3], a[3:6], a[6:9], a[9:12]
    return m


def winding(p, tris):
    out = np.zeros(len(p))
    for k in range(0, len(p), 64):
        a, b, c = (tris[None, :, i] - p[k:k + 64, None] for i in range(3))
        la, lb, lc = (np.linalg.norm(x, axis=2) for x in (a, b, c))
        top = np.einsum("ijk,ijk->ij", a, np.cross(b, c))
        low = la * lb * lc + (a * b).sum(2) * lc + (b * c).sum(2) * la + (c * a).sum(2) * lb
        out[k:k + 64] = np.arctan2(top, low).sum(1) / (2 * np.pi)
    return out


HOLDS = {"weapon": ["RightHand"], "offhand": ["LeftHand"], "shield": ["LeftHand", "LeftForeArm"]}
ROLES = {"p": 2, "k": 2, "b": 2, "s": 3}  # pikes and shields are the Guardian's, swords the Duelist's
_body = None
_props = {}


def work(job):
    """One frame: [(prop key, model, action, frame, depth mm, body part)]"""
    global _body
    row, wanted = job
    if _body is None:
        _body = Body()
    v, n = (x.astype(np.float32) for x in _body.pose(row["bones"]))
    tris = v[_body.tri]
    out = []
    name = row["id"] + ("" if row["drawn"] else " (stowed)")
    fits = [("fit", None)] if row["role"] == 2 else []
    for key, at in fits + list(row["props"].items()):
        for model in wanted.get(key, []):
            if ROLES.get(model[0], row["role"]) != row["role"]:
                continue
            if row["drawn"] and key in ("weapon", "offhand") and os.path.exists(os.path.join(ROOT, "assets", "props", model + "_dual")):
                model += "_dual"
            if model not in _props:
                _props[model] = Fitted(model, _body) if key == "fit" else prop_points(model)
            if key == "fit":
                p = _props[model].pose(_body.now)
            else:
                p = (xform(at) @ np.c_[_props[model], np.ones(len(_props[model]))].T).T[:, :3]
            p = p[((p > v.min(0)) & (p < v.max(0))).all(1)].astype(np.float32)
            if not len(p):
                out.append((key, model, name, row["i"], 0.0, "", row["drawn"]))
                continue
            d2 = (p ** 2).sum(1)[:, None] + (v ** 2).sum(1)[None] - 2 * p @ v.T
            d2 = np.maximum(d2, 0)
            near = d2.argmin(1)
            d = np.sqrt(d2[np.arange(len(p)), near])
            behind = np.einsum("ij,ij->i", p - v[near], n[near]) < 0
            if key != "fit" and (row["drawn"] or key == "shield"):
                hold = [_body.names.index(b) for b in HOLDS.get(key, [])]
                behind &= ~np.isin(_body.part[near], hold)
            pick = np.where(behind & (d > 0.002))[0]
            worst = (0.0, "")
            if len(pick):
                pick = pick[np.argsort(-d[pick])][:60]
                inside = pick[winding(p[pick], tris) > 0.5]
                if len(inside):
                    k = inside[d[inside].argmax()]
                    worst = (d[k] * 1000, _body.names[_body.part[near[k]]])
            out.append((key, model, name, row["i"], worst[0], worst[1], row["drawn"]))
    return out


def main():
    sys.path.insert(0, os.path.dirname(__file__))
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    wanted = {a[2:].split("=")[0]: a.split("=")[1].split(",") for a in sys.argv[1:] if a.startswith("--")}
    step = int(args[1]) if len(args) > 1 else 4
    rows = [json.loads(line) for line in open(args[0])]
    rows = [r for r in rows if r["i"] % step == 0 and r["props"]]
    worst = {}
    with ProcessPoolExecutor(max_workers=min(6, os.cpu_count() - 2)) as pool:
        for found in pool.map(work, [(r, wanted) for r in rows], chunksize=16):
            for key, model, act, i, depth, part, drawn in found:
                t = worst.setdefault((key, model.replace("_dual", "")), {})
                if depth >= t.get(act, (-1,))[0]:
                    t[act] = (depth, i, part, drawn)
    for (key, model), acts in sorted(worst.items()):
        print("%s %s" % (key, model))
        for act, (depth, i, part, drawn) in sorted(acts.items(), key=lambda e: -e[1][0]):
            if depth > 0:
                print("   %-20s %5.1f mm  frame %3d  %s" % (act, depth, i, part))


if __name__ == "__main__":
    main()
