"""How much of the hero's two scarf tails his own body hides, and how the stowed pike stands on his back (D211, D221).

    .\\tools\\godot.ps1 --headless --fixed-fps 60 --quit-after 12000 '--' --class-film --record=<poses.jsonl> --wear=item_t1_weapon_pike
    python tools/gear_art/tail_check.py <poses.jsonl> [step] [--hero=<hero.glb>]

Tails: a ray goes straight out of every triangle of a tail's outer face. If the next thing it leaves within 6 cm is the
body, that triangle was inside him. Prints the hidden share of each tail per action, worst first.
Pike: the air between his back and the shaft's lowest 5 cm, and how far the shaft tilts to a side.
Exits 1 if more than 3 % of a tail is ever hidden, that air is ever more than 4.5 cm or the tilt more than 12 degrees
(it stands still on his back; his own steps sway it). numpy only, a few seconds.
"""
import json
import os
import sys
from concurrent.futures import ProcessPoolExecutor

os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")  # the frames already run side by side
import numpy as np

import fit_check as fit

TAILS = [(642, 476, 1018, 566), (642, 570, 1018, 652)]  # the long one, the short one, on the 1024 px texture sheet
REACH = .06
MOST_HIDDEN, MOST_AIR, MOST_TILT = .03, .045, 12
BUTT = -.33  # its lower end, from the grip
SHAFT = .014  # half its thickness
TRUNK = ("Hips", "Spine", "Spine01", "Spine02", "LeftShoulder", "RightShoulder")
_body = None


class Body(fit.Body):
    def __init__(self, path):
        super().__init__()
        doc, blob, get, self.tri = fit.mesh(path)
        rest = get("POSITION").astype(float)
        self.pos = np.c_[rest, np.ones(len(rest))]
        self.nor = get("NORMAL").astype(float)
        self.joints = get("JOINTS_0").astype(int)
        w = get("WEIGHTS_0").astype(float)
        self.weights = w / w.sum(1, keepdims=True)
        self.part = self.joints[np.arange(len(w)), w.argmax(1)]
        sheet = get("TEXCOORD_0") * 1024
        tails = [((sheet > np.array(b[:2]) - 1) & (sheet < np.array(b[2:]) + 1)).all(1) for b in TAILS]
        self.others = self.tri[~(tails[0] | tails[1])[self.tri].any(1)]
        trunk = np.isin(self.part, [self.names.index(n) for n in TRUNK])
        self.trunk = self.others[trunk[self.others].all(1)]
        self.outer = []
        for t in tails:
            faces = self.tri[t[self.tri].all(1)]
            turn = np.cross(rest[faces[:, 1]] - rest[faces[:, 0]], rest[faces[:, 2]] - rest[faces[:, 0]])
            size = np.linalg.norm(turn, axis=1)
            out = (turn[:, 2] < -.5 * size) & (rest[faces][:, :, 1].max(1) < .645)  # above that it is under the collar
            self.outer.append((faces[out], size[out]))


def hidden(v, faces, size, tris):
    q = v[faces]
    p = q.mean(1)
    n = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    c = tris.mean(1)
    a = tris[((c > p.min(0) - .1) & (c < p.max(0) + .1)).all(1)]
    e1, e2 = a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]
    h = np.cross(n[:, None], e2[None])
    det = (e1[None] * h).sum(2)
    ok = np.abs(det) > 1e-12
    over = 1 / np.where(ok, det, 1)
    s = p[:, None] - a[None, :, 0]
    u = over * (s * h).sum(2)
    r = np.cross(s, e1[None])
    w = over * (n[:, None] * r).sum(2)
    t = over * (e2[None] * r).sum(2)
    t = np.where(ok & (u >= 0) & (w >= 0) & (u + w <= 1) & (t > .0005) & (t < REACH), t, 9.0)
    first = t.argmin(1)
    k = np.arange(len(t))
    return float(size[(t[k, first] < 9) & (det[k, first] < 0)].sum() / size.sum())


def air(prop, v, trunk):
    """Metres between the stowed shaft's lower end and the nearest place on his back."""
    at = fit.xform(prop)
    end = at[:3, 3] + np.array([BUTT, BUTT + .025, BUTT + .05])[:, None] * at[:3, 1]
    near = np.concatenate([v[trunk].reshape(-1, 3), v[trunk].mean(1)])
    return float(np.linalg.norm(near[None] - end[:, None], axis=2).min() - SHAFT)


def work(job):
    global _body
    row, path = job
    if _body is None:
        _body = Body(path)
    v, _ = _body.pose(row["bones"])
    v = v.astype(np.float32)
    tris = v[_body.others]
    away = None
    if row["role"] == 2 and not row["drawn"] and "weapon" in row["props"]:
        shaft = row["props"]["weapon"]
        away = air(shaft, v, _body.trunk), float(np.degrees(np.arctan2(shaft[3], shaft[4])))
    name = row["id"] + ("" if row["drawn"] else " (stowed)")
    return row["role"], name, row["i"], [hidden(v, f, a, tris) for f, a in _body.outer], away


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = next((a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--hero=")), os.path.join(fit.ROOT, "assets", "characters", "hero", "hero.glb"))
    step = int(args[1]) if len(args) > 1 else 4
    rows = [r for r in map(json.loads, open(args[0])) if r["i"] % step == 0 and r["role"] in (2, 3)]
    acts, away = {}, []
    with ProcessPoolExecutor(max_workers=min(6, os.cpu_count() - 2)) as pool:
        for role, name, i, parts, d in pool.map(work, [(r, path) for r in rows], chunksize=16):
            acts.setdefault((role, name), []).append(parts)
            if d is not None:
                away.append(d)
    for (role, name), parts in sorted(acts.items(), key=lambda e: -np.max(e[1])):
        parts = 100 * np.array(parts)
        print("%d %-22s long mean %3.0f%% most %3.0f%%   short mean %3.0f%% most %3.0f%%" % (role, name, parts[:, 0].mean(), parts[:, 0].max(), parts[:, 1].mean(), parts[:, 1].max()))
    most = max(np.max(p) for p in acts.values())
    print("tails: %.1f%% hidden at most, %d frames" % (100 * most, len(rows)))
    if away:
        far, tilt = np.array(away).T
        print("pike: %.1f to %.1f cm of air behind his back, %.1f on average; tilted %.0f to %.0f degrees, %.0f on average; %d frames" % (
            100 * far.min(), 100 * far.max(), 100 * far.mean(), tilt.min(), tilt.max(), tilt.mean(), len(away)))
    sys.exit(1 if most > MOST_HIDDEN or (away and (far.max() > MOST_AIR or np.abs(tilt).max() > MOST_TILT)) else 0)


if __name__ == "__main__":
    main()
