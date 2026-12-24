"""Builds armor with a shape of its own, fitted to the hero's body and head as they are in the game (D195).

    python tools/gear_art/fitted.py [guard] [cap]

A chest piece is laid over the coat: each of its points stands a chosen way outside the coat at that spot and bends
with the same bones as the coat right there, so it moves as he does. Shoulder plates follow the shoulder and the upper
arm. A helmet is let out from the hull of his hair and hangs on the head. Run it again after the body, the coat or the
hair changes. One mesh, one 512 px texture and at most 1,200 triangles each (docs/PERF_BUDGET.md). numpy and Pillow.
"""
import io
import json
import os
import struct
import sys

os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import glb
from fit_check import accessor
from outline_normals import shared

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
HERO = os.path.join(ROOT, "assets", "characters", "hero", "hero.glb")
BIG = 1024  # painted at this size, saved at half of it
INK = (38, 24, 26)
WOOD, WOOD_LIGHT, WOOD_DARK = (170, 101, 60), (212, 147, 92), (106, 60, 41)
LEATHER, LEATHER_LIGHT = (74, 44, 34), (128, 78, 54)
IRON, IRON_LIGHT, IRON_DARK = (126, 140, 150), (205, 214, 218), (78, 88, 100)
THREAD = (232, 184, 110)


# ---------------------------------------------------------------- the hero
class Hero:
    def __init__(self):
        self.doc, self.blob = glb.load(HERO)
        p = self.doc["meshes"][0]["primitives"][0]
        get = lambda k: accessor(self.doc, self.blob, p["attributes"][k])
        self.v = get("POSITION").astype(float)
        self.uv = get("TEXCOORD_0").astype(float)
        self.marks = get("TEXCOORD_1").astype(float)
        self.t = accessor(self.doc, self.blob, p["indices"]).reshape(-1, 3).astype(int)
        skin = self.doc["skins"][0]
        self.names = [self.doc["nodes"][j]["name"] for j in skin["joints"]]
        self.bind = accessor(self.doc, self.blob, skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
        self.w = np.zeros((len(self.v), len(self.names)))
        j, w = get("JOINTS_0").astype(int), get("WEIGHTS_0").astype(float)
        for k in range(4):
            np.add.at(self.w, (np.arange(len(j)), j[:, k]), w[:, k])
        self.w /= self.w.sum(1, keepdims=True)
        mid = self.uv[self.t].mean(1)
        self.coat = self.t[(mid[:, 0] < 0.606) & (mid[:, 1] < 0.41)]  # their places on the texture sheet
        self.sleeve = self.t[(mid[:, 0] < 0.33) & (mid[:, 1] > 0.41) & (mid[:, 1] < 0.61)]

    def joint(self, name):
        return np.linalg.inv(self.bind[self.names.index(name)])[:3, 3]

    def hit(self, tris, start, way):
        """The last point where each ray leaves these triangles: how far it is (0: it misses), and the bones there."""
        a, e1, e2 = self.v[tris[:, 0]], self.v[tris[:, 1]] - self.v[tris[:, 0]], self.v[tris[:, 2]] - self.v[tris[:, 0]]
        far, bones = np.zeros(len(way)), np.zeros((len(way), len(self.names)))
        for i, (o, d) in enumerate(zip(start, way)):
            p = np.cross(d, e2)
            det = (p * e1).sum(1)
            det = np.where(np.abs(det) < 1e-12, 1e-12, det)
            s = o - a
            u = (s * p).sum(1) / det
            q = np.cross(s, e1)
            w = (d * q).sum(1) / det
            r = np.where((u >= -1e-5) & (w >= -1e-5) & (u + w <= 1 + 1e-5), (e2 * q).sum(1) / det, 0)
            k = int(r.argmax())
            if r[k] > 0:
                far[i] = r[k]
                bones[i] = np.array([1 - u[k] - w[k], u[k], w[k]]) @ self.w[tris[k]]
        return far, bones


# ---------------------------------------------------------------- the piece
class Piece:
    """Sheets of points. Each corner keeps its place on the texture and its bones."""

    def __init__(self, bones):
        self.v, self.uv, self.w, self.t, self.bones = [], [], [], [], bones
        self.ink, self.line = [], 1.0  # how much of the outline's width fits here: less where boards lap closely

    def add(self, v, uv, w):
        base = len(self.v)
        self.v += [tuple(p) for p in v]
        self.uv += [tuple(p) for p in uv]
        self.w += [tuple(p) for p in w]
        self.ink += [self.line] * len(v)
        return base

    def grid(self, p, uv, w, flip=False):
        """Rows from the top down, columns to his left (+x) in front: faces outward."""
        rows, cols = p.shape[:2]
        base = self.add(p.reshape(-1, 3), np.broadcast_to(uv, (rows, cols, 2)).reshape(-1, 2), w.reshape(rows * cols, -1))
        for r in range(rows - 1):
            for c in range(cols - 1):
                a, b = base + r * cols + c, base + r * cols + c + 1
                d, e = a + cols, b + cols
                for tri in ((a, d, b), (b, d, e)):
                    self.t.append(tri[::-1] if flip else tri)

    def slab(self, p, inner, uv, w, edge, back):
        """A plate: its face, the same points `inner` for its back, and walls between them."""
        self.grid(p, uv, w)
        self.grid(inner[[0, -1]], np.array(back), w[[0, -1]], True)
        for row, flip in ((0, True), (-1, False)):
            self.grid(np.stack([p[row], inner[row]]), np.array(edge), np.stack([w[row]] * 2), flip)
        ends = [0, -1]
        for col, flip in ((0, True), (-1, False)):
            a, b = p[:, col], inner[ends, col]
            line = b[0] + (b[1] - b[0]) * np.linspace(0, 1, len(a))[:, None]
            self.grid(np.stack([a, line]).transpose(1, 0, 2), np.array(edge), np.stack([w[:, col]] * 2, 1), not flip)

    def mirror(self, start_v, start_t, names):
        """The same again on his other side, with the bones of that side."""
        swap = [names.index(n.replace("Left", "@").replace("Right", "Left").replace("@", "Right")) for n in names]
        n, base = len(self.v), len(self.v) - start_v
        self.v += [(-x, y, z) for x, y, z in self.v[start_v:n]]
        self.uv += self.uv[start_v:n]
        self.ink += self.ink[start_v:n]
        self.w += [tuple(np.array(w)[swap]) for w in self.w[start_v:n]]
        self.t += [(a + base, c + base, b + base) for a, b, c in self.t[start_t:]]

    def finished(self, crease=38.0):
        """Splits the points along hard edges. Returns points, normals, texture places, bones, outline ways, triangles."""
        v, t = np.array(self.v), np.array(self.t)
        n = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
        size = np.linalg.norm(n, axis=1)
        t, n, size = t[size > 1e-9], n[size > 1e-9], size[size > 1e-9]
        flat = n / size[:, None]
        _, at = np.unique(v.round(5), axis=0, return_inverse=True)
        at = at.ravel()
        faces = {}
        for f, tri in enumerate(t):
            for c in tri:
                faces.setdefault(at[c], []).append(f)
        keep, out_t, limit = {}, [], np.cos(np.radians(crease))
        for f, tri in enumerate(t):
            row = []
            for c in tri:
                near = np.array(faces[at[c]])
                near = near[flat[near] @ flat[f] > limit]
                m = n[near].sum(0)
                m /= np.linalg.norm(m)
                row.append(keep.setdefault((c, tuple(m.round(2))), len(keep)))
            out_t.append(row)
        own = np.array([k[0] for k in keep])
        nor = np.array([k[1] for k in keep])
        nor /= np.linalg.norm(nor, axis=1, keepdims=True)
        out_t = np.array(out_t)
        way, ok = shared(v[own], out_t)
        color = np.where(ok[:, None], way * 0.5 + 0.5, 1.0)
        color = np.concatenate([color, np.array(self.ink)[own][:, None]], 1)
        return v[own], nor, np.array(self.uv)[own], np.array(self.w)[own], color, out_t


def save(path, name, piece, im, hero=None, cut=None):
    """hero: hang it on his bones. cut: only the first `cut` triangles make a second mesh, worn under a cape."""
    v, n, uv, w, color, t = piece.finished()
    out = io.BytesIO()
    im.resize((BIG // 2, BIG // 2), Image.LANCZOS).save(out, "PNG", optimize=True)
    views, blob, acc = [], b"", []

    def put(data, kind=None, wide=None, target=34962, limits=False):
        nonlocal blob
        raw = data if isinstance(data, bytes) else data.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw)})
        if kind is None:
            blob += raw + b"\0" * (-len(raw) % 4)
            return len(views) - 1
        if target:
            views[-1]["target"] = target
        acc.append({"bufferView": len(views) - 1, "componentType": kind, "count": data.size // {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[wide], "type": wide})
        if limits:
            acc[-1]["min"], acc[-1]["max"] = data.min(0).astype(float).tolist(), data.max(0).astype(float).tolist()
        if kind == 5121:
            acc[-1]["normalized"] = True
        blob += raw + b"\0" * (-len(raw) % 4)
        return len(acc) - 1

    at = {"POSITION": put(v.astype("<f4"), 5126, "VEC3", limits=True), "NORMAL": put(n.astype("<f4"), 5126, "VEC3"),
          "TEXCOORD_0": put(uv.astype("<f4"), 5126, "VEC2"), "COLOR_0": put((color * 255).round().astype("u1"), 5121, "VEC4")}
    if hero:
        top = np.argsort(-w, 1)[:, :4]
        share = np.take_along_axis(w, top, 1)
        at["JOINTS_0"] = put(top.astype("<u2"), 5123, "VEC4")
        at["WEIGHTS_0"] = put((share / share.sum(1, keepdims=True)).astype("<f4"), 5126, "VEC4")
    meshes = [{"name": name, "primitives": [{"attributes": at, "indices": put(t.astype("<u4").ravel(), 5125, "SCALAR", 34963), "material": 0}]}]
    if cut:
        meshes.append({"name": name + "_under_cape", "primitives": [{"attributes": at, "indices": put(t[:cut].astype("<u4").ravel(), 5125, "SCALAR", 34963), "material": 0}]})
    doc = {"asset": {"version": "2.0", "generator": "Hakuyo tools/gear_art"}, "scene": 0,
           "materials": [{"name": name, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 1.0}}],
           "textures": [{"source": 0, "sampler": 0}], "samplers": [{"magFilter": 9729, "minFilter": 9987}], "meshes": meshes}
    if hero:  # the same bones in the same order, so that it hangs on his skeleton
        nodes = json.loads(json.dumps(hero.doc["nodes"]))
        body = next(i for i, x in enumerate(nodes) if "mesh" in x)
        nodes[body] = {"name": name, "mesh": 0, "skin": 0}
        if cut:
            nodes.append({"name": name + "_under_cape", "mesh": 1, "skin": 0})
            next(x for x in nodes if body in x.get("children", []))["children"].append(len(nodes) - 1)
        bind = put(hero.bind.transpose(0, 2, 1).astype("<f4"), 5126, "MAT4", None)
        doc.update(nodes=nodes, scenes=hero.doc["scenes"], skins=[{"inverseBindMatrices": bind, "joints": hero.doc["skins"][0]["joints"]}])
    else:
        doc.update(nodes=[{"mesh": 0, "name": name}], scenes=[{"nodes": [0]}])
    doc["images"] = [{"bufferView": put(out.getvalue()), "mimeType": "image/png", "name": name}]
    doc.update(accessors=acc, bufferViews=views, buffers=[{"byteLength": len(blob)}])
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text)
        f.write(struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print("%-22s %4d triangles, %4d points, %.3f..%.3f high, %.3f wide, %.3f..%.3f deep" % (
        name, len(t), len(v), v[:, 1].min(), v[:, 1].max(), np.ptp(v[:, 0]), v[:, 2].min(), v[:, 2].max()))


# ---------------------------------------------------------------- paint
class Paint:
    def __init__(self):
        self.im = Image.new("RGB", (BIG, BIG), LEATHER)
        self.rng = np.random.default_rng(7)

    def boards(self, box, color, across=False, grain=0.22, light=1.14, dark=0.74):
        """Wood or iron in a box: long streaks, lighter at the top than at the bottom."""
        x0, y0, x1, y1 = box
        w, h = x1 - x0, y1 - y0
        small = self.rng.normal(0, 1, (max(2, h // 5), max(2, w // 90)) if not across else (max(2, h // 90), max(2, w // 5)))
        small = (small - small.min()) / np.ptp(small)
        n = np.asarray(Image.fromarray((small * 255).astype("u1")).resize((w, h), Image.BICUBIC), float)[..., None] / 255 - 0.5
        run = np.linspace(light, dark, h)[:, None, None]
        self.im.paste(Image.fromarray(np.clip(np.array(color, float) * (1 + n * grain) * run, 0, 255).astype("u1")), (x0, y0))

    def lines(self, points, color, wide):
        ImageDraw.Draw(self.im).line(points, fill=color, width=wide, joint="curve")

    def rim(self, shape, iron=14, ink=5):
        """An iron edge just inside a closed outline."""
        d = ImageDraw.Draw(self.im)
        loop = shape + shape[:2]
        d.line(loop, fill=INK, width=(iron + ink) * 2, joint="curve")
        d.line(loop, fill=IRON, width=iron * 2, joint="curve")

    def stud(self, x, y, r=9, color=IRON, wide=1.0):
        """wide: how the sheet is stretched there, so that it comes out round."""
        d = ImageDraw.Draw(self.im)
        q = r * wide
        d.ellipse([x - q - 4 * wide, y - r - 4, x + q + 4 * wide, y + r + 4], fill=INK)
        d.ellipse([x - q, y - r, x + q, y + r], fill=color)
        d.ellipse([x - q * 0.6, y - r * 0.7, x + q * 0.1, y], fill=(255, 250, 235))

    def stitches(self, a, b, step=22, long=11, wide=4, color=THREAD):
        a, b = np.array(a, float), np.array(b, float)
        n = max(1, int(np.linalg.norm(b - a) / step))
        way = (b - a) / np.linalg.norm(b - a)
        for i in range(n):
            p = a + (b - a) * (i + 0.25) / n
            self.lines([tuple(p), tuple(p + way * long)], color, wide)


def place(box, u, v):
    """Shares of a box on the sheet -> texture coordinates, kept a pixel inside it."""
    x0, y0, x1, y1 = (np.array(box) + [2, 2, -2, -2]) / BIG
    return np.stack(np.broadcast_arrays(x0 + (x1 - x0) * u, y0 + (y1 - y0) * v), -1)


def ease(x, a, b):
    k = np.clip((x - a) / (b - a), 0, 1)
    return k * k * (3 - 2 * k)


# ---------------------------------------------------------------- Driftwood Guard: the chest
def guard():
    h = Hero()
    m = Piece(h.names)
    p = Paint()
    SLATS, SKIRT, SHOULDER = (0, 0, 1024, 320), (0, 330, 300, 640), (310, 330, 670, 700)
    BELT, STRAP, BUCKLE = (0, 720, 1024, 790), (0, 800, 640, 850), (680, 330, 800, 450)
    EDGE, DARK = [(690 + 20) / BIG, (470 + 20) / BIG], [(750 + 20) / BIG, (470 + 20) / BIG]
    d = ImageDraw.Draw(p.im)
    d.rectangle([690, 470, 735, 515], fill=IRON)
    d.rectangle([750, 470, 795, 515], fill=WOOD_DARK)

    arms = [i for i, n in enumerate(h.names) if "Arm" in n or "Hand" in n]

    def on_coat(deg, y, out, even=False):
        """Points `out` metres outside the coat, at an angle round him (0 = front, 90 = his left)."""
        deg, y, out = (np.asarray(x, float) for x in np.broadcast_arrays(deg, y, out))
        a = np.radians(deg.ravel())
        way = np.stack([np.sin(a), np.zeros_like(a), np.cos(a)], 1)
        start = np.stack([np.zeros_like(a), y.ravel(), np.full_like(a, 0.02)], 1)
        far, bones = h.hit(h.coat, start, way)
        for _ in range(20):  # the armhole: as wide as the coat right under it
            gap = far == 0
            if not gap.any():
                break
            start[gap, 1] -= 0.006
            far[gap], bones[gap] = h.hit(h.coat, start[gap], way[gap])
        start[:, 1] = y.ravel()
        if even:  # a whole ring: no creases of the coat show in it
            ring = far[:-1]
            for _ in range(4):
                ring = np.maximum((np.roll(ring, 1) + 2 * ring + np.roll(ring, -1)) / 4, far[:-1] * 0.99)
            far = np.append(ring, ring[0])
            for _ in range(4):  # nor does one point pull further than its neighbours
                b = bones[:-1]
                b = (np.roll(b, 1, 0) + 2 * b + np.roll(b, -1, 0)) / 4
                bones = np.concatenate([b, b[:1]])
        # the coat's sides are sewn to the arms. The thick front stays on the trunk; the thin sides and back go with it
        free = 1 - ease(np.abs((deg.ravel() + 180) % 360 - 180), 45, 80)
        loose = bones[:, arms].sum(1) * free
        bones[:, arms] *= (1 - free)[:, None]
        up = ease(y.ravel(), 0.48, 0.60)
        bones[:, h.names.index("Spine02")] += loose * (1 - up)
        bones[:, h.names.index("Spine")] += loose * up
        q = start + way * (far + out.ravel())[:, None]
        return q.reshape(deg.shape + (3,)), bones.reshape(deg.shape + (-1,))

    # -- four boards round the chest, each lapping over the next; thin behind, where the scarf's tails hang
    turn = np.concatenate([np.linspace(-180, -60, 9)[:-1], np.linspace(-60, 60, 13), np.linspace(60, 180, 9)[1:]])
    side = np.abs(turn)
    top = 0.556 + 0.104 * (1 - ease(side, 34, 58)) + 0.098 * ease(side, 118, 146)
    bulk = 0.15 + 0.85 * (1 - ease(side, 48, 100))
    ROWS = 3
    m.line = 0.45
    pts, bones, uvs = [], [], []
    level = [0.70, 0.604, 0.541, 0.474]
    for k in range(ROWS):
        for s, out, at in ((k / ROWS, 0.008, 0.02), ((k + 1) / ROWS, 0.034, 0.90), ((k + 1) / ROWS, 0.010, 0.98)):
            y = np.minimum(top, level[round(s * ROWS)])
            q, b = on_coat(turn, y, 0.003 + (out - 0.003) * bulk * (0.62 if k == 0 else 1.0), True)
            pts.append(q), bones.append(b), uvs.append(place(SLATS, (turn + 180) / 360, (k + at) / ROWS))
    m.grid(np.array(pts), np.array(uvs), np.array(bones))
    tall = (SLATS[3] - SLATS[1]) // ROWS
    for k in range(ROWS):
        y = SLATS[1] + k * tall
        p.boards((0, y, 1024, y + tall), WOOD)
        p.lines([(0, y + tall * 0.80), (1024, y + tall * 0.80)], WOOD_LIGHT, 7)
        p.lines([(0, y + tall * 0.92), (1024, y + tall * 0.92)], INK, 9)
        p.lines([(0, y + 4), (1024, y + 4)], WOOD_DARK, 12)
        for i in range(14):  # each board is nailed on, and split here and there
            x = (i + 0.5 + 0.25 * (k % 2)) * 1024 / 14
            if k == ROWS - 1 or not (44 < abs(x / 1024 * 360 - 180) < 145):  # not on the slant of the armhole
                p.stud(x, y + tall * 0.46, 6)
        for x in self_cracks(k):
            p.lines([(x, y + tall * 0.25), (x + 46, y + tall * 0.32), (x + 80, y + tall * 0.28)], WOOD_DARK, 4)

    # -- the belt
    ring = np.linspace(-180, 180, 25)
    b_out = 0.004 + 0.022 * (1 - ease(np.abs(ring), 100, 140))
    rows = [on_coat(ring, y, o, True) for y, o in ((0.484, b_out * 0.3), (0.482, b_out), (0.440, b_out), (0.438, b_out * 0.2))]
    m.grid(np.array([r[0] for r in rows]), np.array([place(BELT, (ring + 180) / 360, v) for v in (0.0, 0.06, 0.94, 1.0)]), np.array([r[1] for r in rows]))
    p.boards(BELT, LEATHER, grain=0.1, light=1.35, dark=0.8)
    for y in (BELT[1] + 9, BELT[3] - 10):
        p.lines([(0, y), (1024, y)], INK, 8)
    for y in (BELT[1] + 20, BELT[3] - 21):
        p.stitches((0, y), (1024, y), 26, 13, 4, LEATHER_LIGHT)

    # -- the strap from his right shoulder to his left hip
    m.line = 0.35
    k = np.append(np.linspace(0, 1, 9), 1.10)  # its end goes in behind the belt
    mid_a, mid_y = -30 + 66 * k, 0.664 - 0.176 * k
    off = np.append(np.full(9, 0.039), 0.018)
    lean = np.array([[-9.0, -0.0115], [9.0, 0.0115]])
    rows = [on_coat(mid_a + s * lean[1, 0], mid_y + s * lean[1, 1], o) for s, o in ((1, off * 0.6), (1, off), (-1, off), (-1, off * 0.6))]
    m.grid(np.array([r[0] for r in rows]), np.array([place(STRAP, k / 1.10, v) for v in (0.0, 0.05, 0.95, 1.0)]), np.array([r[1] for r in rows]))
    p.boards(STRAP, LEATHER_LIGHT, grain=0.12, light=1.2, dark=0.85)
    for y in (STRAP[1] + 7, STRAP[3] - 8):
        p.lines([(0, y), (640, y)], INK, 7)
    for y in (STRAP[1] + 14, STRAP[3] - 15):
        p.lines([(0, y), (640, y)], WOOD_LIGHT, 4)

    # -- the buckle
    a = np.array([-13.0, -5.0, 5.0, 13.0])
    face = [on_coat(a, y, 0.034) for y in (0.492, 0.430)]
    low = [on_coat(a, y, 0.020) for y in (0.492, 0.430)]
    m.slab(np.array([f[0] for f in face]), np.array([f[0] for f in low]), np.array([place(BUCKLE, np.linspace(0, 1, 4), v) for v in (0.0, 1.0)]),
           np.array([f[1] for f in face]), EDGE, DARK)
    x0, y0, x1, y1 = BUCKLE
    p.boards(BUCKLE, IRON, grain=0.08, light=1.25, dark=0.85)
    d.rectangle([x0 + 28, y0 + 26, x1 - 28, y1 - 26], fill=INK)
    d.rectangle([x0 + 35, y0 + 33, x1 - 35, y1 - 33], fill=LEATHER_LIGHT)
    d.rectangle([x0 + 50, y0 + 54, x1 - 18, y0 + 66], fill=IRON_LIGHT)

    m.line = 0.7
    # -- six plates hang from the belt, open in front and behind so that he can run
    for mid, half, up, down, o0, o1 in ((29, 25, 0.450, 0.318, 0.012, 0.062), (85, 25, 0.450, 0.326, 0.008, 0.050), (146, 24, 0.430, 0.322, 0.004, 0.052)):
        for sign in (1, -1):
            u = np.linspace(-1, 1, 4)
            pts, bones, uvs, ins = [], [], [], []
            for s, o, at in ((0.0, 0.0, 0.0), (0.5, 0.55, 0.47), (0.5, 0.25, 0.52), (1.0, 1.0, 1.0)):
                y = up + (down - up) * s
                wide = half * (0.90 + 0.12 * s)
                y = np.where(np.abs(u) > 0.9, y + (0.013 if s == 1.0 else 0.0), y)  # cut corners
                q, b = on_coat(sign * mid + u * wide, y, o0 + (o1 - o0) * o)
                pts.append(q), bones.append(b), uvs.append(place(SKIRT, (u + 1) / 2, at))
                ins.append(on_coat(sign * mid + u * wide, y, np.maximum(o0 + (o1 - o0) * o - 0.010, 0.001))[0])
            m.slab(np.array(pts), np.array(ins), np.array(uvs), np.array(bones), EDGE, DARK)
    x0, y0, x1, y1 = SKIRT
    half_y = y0 + (y1 - y0) // 2
    p.boards((x0, y0, x1, half_y), WOOD, True, light=0.80, dark=0.95)
    p.boards((x0, half_y, x1, y1), WOOD, True)
    for i in (1, 2):
        x = x0 + (x1 - x0) * i // 3
        p.lines([(x, y0), (x, y1)], WOOD_DARK, 9)
        p.lines([(x + 7, half_y + 14), (x + 7, y1)], WOOD_LIGHT, 4)
    p.lines([(x0, half_y - 4), (x1, half_y - 4)], INK, 14)
    p.lines([(x0, half_y - 16), (x1, half_y - 16)], IRON, 14)
    p.rim([(x0, half_y - 40), (x0, y1 - 44), (x0 + 50, y1), (x1 - 50, y1), (x1, y1 - 44), (x1, half_y - 40)], 17, 6)
    p.lines([(x0 + 60, y1 - 14), (x1 - 60, y1 - 14)], IRON_LIGHT, 6)
    c = (x0 + x1) // 2
    for s in (-1, 1):  # a cross of hemp cord
        p.lines([(c - s * 30, half_y + 36), (c + s * 30, half_y + 92)], INK, 18)
        p.lines([(c - s * 30, half_y + 36), (c + s * 30, half_y + 92)], THREAD, 9)

    body = len(m.t)
    # -- the shoulder plates: three boards each, standing off the arm
    start_v, start_t = len(m.v), len(m.t)
    root, elbow = h.joint("LeftArm"), h.joint("LeftForeArm")
    arm = (elbow - root) / np.linalg.norm(elbow - root)
    out = np.cross(np.array([0.0, 0, 1]), arm)
    out = out * np.sign(out[0])
    fore = np.cross(arm, out) * np.sign(np.cross(arm, out)[2])
    u = np.linspace(-1, 1, 6)
    pts, ins, uvs, bones = [], [], [], []
    follow = np.zeros(len(h.names))
    LAMES = 3
    m.line = 0.6
    for k in range(LAMES):
        for s, step, at in ((k / LAMES, 0.0, 0.02), ((k + 1) / LAMES, 0.015, 0.93), ((k + 1) / LAMES, 0.0, 0.99)):
            along = -0.074 + 0.176 * s
            wide = 0.088 + 0.026 * s
            lift = 0.070 + 0.072 * s + step - 0.036 * np.abs(u) ** 2.2
            end = np.where(np.abs(u) > 0.9, -0.014 if s == 1.0 else 0.0, 0.0)
            q = root + arm * (along + end)[:, None] + fore * (u * wide)[:, None] + out * lift[:, None]
            pts.append(q), ins.append(q - out * 0.013), uvs.append(place(SHOULDER, (u + 1) / 2, (k + at) / LAMES))
            f = follow.copy()
            f[h.names.index("LeftShoulder")], f[h.names.index("LeftArm")] = 0.45 - 0.15 * s, 0.55 + 0.15 * s
            bones.append(np.tile(f, (len(u), 1)))
    pts, ins, uvs, bones = (np.array(x)[:, ::-1] for x in (pts, ins, uvs, bones))
    m.slab(pts, ins, uvs, bones, EDGE, DARK)
    m.mirror(start_v, start_t, h.names)
    x0, y0, x1, y1 = SHOULDER
    tall = (y1 - y0) / LAMES
    for k in range(LAMES):
        a = int(y0 + k * tall), int(y0 + (k + 1) * tall)
        p.boards((x0, a[0], x1, a[1]), WOOD)
        p.lines([(x0, a[1] - 20), (x1, a[1] - 20)], IRON, 18)
        p.lines([(x0, a[1] - 26), (x1, a[1] - 26)], IRON_LIGHT, 5)
        p.lines([(x0, a[1] - 34), (x1, a[1] - 34)], INK, 6)
        p.lines([(x0, a[1] - 5), (x1, a[1] - 5)], INK, 9)
        for q in (0.2, 0.8):
            p.stud(x0 + (x1 - x0) * q, a[0] + tall * 0.38, 9)
    for x in (x0, x1):
        p.lines([(x, y0), (x, y1)], INK, 40)
        p.lines([(x, y0), (x, y1)], IRON, 28)
    p.im = p.im.filter(ImageFilter.GaussianBlur(0.8))
    save(os.path.join(ROOT, "assets", "props", "fit_driftwood_guard", "fit_driftwood_guard.glb"), "fit_driftwood_guard", m, p.im, h, body)
    return p.im


def self_cracks(k):
    return [(137 + 311 * k + 401 * i) % 940 for i in range(3)]


# ---------------------------------------------------------------- Driftwood Cap: the helmet
class Hull:
    """How far his hair and ears reach, smoothed: from the middle of the head (dome), and level at a height (ring)."""
    C = np.array([0.0, 0.99, -0.010])

    def __init__(self, h):
        t = h.t[(h.marks[h.t, 1] > 0.5).all(1)]
        share = np.array([(i, j, 3 - i - j) for i in range(4) for j in range(4 - i)]) / 3.0
        p = np.einsum("kc,tcj->tkj", share, h.v[t]).reshape(-1, 3)
        ears = h.v[(h.w.argmax(1) == h.names.index("Head")) & (np.abs(h.v[:, 0]) > 0.2)]
        p = np.concatenate([p, ears]) - self.C
        p = np.concatenate([p, p * [-1, 1, 1]])  # the same on both sides
        r = np.linalg.norm(p, axis=1)
        self.az, self.el, self.y = np.arange(-180, 181, 6.0), np.arange(-60, 91, 6.0), np.arange(0.74, 1.07, 0.01)
        a, e = np.meshgrid(np.radians(self.az), np.radians(self.el))
        way = np.stack([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)], -1)
        near = (way.reshape(-1, 3) @ (p / r[:, None]).T) > np.cos(np.radians(8.0))
        self.dome = self.soft(np.where(near, r, 0).max(1).reshape(a.shape))
        level, turn = np.hypot(p[:, 0], p[:, 2]), np.degrees(np.arctan2(p[:, 0], p[:, 2]))
        self.ring = np.zeros((len(self.y), len(self.az)))
        for j, az in enumerate(self.az):
            by = np.abs((turn - az + 180) % 360 - 180) < 7
            for i, y in enumerate(self.y):
                k = by & (np.abs(p[:, 1] + self.C[1] - y) < 0.014)
                self.ring[i, j] = level[k].max() if k.any() else 0
        self.ring = self.soft(self.ring)

    @staticmethod
    def soft(g):
        out = g
        for _ in range(3):
            q = np.pad(out, ((1, 1), (0, 0)), "edge")
            q = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
            q[:, 1:-1] = (q[:, :-2] + 2 * q[:, 1:-1] + q[:, 2:]) / 4
            q[:, 0] = q[:, -1] = (q[:, 1] + 2 * q[:, 0] + q[:, -2]) / 4
            out = np.maximum(q, g * 0.985)
        return out

    @staticmethod
    def read(g, rows, cols, r, c):
        r, c = np.broadcast_arrays(np.asarray(r, float), (np.asarray(c, float) + 180) % 360 - 180)
        i = np.clip((r - rows[0]) / (rows[1] - rows[0]), 0, len(rows) - 1.001)
        j = np.clip((c - cols[0]) / (cols[1] - cols[0]), 0, len(cols) - 1.001)
        a, b = i.astype(int), j.astype(int)
        f, k = i - a, j - b
        return (g[a, b] * (1 - k) + g[a, b + 1] * k) * (1 - f) + (g[a + 1, b] * (1 - k) + g[a + 1, b + 1] * k) * f

    def over(self, az, el, out):
        r = self.read(self.dome, self.el, self.az, el, az) + out
        a, e = np.radians(np.broadcast_arrays(np.asarray(az, float), np.asarray(el, float)))
        return self.C + np.stack([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)], -1) * r[..., None]

    def round(self, az, y, out, above=False):
        az, y = np.broadcast_arrays(np.asarray(az, float), np.asarray(y, float))
        r = self.read(self.ring, self.y, self.az, y, az)
        if above:  # nothing gets narrower on the way down
            for up in np.arange(0.01, 0.2, 0.01):
                r = np.where(y + up < above, np.maximum(r, self.read(self.ring, self.y, self.az, y + up, az)), r)
        a = np.radians(az)
        r = r + out
        return np.stack([np.sin(a) * r, y, np.cos(a) * r + self.C[2]], -1)


def cap():
    h = Hero()
    hull = Hull(h)
    m = Piece(["Head"])
    p = Paint()
    d = ImageDraw.Draw(p.im)
    BOWL, BAND, KEEL = (0, 0, 1024, 420), (0, 430, 1024, 520), (0, 530, 1024, 590)
    NECK, CHEEK = (0, 600, 640, 900), (660, 600, 860, 900)
    EDGE, DARK = [905 / BIG, 625 / BIG], [965 / BIG, 625 / BIG]
    d.rectangle([880, 600, 930, 650], fill=IRON)
    d.rectangle([940, 600, 990, 650], fill=WOOD_DARK)
    one = lambda q: np.ones(q.shape[:2] + (1,))

    # -- the brim's lower edge: high over the face with a point between the brows, low behind
    def brim(az):
        s = np.abs((np.asarray(az, float) + 180) % 360 - 180)
        return 1.006 - 0.050 * ease(s, 25, 85) - 0.020 * ease(s, 85, 150) - 0.018 * (1 - ease(s, 0, 17))

    WIDE = 0.052
    ring = np.concatenate([np.linspace(-180, -24, 10)[:-1], [-24, -16, -8, 0, 8, 16, 24], np.linspace(24, 180, 10)[1:]])

    # -- the bowl: boat planks, from the top down to the band
    rim = np.degrees(np.arcsin(np.clip((brim(ring) + WIDE - 0.012 - hull.C[1]) / 0.27, -1, 1)))
    share = np.array([1.0, 0.86, 0.66, 0.44, 0.22, 0.0])
    el = rim + (90 - rim) * share[:, None]
    q = hull.over(np.broadcast_to(ring, el.shape), el, 0.010 + 0.012 * np.sin(np.pi * np.clip(share, 0, 1))[:, None])
    m.grid(q, place(BOWL, (ring + 180) / 360, np.array([0, 0.14, 0.34, 0.56, 0.78, 1.0])[:, None]), one(q))
    x0, y0, x1, y1 = BOWL
    p.boards(BOWL, WOOD, True, grain=0.26, light=1.12, dark=0.86)
    for i in range(12):
        x = x0 + (x1 - x0) * (i + 0.5) / 12
        p.lines([(x, y0), (x, y1)], INK, 9)
        p.lines([(x + 9, y0 + 90), (x + 9, y1)], WOOD_LIGHT, 5)
        if abs(x - 42 - 512) > 60:
            p.stud(x - 42, y1 - 74, 12, wide=0.56)
    p.lines([(x0, y1 - 18), (x1, y1 - 18)], WOOD_DARK, 36)

    # -- the iron band round the brow
    low = brim(ring)
    rows = [hull.round(ring, low + WIDE, 0.004), hull.round(ring, low + WIDE - 0.004, 0.024), hull.round(ring, low + 0.004, 0.028), hull.round(ring, low, 0.004)]
    m.grid(np.array(rows), np.array([place(BAND, (ring + 180) / 360, v) for v in (0.0, 0.08, 0.92, 1.0)]), one(np.array(rows)))
    p.boards(BAND, IRON, grain=0.10, light=1.22, dark=0.80)
    for y, c, w in ((BAND[1] + 4, INK, 8), (BAND[3] - 5, INK, 9), (BAND[1] + 14, IRON_LIGHT, 7)):
        p.lines([(0, y), (1024, y)], c, w)
    for i in range(12):
        if i != 6:
            p.stud(1024 * i / 12, (BAND[1] + BAND[3]) // 2 + 4, 15, IRON_LIGHT, 0.34)

    # -- a bronze boss on the brow
    BOSS = (1000, 620)
    at = hull.round(np.array([0.0]), brim(0) + 0.036, 0.024)[0]
    a = np.linspace(0, 2 * np.pi, 9)
    q = np.stack([at + np.stack([np.cos(a) * r, np.sin(a) * r, np.full_like(a, z)], 1) for r, z in ((0.0, 0.020), (0.015, 0.016), (0.024, 0.0))])
    m.grid(q, np.array([[(BOSS[0]) / BIG, (BOSS[1] - 14 + 20 * k) / BIG] for k in range(3)])[:, None], one(q))
    d.rectangle([992, 600, 1023, 615], fill=(244, 196, 120))
    d.rectangle([992, 615, 1023, 650], fill=(204, 138, 70))

    # -- the keel over the crown, like a boat's, rising to a prow in front
    k = np.linspace(0, 1, 15)
    path = 24 + (180 - 24 - 4) * k  # degrees up from the front, over the top and down behind
    az, up = np.where(path > 90, 180.0, 0.0), np.where(path > 90, 180 - path, path)
    foot = hull.over(az, up, 0.010 + 0.012 * np.sin(np.pi * np.clip((up - 10) / 80, 0, 1)))
    out = foot - hull.C
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    high = 0.014 + 0.010 * np.sin(np.pi * np.clip(k * 1.1, 0, 1)) ** 0.7 + 0.022 * np.exp(-((k - 0.07) / 0.07) ** 2)
    high[0] = 0.018
    lean = np.zeros_like(foot)
    lean[:, 1:] = np.stack([0.022 * np.exp(-((k - 0.07) / 0.07) ** 2)] * 2, 1) * [0.2, 1.0]
    half = 0.030 - 0.010 * k
    X = np.array([1.0, 0, 0])
    rows = [foot - X * half[:, None] - out * 0.012, foot - X * (half * 0.62)[:, None] + out * high[:, None] + lean,
            foot + X * (half * 0.62)[:, None] + out * high[:, None] + lean, foot + X * half[:, None] - out * 0.012]
    q = np.array(rows)
    m.grid(q, np.array([place(KEEL, k, v) for v in (0.0, 0.3, 0.7, 1.0)]), one(q))
    cut = q[:, 0]
    m.grid(np.array([[cut[1], cut[2]], [cut[0], cut[3]]]), np.array(EDGE), np.ones((2, 2, 1)))
    p.boards(KEEL, IRON, grain=0.10, light=1.0, dark=1.0)
    y0, y1 = KEEL[1], KEEL[3]
    p.lines([(0, y0 + 18), (1024, y0 + 18)], IRON_DARK, 5)
    p.lines([(0, y1 - 18), (1024, y1 - 18)], IRON_DARK, 5)
    p.lines([(0, (y0 + y1) // 2), (1024, (y0 + y1) // 2)], IRON_LIGHT, 7)
    for i in range(7):
        p.stud(70 + i * 146, (y0 + y1) // 2, 7, IRON_LIGHT)

    # -- the neck guard: three boards from ear to ear, each standing further out; its front corners turn outward
    m.line = 0.6
    turn = np.linspace(86, 274, 15)
    edge = np.minimum(turn - 86, 274 - turn)
    LAMES = 3
    pts, uvs = [], []
    for j in range(LAMES):
        for s, o, at in ((j / LAMES, 0.004, 0.02), ((j + 1) / LAMES, 0.018, 0.92), ((j + 1) / LAMES, 0.004, 0.99)):
            y = brim(turn) + 0.014 - (0.138 - 0.030 * (1 - ease(edge, 0, 30))) * s
            flare = 0.010 + 0.014 * s + o * ease(edge, -4, 16) + 0.008 * (1 - ease(edge, 0, 20))
            pts.append(hull.round(turn, y, flare, above=0.96)), uvs.append(place(NECK, (turn - 86) / 188, (j + at) / LAMES))
    pts = np.array(pts)
    m.slab(pts, pts - pts_out(pts, hull.C) * 0.012, np.array(uvs), one(pts), EDGE, DARK)
    x0, y0, x1, y1 = NECK
    tall = (y1 - y0) // LAMES
    for j in range(LAMES):
        a = y0 + j * tall
        p.boards((x0, a, x1, a + tall), WOOD)
        p.lines([(x0, a + tall - 18), (x1, a + tall - 18)], IRON, 16)
        p.lines([(x0, a + tall - 23), (x1, a + tall - 23)], IRON_LIGHT, 5)
        p.lines([(x0, a + tall - 30), (x1, a + tall - 30)], INK, 6)
        p.lines([(x0, a + tall - 5), (x1, a + tall - 5)], INK, 9)
        for i in range(7):  # hemp cord ties each board to the one above
            x = x0 + (x1 - x0) * (i + 0.5) / 7
            for s in (-1, 1):
                p.lines([(x + s * 11, a + 14), (x + s * 11, a + 44)], INK, 15)
                p.lines([(x + s * 11, a + 14), (x + s * 11, a + 44)], THREAD, 8)

    # -- the cheek guards, down past his ears
    for sign in (1, -1):
        u = np.linspace(0, 1, 4)
        pts, uvs = [], []
        for s, near, far in ((0.0, 58, 92), (0.55, 60, 90), (1.0, 68, 82)):
            az = near + (far - near) * u
            y = brim(75) + 0.012 - 0.165 * s + (0.0 if s < 1 else 0.020 * np.abs(u - 0.5) * 2)
            pts.append(hull.round(sign * az, y, 0.012 + 0.006 * np.sin(np.pi * u), above=0.96)), uvs.append(place(CHEEK, u, s))
        pts, uvs = np.array(pts), np.array(uvs)
        if sign < 0:
            pts, uvs = pts[:, ::-1], uvs[:, ::-1]
        m.slab(pts, pts - pts_out(pts, hull.C) * 0.011, uvs, one(pts), EDGE, DARK)
    x0, y0, x1, y1 = CHEEK
    p.boards(CHEEK, WOOD)
    for i in (1, 2):
        y = y0 + (y1 - y0) * i // 3
        p.lines([(x0, y + 7), (x1, y - 7)], INK, 34)
        p.lines([(x0, y + 7), (x1, y - 7)], IRON, 22)
        p.lines([(x0, y + 1), (x1, y - 13)], IRON_LIGHT, 5)
    p.rim([(x0, y0), (x0, y1), (x1, y1), (x1, y0)], 15, 6)
    p.im = p.im.filter(ImageFilter.GaussianBlur(0.8))
    save(os.path.join(ROOT, "assets", "props", "hlm_driftwood_cap", "hlm_driftwood_cap.glb"), "hlm_driftwood_cap", m, p.im)
    return p.im


def pts_out(p, c):
    """Level ways out from the middle of the head."""
    d = (p - c) * [1, 0, 1]
    return d / np.linalg.norm(d, axis=-1, keepdims=True)


if __name__ == "__main__":
    pick = sys.argv[1:] or ["guard", "cap"]
    for name in pick:
        picture = globals()[name]()
        if os.environ.get("SHEET"):
            picture.save(os.environ["SHEET"])
