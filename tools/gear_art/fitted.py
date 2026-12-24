"""Builds armor with a shape of its own, fitted to the hero's body and head as they are in the game (D195).

    python tools/gear_art/fitted.py [name of a piece ...]     (all of them without a name; the list is PIECES, at the end)

A chest piece is laid over the coat: each of its points stands a chosen way outside the coat at that spot and bends
with the same bones as the coat right there, so it moves as he does. Shoulder plates follow the shoulder and the upper
arm. A helmet is let out from the hull of his hair and hangs on the head. Run it again after the body, the coat or the
hair changes. One mesh, one 512 px texture and at most 1,200 triangles each (docs/PERF_BUDGET.md). numpy and Pillow.
The shapes of a set are in its function, its colours in its Look; Driftwood's are the ones Lior approved (D214).
"""
import io
import json
import os
import struct
import sys
from concurrent.futures import ProcessPoolExecutor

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


class Look:
    """A set's colours, each from light to dark: its boards (or cloth), its rims, its leather (or sash) and its stones."""

    def __init__(self, board, rim, leather, thread, gem=((255, 240, 214), (206, 140, 70), (150, 92, 44)), trim=False, cracks=False, waves=False):
        self.board_light, self.board, self.board_dark = board
        self.rim_light, self.rim, self.rim_dark = rim
        self.leather_light, self.leather = leather
        self.thread, self.gem = thread, gem
        self.trim, self.cracks, self.waves = trim, cracks, waves  # rimmed boards, mended with gold, sea waves


IRON = ((205, 214, 218), (126, 140, 150), (78, 88, 100))
GOLD = ((255, 232, 164), (232, 172, 72), (158, 100, 44))
DRIFTWOOD = Look(((212, 147, 92), (170, 101, 60), (106, 60, 41)), IRON, ((128, 78, 54), (74, 44, 34)), (232, 184, 110))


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
        self.sky, self.lift = [], 0.0  # how far the light sees a point as turned up, so an upright crest isn't lost in shade

    def add(self, v, uv, w):
        base = len(self.v)
        self.v += [tuple(p) for p in v]
        self.uv += [tuple(p) for p in uv]
        self.w += [tuple(p) for p in w]
        self.ink += [self.line] * len(v)
        self.sky += [self.lift] * len(v)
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

    def join(self, other, sides, names):
        """Takes in a piece made for his left side: there (1), on his right (-1) or on both."""
        for side in sides:
            start_v, start_t = len(self.v), len(self.t)
            self.v += other.v
            self.uv += other.uv
            self.w += other.w
            self.ink += other.ink
            self.sky += other.sky
            self.t += [(a + start_v, b + start_v, c + start_v) for a, b, c in other.t]
            if side < 0:
                self.v[start_v:] = [(-x, y, z) for x, y, z in other.v]
                self.t[start_t:] = [(a, c, b) for a, b, c in self.t[start_t:]]
                swap = [names.index(n.replace("Left", "@").replace("Right", "Left").replace("@", "Right")) for n in names]
                self.w[start_v:] = [tuple(np.array(w)[swap]) for w in other.w]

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
        nor[:, 1] += np.array(self.sky)[own]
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
    def __init__(self, look):
        self.look = look
        self.im = Image.new("RGB", (BIG, BIG), look.leather)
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
        d.line(loop, fill=self.look.rim, width=iron * 2, joint="curve")

    def stud(self, x, y, r=9, color=None, wide=1.0):
        """wide: how the sheet is stretched there, so that it comes out round."""
        d = ImageDraw.Draw(self.im)
        q = r * wide
        d.ellipse([x - q - 4 * wide, y - r - 4, x + q + 4 * wide, y + r + 4], fill=INK)
        d.ellipse([x - q, y - r, x + q, y + r], fill=color or self.look.rim)
        d.ellipse([x - q * 0.6, y - r * 0.7, x + q * 0.1, y], fill=(255, 250, 235))

    def stitches(self, a, b, step=22, long=11, wide=4, color=None):
        a, b = np.array(a, float), np.array(b, float)
        n = max(1, int(np.linalg.norm(b - a) / step))
        way = (b - a) / np.linalg.norm(b - a)
        for i in range(n):
            p = a + (b - a) * (i + 0.25) / n
            self.lines([tuple(p), tuple(p + way * long)], color or self.look.thread, wide)

    def seam(self, points):
        """A crack mended with gold."""
        self.lines(points, INK, 13)
        self.lines(points, GOLD[1], 7)
        self.lines(points, GOLD[0], 3)

    def wave(self, x, y, size):
        """A breaking wave."""
        a = np.linspace(0, 2.3 * np.pi, 26)
        r = (6 + 30 * a / a[-1]) * size
        curl = [(x + 14 * size + np.cos(t + 1.9) * q, y - np.sin(t + 1.9) * q * 0.8) for t, q in zip(a, r)]
        swell = [(x - 80 * size + 160 * size * k, y + (30 - 14 * np.sin(k * 6.3)) * size) for k in np.linspace(0, 1, 16)]
        for line in (curl, swell):
            self.lines(line, INK, int(17 * size))
            self.lines(line, self.look.thread, int(9 * size))

    def leaf(self, x, y, size):
        k = np.linspace(0, 1, 12)
        half = np.sin(np.pi * k ** 0.8) * size * 0.30
        a, b = np.array([x + size * 0.42, y - size * 0.42]), np.array([x - size * 0.42, y + size * 0.42])
        way = np.array([0.7071, 0.7071])
        line = a + (b - a) * k[:, None]
        shape = [tuple(q) for q in np.concatenate([line + way * half[:, None], (line - way * half[:, None])[::-1]])]
        d = ImageDraw.Draw(self.im)
        d.polygon(shape, fill=self.look.gem[0])
        d.polygon([tuple(q) for q in np.concatenate([line + way * half[:, None], line[::-1]])], fill=self.look.gem[1])
        self.lines(shape + shape[:2], INK, 7)
        self.lines([tuple(a), tuple(b)], self.look.gem[2], 4)

    def blade(self, box):
        """The face of a wing or a horn: bright on one side of the ridge, deep on the other, dark at the edges."""
        x0, y0, x1, y1 = box
        mid = (y0 + y1) // 2
        self.boards((x0, y0, x1, mid), self.look.rim_light, grain=0.04, light=1.0, dark=0.96)
        self.boards((x0, mid, x1, y1), self.look.rim, grain=0.04, light=1.02, dark=0.9)
        for y in (y0 + 7, y1 - 8):
            self.lines([(x0, y), (x1, y)], self.look.rim_dark, 15)


def place(box, u, v):
    """Shares of a box on the sheet -> texture coordinates, kept a pixel inside it."""
    x0, y0, x1, y1 = (np.array(box) + [2, 2, -2, -2]) / BIG
    return np.stack(np.broadcast_arrays(x0 + (x1 - x0) * u, y0 + (y1 - y0) * v), -1)


def ease(x, a, b):
    k = np.clip((x - a) / (b - a), 0, 1)
    return k * k * (3 - 2 * k)


# ---------------------------------------------------------------- shapes that several pieces share
def facing(p, away):
    """True when a sheet of points shows its back to `away` (a way out for each point): it has to be turned over."""
    n = np.cross(p[1:, :-1] - p[:-1, :-1], p[:-1, 1:] - p[:-1, :-1])
    return (n * np.broadcast_to(away, p.shape)[:-1, :-1]).sum() < 0


def wing(m, mid, half, across, out, ridge, box, w):
    """A pointed blade along the line `mid`: sharp at both edges, with a ridge that stands out in the middle."""
    half, ridge = np.asarray(half, float)[:, None], np.asarray(ridge, float)[:, None]
    p = np.stack([mid + across * half, mid + out * ridge, mid - across * half])
    p[:, -1] = mid[-1]  # one point, or its outline forks
    k = np.linspace(0, 1, len(mid))
    uv = np.stack([place(box, k, v) for v in (0.04, 0.5, 0.96)])
    m.lift = 0.9
    w = np.broadcast_to(w, (3, len(mid), np.shape(w)[-1]))
    turned = facing(p, out)
    m.grid(p, uv, w, turned)
    m.grid(p[[0, 2]], uv[[0, 2]], w[[0, 2]], not turned)
    m.lift = 0.0


def spike(m, line, wide, deep, side, out, box, w):
    """A pointed horn with four faces, so that it shows from every way. The two sizes are its half widths."""
    wide, deep = np.asarray(wide, float)[:, None], np.asarray(deep, float)[:, None]
    p = np.stack([line + side * wide, line + out * deep, line - side * wide, line - out * deep, line + side * wide])
    k = np.linspace(0, 1, len(line))
    uv = np.stack([place(box, k, v) for v in (0.10, 0.42, 0.90, 0.58, 0.10)])
    m.grid(p, uv, np.broadcast_to(w, (5, len(line), len(w))), facing(p, p - line))


def jewel(m, p, at, up, side, out, high, wide, w, swatches, rim, setting=1.45):
    """A stone cut to a point, light at his upper right, in a flat setting."""
    top, low, left, right = at + up * high, at - up * high, at + side * wide, at - side * wide
    peak = at + out * wide * 0.75
    for a, b, c, uv in ((top, right, peak, swatches[0]), (left, top, peak, swatches[1]), (right, low, peak, swatches[1]), (low, left, peak, swatches[2])):
        n = m.add([a, b, c], [uv] * 3, [w] * 3)
        m.t.append((n, n + 1, n + 2) if np.cross(b - a, c - a) @ out > 0 else (n, n + 2, n + 1))
    corners = [top, right, low, left, top]
    inner = np.stack([c + out * 0.001 for c in corners])
    outer = np.stack([at + (c - at) * setting - out * wide * 0.35 for c in corners])
    q = np.stack([outer, inner])
    m.grid(q, np.array(rim), np.broadcast_to(w, (2, 5, len(w))), facing(q, out))


# ---------------------------------------------------------------- chests
class Chest:
    SLATS, SKIRT, SHOULDER = (0, 0, 1024, 320), (0, 330, 300, 640), (310, 330, 670, 700)
    BELT, STRAP, BUCKLE = (0, 720, 1024, 790), (0, 800, 640, 850), (680, 330, 800, 450)
    BLADE, TAIL = (820, 520, 1016, 700), (660, 800, 960, 850)
    EDGE, DARK = [(690 + 20) / BIG, (470 + 20) / BIG], [(750 + 20) / BIG, (470 + 20) / BIG]
    GEM = [[(840 + 60 * i) / BIG, 360 / BIG] for i in range(3)]

    def __init__(self, look):
        self.h = h = Hero()
        self.look = look
        self.m = Piece(h.names)
        self.p = p = Paint(look)
        d = ImageDraw.Draw(p.im)
        d.rectangle([690, 470, 735, 515], fill=look.rim)
        d.rectangle([750, 470, 795, 515], fill=look.board_dark)
        for i, c in enumerate(look.gem):
            d.rectangle([815 + 60 * i, 335, 865 + 60 * i, 385], fill=c)
        self.arms = [i for i, n in enumerate(h.names) if "Arm" in n or "Hand" in n]
        self.thick = 1.0  # how far the lapels and boards stand off the coat
        self.body = None  # how many triangles are left under a cape: all but the shoulder plates

    def on_coat(self, deg, y, out, even=False):
        """Points `out` metres outside the coat, at an angle round him (0 = front, 90 = his left)."""
        h, arms = self.h, self.arms
        deg, y, out = (np.asarray(x, float) for x in np.broadcast_arrays(deg, y, out))
        a = np.radians(deg.ravel())
        way = np.stack([np.sin(a), np.zeros_like(a), np.cos(a)], 1)
        start = np.stack([np.zeros_like(a), y.ravel(), np.full_like(a, 0.02)], 1)
        far, bones = h.hit(h.coat, start, way)
        for _ in range(20):  # the armhole: as wide as the coat right under it. Below the hem: as wide as the hem
            gap = far == 0
            if not gap.any():
                break
            start[gap, 1] += np.where(y.ravel()[gap] < 0.40, 0.006, -0.006)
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

    def boards(self, rows=3, thick=1.0, cloth=False):
        """Boards round the chest, each lapping over the next; thin behind, where the scarf's tails hang."""
        m, p, look, SLATS = self.m, self.p, self.look, self.SLATS
        turn = np.concatenate([np.linspace(-180, -60, 9)[:-1], np.linspace(-60, 60, 13), np.linspace(60, 180, 9)[1:]])
        side = np.abs(turn)
        top = 0.556 + 0.104 * (1 - ease(side, 34, 58)) + 0.098 * ease(side, 118, 146)
        bulk = (0.15 + 0.85 * (1 - ease(side, 48, 100))) * thick
        m.line = 0.45
        pts, bones, uvs = [], [], []
        level = [0.70, 0.604, 0.541, 0.474] if rows == 3 else [0.70, 0.574, 0.474]
        for k in range(rows):
            for s, out, at in ((k / rows, 0.008, 0.02), ((k + 1) / rows, 0.034, 0.90), ((k + 1) / rows, 0.010, 0.98)):
                y = np.minimum(top, level[round(s * rows)])
                q, b = self.on_coat(turn, y, 0.003 + (out - 0.003) * bulk * (0.62 if k == 0 else 1.0), True)
                pts.append(q), bones.append(b), uvs.append(place(SLATS, (turn + 180) / 360, (k + at) / rows))
        m.grid(np.array(pts), np.array(uvs), np.array(bones))
        tall = (SLATS[3] - SLATS[1]) // rows
        for k in range(rows):
            y = SLATS[1] + k * tall
            p.boards((0, y, 1024, y + tall), look.board, grain=0.08 if cloth else 0.22)
            p.lines([(0, y + tall * 0.80), (1024, y + tall * 0.80)], look.rim if cloth or look.trim else look.board_light, 12 if cloth or look.trim else 7)
            p.lines([(0, y + tall * 0.92), (1024, y + tall * 0.92)], INK, 9)
            p.lines([(0, y + 4), (1024, y + 4)], look.board_dark, 12)
            if cloth:
                continue
            for i in range(14):  # each board is nailed on, and split here and there
                x = (i + 0.5 + 0.25 * (k % 2)) * 1024 / 14
                if k == rows - 1 or not (44 < abs(x / 1024 * 360 - 180) < 145):  # not on the slant of the armhole
                    p.stud(x, y + tall * 0.46, 6)
            for x in self_cracks(k):
                p.lines([(x, y + tall * 0.25), (x + 46, y + tall * 0.32), (x + 80, y + tall * 0.28)], look.board_dark, 4)
        if look.cracks:  # broken once, and mended with gold
            for x, y, s in ((566, 60, 1), (604, 196, -1), (452, 214, 1), (170, 226, 1), (820, 226, -1)):
                p.seam([(x, y - 44), (x + 16 * s, y - 10), (x - 8 * s, y + 10), (x + 14 * s, y + 46)])

    def belt(self, top=0.484, low=0.438, extra=0.0, plain=False):
        m, p, look, BELT = self.m, self.p, self.look, self.BELT
        ring = np.linspace(-180, 180, 25)
        b_out = 0.004 + 0.022 * (1 - ease(np.abs(ring), 100, 140)) + extra
        rows = [self.on_coat(ring, y, o, True) for y, o in ((top, b_out * 0.3), (top - 0.002, b_out), (low + 0.002, b_out), (low, b_out * 0.2))]
        m.grid(np.array([r[0] for r in rows]), np.array([place(BELT, (ring + 180) / 360, v) for v in (0.0, 0.06, 0.94, 1.0)]), np.array([r[1] for r in rows]))
        p.boards(BELT, look.leather, grain=0.1, light=1.35, dark=0.8)
        for y in (BELT[1] + 9, BELT[3] - 10):
            p.lines([(0, y), (1024, y)], INK, 8)
        if plain:  # a sash, tied with a cord
            y = (BELT[1] + BELT[3]) // 2
            p.lines([(0, y), (1024, y)], INK, 24)
            p.lines([(0, y), (1024, y)], look.thread, 13)
            for x in range(8, 1024, 26):
                p.lines([(x, y + 7), (x + 9, y - 7)], look.leather, 3)
            return
        for y in (BELT[1] + 20, BELT[3] - 21):
            p.stitches((0, y), (1024, y), 26, 13, 4, look.leather_light)

    def strap(self):
        """From his right shoulder to his left hip."""
        self.m.line = 0.35
        k = np.append(np.linspace(0, 1, 9), 1.10)  # its end goes in behind the belt
        self.strip(k / 1.10, -30 + 66 * k, 0.664 - 0.176 * k, np.append(np.full(9, 0.039), 0.018))
        self.paint_strap()

    def strip(self, along, mid_a, mid_y, off, lean=((-9.0, -0.0115), (9.0, 0.0115))):
        lean = np.array(lean)
        rows = [self.on_coat(mid_a + s * lean[1, 0], mid_y + s * lean[1, 1], o) for s, o in ((1, off * 0.6), (1, off), (-1, off), (-1, off * 0.6))]
        p = np.array([r[0] for r in rows])
        self.m.grid(p, np.array([place(self.STRAP, along, v) for v in (0.0, 0.05, 0.95, 1.0)]), np.array([r[1] for r in rows]), facing(p, (0, 0, 1)))

    def paint_strap(self, cloth=False):
        p, look, STRAP = self.p, self.look, self.STRAP
        p.boards(STRAP, look.thread if cloth else look.leather_light, grain=0.05 if cloth else 0.12, light=1.08 if cloth else 1.2, dark=0.85)
        for y in (STRAP[1] + 7, STRAP[3] - 8):
            p.lines([(0, y), (640, y)], INK, 7)
        for y in (STRAP[1] + 14, STRAP[3] - 15):
            p.lines([(0, y), (640, y)], look.rim if cloth else look.board_light, 4)

    def buckle(self):
        m, p, look, BUCKLE = self.m, self.p, self.look, self.BUCKLE
        a = np.array([-13.0, -5.0, 5.0, 13.0])
        face = [self.on_coat(a, y, 0.034) for y in (0.492, 0.430)]
        low = [self.on_coat(a, y, 0.020) for y in (0.492, 0.430)]
        m.slab(np.array([f[0] for f in face]), np.array([f[0] for f in low]), np.array([place(BUCKLE, np.linspace(0, 1, 4), v) for v in (0.0, 1.0)]),
               np.array([f[1] for f in face]), self.EDGE, self.DARK)
        x0, y0, x1, y1 = BUCKLE
        d = ImageDraw.Draw(p.im)
        p.boards(BUCKLE, look.rim, grain=0.08, light=1.25, dark=0.85)
        d.rectangle([x0 + 28, y0 + 26, x1 - 28, y1 - 26], fill=INK)
        d.rectangle([x0 + 35, y0 + 33, x1 - 35, y1 - 33], fill=look.leather_light)
        d.rectangle([x0 + 50, y0 + 54, x1 - 18, y0 + 66], fill=look.rim_light)

    def lapels(self):
        """The two sides of a robe's collar, crossed at the chest: his left side lies on top."""
        self.m.line = 0.35
        k = np.linspace(0, 1, 7)
        wide = ((-10.0, -0.012), (10.0, 0.012))
        self.strip(k, 46 - 42 * k, 0.680 - 0.108 * k, np.full(7, 0.034 * self.thick + 0.008), ((10.0, -0.012), (-10.0, 0.012)))
        k = np.append(np.linspace(0, 1, 9), 1.08)
        self.strip(k / 1.08, -46 + 80 * k, 0.680 - 0.184 * k, np.append(np.full(9, 0.034 * self.thick + 0.015), 0.012), wide)
        self.paint_strap(True)

    def knot(self, deg=14.0):
        """The sash is tied in front, a little to his left, and its two ends hang down."""
        m, look = self.m, self.look
        m.line = 0.5
        (at,), (w,) = self.on_coat([deg], 0.462, 0.034)
        out = np.array([np.sin(np.radians(deg)), 0, np.cos(np.radians(deg))])
        side, up = np.array([out[2], 0, -out[0]]), np.array([0, 1.0, 0])
        jewel(m, self.p, at, up, side, out, 0.021, 0.021, w, self.GEM, self.EDGE, 1.35)
        for turn, long in ((-11.0, 0.135), (13.0, 0.112)):
            s = np.linspace(0, 1, 5)
            a, y = deg + turn * (0.15 + 0.85 * s), 0.452 - long * s
            q, b = self.on_coat(a, y, 0.028 + 0.042 * s ** 1.3)
            half = np.array([0.008, 0.013, 0.015, 0.017, 0.012])[:, None]
            rows = np.stack([q + side * half, q - side * half])
            uv = np.stack([place(self.TAIL, s, v) for v in (0.0, 1.0)])
            turned = facing(rows, out)
            m.grid(rows, uv, np.stack([b, b]), turned)
            m.grid(rows - out * 0.003, uv, np.stack([b, b]), not turned)
        x0, y0, x1, y1 = self.TAIL
        self.p.boards(self.TAIL, look.thread, grain=0.05, light=1.1, dark=0.9)
        self.p.lines([(x0, y0 + 5), (x1, y0 + 5)], INK, 9)
        self.p.lines([(x0, y1 - 6), (x1, y1 - 6)], INK, 9)
        self.p.lines([(x1 - 34, y0), (x1 - 34, y1)], look.rim, 14)

    def gem(self, y=0.592, high=0.034, wide=0.024):
        self.m.line = 0.5
        (at,), (w,) = self.on_coat([0.0], y, 0.040)
        jewel(self.m, self.p, at, np.array([0, 1.0, 0]), np.array([1.0, 0, 0]), np.array([0, 0, 1.0]), high, wide, w, self.GEM, self.EDGE)

    PLATES = ((29, 25, 0.450, 0.318, 0.012, 0.062), (85, 25, 0.450, 0.326, 0.008, 0.050), (146, 24, 0.430, 0.322, 0.004, 0.052))
    FLAPS = ((31, 26, 0.446, 0.300, 0.010, 0.046), (88, 27, 0.446, 0.306, 0.006, 0.040), (147, 26, 0.430, 0.304, 0.004, 0.044))

    def skirt(self, plates=PLATES, cloth=False):
        """Six plates (or flaps of cloth) hang from the belt, open in front and behind so that he can run."""
        m, p, look, SKIRT = self.m, self.p, self.look, self.SKIRT
        m.line = 0.7
        for mid, half, up, down, o0, o1 in plates:
            for sign in (1, -1):
                u = np.linspace(-1, 1, 4)
                pts, bones, uvs, ins = [], [], [], []
                for s, o, at in ((0.0, 0.0, 0.0), (0.5, 0.55, 0.47), (0.5, 0.25, 0.52), (1.0, 1.0, 1.0)):
                    if cloth and at == 0.52:
                        continue
                    y = up + (down - up) * s
                    wide = half * (0.90 + 0.12 * s)
                    y = np.where(np.abs(u) > 0.9, y + (0.013 if s == 1.0 else 0.0), y) if not cloth else y - (0.016 * sign * u * s)  # cut corners, or a slanted hem
                    q, b = self.on_coat(sign * mid + u * wide, y, o0 + (o1 - o0) * o)
                    pts.append(q), bones.append(b), uvs.append(place(SKIRT, (sign * u + 1) / 2 if cloth else (u + 1) / 2, at))
                    ins.append(self.on_coat(sign * mid + u * wide, y, np.maximum(o0 + (o1 - o0) * o - (0.005 if cloth else 0.010), 0.001))[0])
                m.slab(np.array(pts), np.array(ins), np.array(uvs), np.array(bones), self.EDGE, self.DARK)
        x0, y0, x1, y1 = SKIRT
        if cloth:
            p.boards(SKIRT, look.board, grain=0.06, light=0.95, dark=0.85)
            hem = [(x0, y0), (x0, y1), (x1, y1), (x1, y0)]
            p.lines(hem, INK, 76)
            p.lines(hem, look.rim, 60)
            p.lines(hem, look.rim_light, 14)
            p.lines([(x0 + 48, y1 - 52), (x1 - 48, y1 - 52)], look.thread, 6)
        else:
            half_y = y0 + (y1 - y0) // 2
            p.boards((x0, y0, x1, half_y), look.board, True, light=0.80, dark=0.95)
            p.boards((x0, half_y, x1, y1), look.board, True)
            for i in (1, 2):
                x = x0 + (x1 - x0) * i // 3
                p.lines([(x, y0), (x, y1)], look.board_dark, 9)
                p.lines([(x + 7, half_y + 14), (x + 7, y1)], look.board_light, 4)
            p.lines([(x0, half_y - 4), (x1, half_y - 4)], INK, 14)
            p.lines([(x0, half_y - 16), (x1, half_y - 16)], look.rim, 14)
            p.rim([(x0, half_y - 40), (x0, y1 - 44), (x0 + 50, y1), (x1 - 50, y1), (x1, y1 - 44), (x1, half_y - 40)], 17, 6)
            p.lines([(x0 + 60, y1 - 14), (x1 - 60, y1 - 14)], look.rim_light, 6)
            if look.waves:
                p.wave((x0 + x1) // 2, half_y + 78, 1.0)
            else:
                c = (x0 + x1) // 2
                for s in (-1, 1):  # a cross of hemp cord
                    p.lines([(c - s * 30, half_y + 36), (c + s * 30, half_y + 92)], INK, 18)
                    p.lines([(c - s * 30, half_y + 36), (c + s * 30, half_y + 92)], look.thread, 9)
        if look.waves and cloth:
            p.wave((x0 + x1) // 2, y0 + 190, 0.9)
        if look.cracks:
            p.seam([(x0 + 206, y0 + 130), (x0 + 180, y0 + 190), (x0 + 214, y0 + 214), (x0 + 184, y1 - 24)])

    def shoulders(self, lames=3, sides=(1, -1), horn=0.0, size=1.0, inset=False, leaf=False):
        """Shoulder plates of a few boards each, standing off the arm. horn: how far the outer point rises."""
        h, p, look, SHOULDER = self.h, self.p, self.look, self.SHOULDER
        if self.body is None:
            self.body = len(self.m.t)
        m = Piece(h.names)
        root, elbow = h.joint("LeftArm"), h.joint("LeftForeArm")
        arm = (elbow - root) / np.linalg.norm(elbow - root)
        out = np.cross(np.array([0.0, 0, 1]), arm)
        out = out * np.sign(out[0])
        fore = np.cross(arm, out) * np.sign(np.cross(arm, out)[2])
        u = np.linspace(-1, 1, 6)
        pts, ins, uvs, bones = [], [], [], []
        follow = np.zeros(len(h.names))
        m.line = 0.6
        for k in range(lames):
            for s, step, at in ((k / lames, 0.0, 0.02), ((k + 1) / lames, 0.015, 0.93), ((k + 1) / lames, 0.0, 0.99)):
                along = -0.074 + 0.176 * s * size
                wide = (0.088 + 0.026 * s) * size
                lift = 0.070 + 0.072 * s + step - 0.036 * np.abs(u) ** 2.2
                end = np.where(np.abs(u) > 0.9, -0.014 if s == 1.0 else 0.0, 0.0)
                q = root + arm * (along + end)[:, None] + fore * (u * wide)[:, None] + out * lift[:, None]
                pts.append(q), ins.append(q - out * 0.013), uvs.append(place(SHOULDER, (u + 1) / 2, (k + at) / lames))
                f = follow.copy()
                f[h.names.index("LeftShoulder")], f[h.names.index("LeftArm")] = 0.45 - 0.15 * s, 0.55 + 0.15 * s
                bones.append(np.tile(f, (len(u), 1)))
        pts, ins, uvs, bones = (np.array(x)[:, ::-1] for x in (pts, ins, uvs, bones))
        m.slab(pts, ins, uvs, bones, self.EDGE, self.DARK)
        if horn:  # a blade that rises from the plate's upper board, clear of the hair
            k = np.linspace(0, 1, 4)
            line = root + arm * (0.046 - (0.030 + horn) * k ** 1.5)[:, None] + out * (0.098 + 0.088 * k)[:, None]
            f = follow.copy()
            f[h.names.index("LeftShoulder")], f[h.names.index("LeftArm")] = 0.40, 0.60
            taper = (1 - k) ** 0.75
            spike(m, line, 0.044 * size * taper, 0.027 * taper, fore, (arm - out * 0.3) / np.hypot(1, 0.3), self.BLADE, f)
        self.m.join(m, sides, h.names)
        x0, y0, x1, y1 = SHOULDER
        tall = (y1 - y0) / lames
        for k in range(lames):
            a = int(y0 + k * tall), int(y0 + (k + 1) * tall)
            p.boards((x0, a[0], x1, a[1]), look.board)
            p.lines([(x0, a[1] - 20), (x1, a[1] - 20)], look.rim, 18)
            p.lines([(x0, a[1] - 26), (x1, a[1] - 26)], look.rim_light, 5)
            p.lines([(x0, a[1] - 34), (x1, a[1] - 34)], INK, 6)
            p.lines([(x0, a[1] - 5), (x1, a[1] - 5)], INK, 9)
            for q in (0.2, 0.8):
                p.stud(x0 + (x1 - x0) * q, a[0] + tall * 0.38, 9)
        for x in (x0, x1):
            p.lines([(x, y0), (x, y1)], INK, 40)
            p.lines([(x, y0), (x, y1)], look.rim, 28)
        if inset or leaf:  # the lowest board is one broad face with a dark field in it, and a stone or a leaf
            a, b, c = int(y1 - tall), y1 - 44, (x0 + x1) // 2
            p.boards((x0 + 22, a + 8, x1 - 22, b + 6), look.rim, grain=0.05, light=1.2, dark=0.9)
            field = [(x0 + 58, a + 26), (x1 - 58, a + 26), (x1 - 82, b - 10), (x0 + 82, b - 10)]
            ImageDraw.Draw(p.im).polygon(field, fill=look.board_dark)
            p.lines(field + field[:2], INK, 8)
            if leaf:
                p.leaf(c, (a + b) // 2 + 6, tall * 0.62)
            else:
                p.stud(c, (a + b) // 2 + 6, 15, look.gem[0], 0.8)
        p.blade(self.BLADE)

    def save(self, name):
        self.p.im = self.p.im.filter(ImageFilter.GaussianBlur(0.8))
        save(os.path.join(ROOT, "assets", "props", name, name + ".glb"), name, self.m, self.p.im, self.h, len(self.m.t) if self.body is None else self.body)
        return self.p.im


def self_cracks(k):
    return [(137 + 311 * k + 401 * i) % 940 for i in range(3)]


def plate_chest(name, look, gem=False, strap=True, **shoulders):
    """The Guardian's: boards or iron, a buckled belt, six plates and broad shoulders."""
    c = Chest(look)
    c.boards()
    c.belt()
    if strap:
        c.strap()
    c.buckle()
    if gem:
        c.gem()
    c.skirt()
    c.shoulders(**shoulders)
    return c.save(name)


def robe_chest(name, look, pads=()):
    """The Duelist's: a light vest, a crossed collar, a tied sash and flaps of cloth."""
    c = Chest(look)
    c.thick = 0.55
    c.boards(2, c.thick, True)
    c.belt(0.492, 0.434, 0.004, True)
    c.lapels()
    c.knot()
    c.skirt(c.FLAPS, True)
    for pad in pads:
        c.shoulders(**pad)
    return c.save(name)


# ---------------------------------------------------------------- the head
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


def pts_out(p, c):
    """Level ways out from the middle of the head."""
    d = (p - c) * [1, 0, 1]
    return d / np.linalg.norm(d, axis=-1, keepdims=True)


def one(q):
    return np.ones(q.shape[:2] + (1,))


class Helm:
    """Everything worn on the head hangs on that one bone."""
    BOWL, BAND, KEEL = (0, 0, 1024, 420), (0, 430, 1024, 520), (0, 530, 1024, 590)
    NECK, CHEEK = (0, 600, 640, 900), (660, 600, 860, 900)
    BLADE, LEAF, CLOTH = (0, 910, 400, 1020), (420, 910, 640, 1020), (660, 910, 1020, 1020)
    EDGE, DARK = [905 / BIG, 625 / BIG], [965 / BIG, 625 / BIG]
    GEM = [[(895 + 40 * i) / BIG, 690 / BIG] for i in range(3)]
    WIDE = 0.052

    def __init__(self, look):
        self.h = Hero()
        self.hull = Hull(self.h)
        self.look = look
        self.m = Piece(["Head"])
        self.p = Paint(look)
        d = self.d = ImageDraw.Draw(self.p.im)
        d.rectangle([880, 600, 930, 650], fill=look.rim)
        d.rectangle([940, 600, 990, 650], fill=look.board_dark)
        for i, c in enumerate(look.gem):
            d.rectangle([877 + 40 * i, 672, 913 + 40 * i, 708], fill=c)

    @staticmethod
    def brim(az):
        """The lower edge: high over the face with a point between the brows, low behind."""
        s = np.abs((np.asarray(az, float) + 180) % 360 - 180)
        return 1.006 - 0.050 * ease(s, 25, 85) - 0.020 * ease(s, 85, 150) - 0.018 * (1 - ease(s, 0, 17))

    RING = np.concatenate([np.linspace(-180, -24, 10)[:-1], [-24, -16, -8, 0, 8, 16, 24], np.linspace(24, 180, 10)[1:]])

    def bowl(self, lacquer=False):
        """Boat planks, or lacquered plates, from the top down to the band."""
        p, look, ring, BOWL = self.p, self.look, self.RING, self.BOWL
        rim = np.degrees(np.arcsin(np.clip((self.brim(ring) + self.WIDE - 0.012 - self.hull.C[1]) / 0.27, -1, 1)))
        share = np.array([1.0, 0.86, 0.66, 0.44, 0.22, 0.0])
        el = rim + (90 - rim) * share[:, None]
        q = self.hull.over(np.broadcast_to(ring, el.shape), el, 0.010 + 0.012 * np.sin(np.pi * np.clip(share, 0, 1))[:, None])
        self.m.grid(q, place(BOWL, (ring + 180) / 360, np.array([0, 0.14, 0.34, 0.56, 0.78, 1.0])[:, None]), one(q))
        x0, y0, x1, y1 = BOWL
        p.boards(BOWL, look.board, True, grain=0.08 if lacquer else 0.26, light=1.12, dark=0.86)
        for i in range(12):
            x = x0 + (x1 - x0) * (i + 0.5) / 12
            p.lines([(x, y0), (x, y1)], INK, 9)
            p.lines([(x + 9, y0 + 90), (x + 9, y1)], look.rim if lacquer else look.board_light, 5)
            if abs(x - 42 - 512) > 60:
                p.stud(x - 42, y1 - 74, 12, wide=0.56)
        p.lines([(x0, y1 - 18), (x1, y1 - 18)], look.board_dark, 36)
        if look.cracks:
            for x in (250, 730, 905):
                p.seam([(x, y1 - 40), (x + 14, y1 - 110), (x - 10, y1 - 150), (x + 8, y1 - 230)])

    def band(self):
        p, look, ring, BAND, m = self.p, self.look, self.RING, self.BAND, self.m
        low, WIDE, hull = self.brim(ring), self.WIDE, self.hull
        rows = [hull.round(ring, low + WIDE, 0.004), hull.round(ring, low + WIDE - 0.004, 0.024), hull.round(ring, low + 0.004, 0.028), hull.round(ring, low, 0.004)]
        m.grid(np.array(rows), np.array([place(BAND, (ring + 180) / 360, v) for v in (0.0, 0.08, 0.92, 1.0)]), one(np.array(rows)))
        self.paint_band(look.rim, look.rim_light)

    def paint_band(self, color, light, studs=12):
        p, BAND = self.p, self.BAND
        p.boards(BAND, color, grain=0.10, light=1.22, dark=0.80)
        for y, c, w in ((BAND[1] + 4, INK, 8), (BAND[3] - 5, INK, 9), (BAND[1] + 14, light, 7)):
            p.lines([(0, y), (1024, y)], c, w)
        for i in range(studs):
            if i != studs // 2:
                p.stud(1024 * i / studs, (BAND[1] + BAND[3]) // 2 + 4, 15, light, 0.34)

    def boss(self):
        """A bronze boss on the brow."""
        BOSS, look = (1000, 620), self.look
        at = self.hull.round(np.array([0.0]), self.brim(0) + 0.036, 0.024)[0]
        a = np.linspace(0, 2 * np.pi, 9)
        q = np.stack([at + np.stack([np.cos(a) * r, np.sin(a) * r, np.full_like(a, z)], 1) for r, z in ((0.0, 0.020), (0.015, 0.016), (0.024, 0.0))])
        self.m.grid(q, np.array([[(BOSS[0]) / BIG, (BOSS[1] - 14 + 20 * k) / BIG] for k in range(3)])[:, None], one(q))
        self.d.rectangle([992, 600, 1023, 615], fill=(244, 196, 120))
        self.d.rectangle([992, 615, 1023, 650], fill=(204, 138, 70))

    def keel(self):
        """Over the crown, like a boat's, rising to a prow in front."""
        p, look, hull, KEEL, m = self.p, self.look, self.hull, self.KEEL, self.m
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
        m.grid(np.array([[cut[1], cut[2]], [cut[0], cut[3]]]), np.array(self.EDGE), np.ones((2, 2, 1)))
        p.boards(KEEL, look.rim, grain=0.10, light=1.0, dark=1.0)
        y0, y1 = KEEL[1], KEEL[3]
        p.lines([(0, y0 + 18), (1024, y0 + 18)], look.rim_dark, 5)
        p.lines([(0, y1 - 18), (1024, y1 - 18)], look.rim_dark, 5)
        p.lines([(0, (y0 + y1) // 2), (1024, (y0 + y1) // 2)], look.rim_light, 7)
        for i in range(7):
            p.stud(70 + i * 146, (y0 + y1) // 2, 7, look.rim_light)

    def neck(self):
        """Two short boards from ear to ear, so that his hair shows under them from above too."""
        p, look, hull, NECK, m = self.p, self.look, self.hull, self.NECK, self.m
        m.line = 0.6
        turn = np.linspace(86, 274, 15)
        edge = np.minimum(turn - 86, 274 - turn)
        LAMES = 2
        pts, uvs = [], []
        for j in range(LAMES):
            for s, o, at in ((j / LAMES, 0.004, 0.02), ((j + 1) / LAMES, 0.018, 0.92), ((j + 1) / LAMES, 0.004, 0.99)):
                y = self.brim(turn) + 0.014 - (0.088 - 0.016 * (1 - ease(edge, 0, 30))) * s
                flare = 0.010 + 0.008 * s + o * ease(edge, -4, 16) + 0.008 * (1 - ease(edge, 0, 20))
                pts.append(hull.round(turn, y, flare, above=0.96)), uvs.append(place(NECK, (turn - 86) / 188, (j + at) / LAMES))
        pts = np.array(pts)
        m.slab(pts, pts - pts_out(pts, hull.C) * 0.012, np.array(uvs), one(pts), self.EDGE, self.DARK)
        x0, y0, x1, y1 = NECK
        tall = (y1 - y0) // LAMES
        for j in range(LAMES):
            a = y0 + j * tall
            p.boards((x0, a, x1, a + tall), look.board)
            p.lines([(x0, a + tall - 18), (x1, a + tall - 18)], look.rim, 16)
            p.lines([(x0, a + tall - 23), (x1, a + tall - 23)], look.rim_light, 5)
            p.lines([(x0, a + tall - 30), (x1, a + tall - 30)], INK, 6)
            p.lines([(x0, a + tall - 5), (x1, a + tall - 5)], INK, 9)
            for i in range(7):  # hemp cord ties each board to the one above
                x = x0 + (x1 - x0) * (i + 0.5) / 7
                for s in (-1, 1):
                    p.lines([(x + s * 11, a + 14), (x + s * 11, a + 44)], INK, 15)
                    p.lines([(x + s * 11, a + 14), (x + s * 11, a + 44)], look.thread, 8)

    def cheeks(self):
        """Guards down past his ears."""
        p, look, hull, CHEEK, m = self.p, self.look, self.hull, self.CHEEK, self.m
        for sign in (1, -1):
            u = np.linspace(0, 1, 4)
            pts, uvs = [], []
            for s, near, far in ((0.0, 58, 92), (0.55, 60, 90), (1.0, 68, 82)):
                az = near + (far - near) * u
                y = self.brim(75) + 0.012 - 0.165 * s + (0.0 if s < 1 else 0.020 * np.abs(u - 0.5) * 2)
                pts.append(hull.round(sign * az, y, 0.012 + 0.006 * np.sin(np.pi * u), above=0.96)), uvs.append(place(CHEEK, u, s))
            pts, uvs = np.array(pts), np.array(uvs)
            if sign < 0:
                pts, uvs = pts[:, ::-1], uvs[:, ::-1]
            m.slab(pts, pts - pts_out(pts, hull.C) * 0.011, uvs, one(pts), self.EDGE, self.DARK)
        x0, y0, x1, y1 = CHEEK
        p.boards(CHEEK, look.board)
        for i in (1, 2):
            y = y0 + (y1 - y0) * i // 3
            p.lines([(x0, y + 7), (x1, y - 7)], INK, 34)
            p.lines([(x0, y + 7), (x1, y - 7)], look.rim, 22)
            p.lines([(x0, y + 1), (x1, y - 13)], look.rim_light, 5)
        p.rim([(x0, y0), (x0, y1), (x1, y1), (x1, y0)], 15, 6)

    # -- what the finer helmets and the headbands carry on the brow
    def horns(self, first, last, rise, wide, base=0.030, bow=0.5, out=0.034, away=0.035, steps=7):
        """A pair of blades from the brow: from `first` to `last` degrees round him, up by `rise`."""
        k = np.linspace(0, 1, steps)
        az = first + (last - first) * k ** 0.9
        foot = self.hull.round(az, np.full(steps, self.brim(0) + base), out + away * k ** 1.6)
        mid = foot + np.array([0, 1.0, 0]) * (rise * ((1 - bow) * k + bow * k ** 2.2))[:, None]
        n = pts_out(mid, self.hull.C)
        run = np.gradient(mid, axis=0)
        across = np.cross(run, n)
        across /= np.linalg.norm(across, axis=1, keepdims=True)
        half = wide * (0.72 + 0.55 * np.sin(np.pi * np.clip(k * 1.25, 0, 1))) * (1 - k ** 2.4) + 0.0008
        for side in ((1, 1, 1), (-1, 1, 1)):
            wing(self.m, mid * side, half, across * side, n * side, 0.012 * (1 - 0.7 * k), self.BLADE, np.ones(1))
        self.p.blade(self.BLADE)

    def leaves(self, spread, rise, wide, base=0.050):
        """Leaves that stand up behind the stone, one for each angle in `spread`."""
        k = np.linspace(0, 1, 6)
        root = self.hull.round(np.array([0.0]), np.array([self.brim(0) + base]), 0.022)[0]
        for deg in spread:
            a = np.radians(deg)
            up, side = np.array([np.sin(a), np.cos(a), 0.10]), np.array([np.cos(a), -np.sin(a), 0])
            half = wide * np.sin(np.pi * k ** 0.75) + 0.0008
            wing(self.m, root + up * (rise * k)[:, None], half, side, np.array([0, 0, 1.0]), 0.010 * np.sin(np.pi * k) + 0.002, self.LEAF, np.ones(1))
        x0, y0, x1, y1 = self.LEAF
        mid = (y0 + y1) // 2
        self.p.boards((x0, y0, x1, mid), self.look.leaf[0], grain=0.03, light=1.0, dark=0.97)
        self.p.boards((x0, mid, x1, y1), self.look.leaf[1], grain=0.03, light=1.0, dark=0.95)
        for y in (y0 + 6, y1 - 7):
            self.p.lines([(x0, y), (x1, y)], self.look.leaf[2], 12)

    def stone(self, high, wide, base=0.030, out=0.036, setting=1.45):
        at = self.hull.round(np.array([0.0]), np.array([self.brim(0) + base]), out)[0]
        jewel(self.m, self.p, at, np.array([0, 1.0, 0]), np.array([1.0, 0, 0]), np.array([0, 0, 1.0]), high, wide, np.ones(1), self.GEM, self.EDGE, setting)

    @staticmethod
    def brow(az):
        """Where a headband's lower edge runs: above the ears, which would hold it off his hair."""
        s = np.abs((np.asarray(az, float) + 180) % 360 - 180)
        return 1.010 - 0.008 * ease(s, 25, 85) - 0.030 * ease(s, 95, 160) - 0.014 * (1 - ease(s, 0, 17))

    def headband(self, wide=0.046, plate=False, tails=True):
        """Cloth tied round the brow. Its inner edge runs into the hair, so that no gap shows from above."""
        m, p, look, hull, ring, BAND = self.m, self.p, self.look, self.hull, self.RING, self.BAND
        m.line = 0.8
        low = self.brow(ring)
        rows = [hull.round(ring, low + wide + 0.012, -0.075), hull.round(ring, low + wide, -0.003), hull.round(ring, low + wide * 0.5, 0.006),
                hull.round(ring, low, 0.0), hull.round(ring, low + 0.006, -0.045)]
        m.grid(np.array(rows), np.array([place(BAND, (ring + 180) / 360, v) for v in (0.0, 0.10, 0.5, 0.92, 1.0)]), one(np.array(rows)))
        self.paint_band(look.board, look.board_light, 0)
        y0, y1 = BAND[1], BAND[3]
        for y in (y0 + 22, y1 - 20):
            p.lines([(0, y), (1024, y)], look.rim, 10)
        if plate:  # a leather patch with an iron stud
            a = np.linspace(-13, 13, 5)
            q = np.array([hull.round(a, self.brow(a) + wide * s, 0.008 + o) for s, o in ((1.12, 0.006), (0.5, 0.014), (-0.10, 0.008))])
            box = (880, 730, 1010, 890)
            m.slab(q, q - pts_out(q, hull.C) * 0.010, np.array([place(box, (a + 13) / 26, v) for v in (0.0, 0.5, 1.0)]), one(q), self.EDGE, self.DARK)
            x0, y0, x1, y1 = box
            p.boards(box, look.leather_light, grain=0.10, light=1.15, dark=0.85)
            p.rim([(x0, y0), (x0, y1), (x1, y1), (x1, y0)], 8, 6)
            p.stud((x0 + x1) // 2, (y0 + y1) // 2, 26, wide=0.9)
        if tails:  # the knot behind, and its two ends
            back = hull.round(np.array([180.0]), np.array([self.brow(180) + wide * 0.5]), 0.004)[0]
            out, side = np.array([0, 0, -1.0]), np.array([-1.0, 0, 0])
            jewel(m, p, back, np.array([0, 1.0, 0]), side, out, 0.019, 0.026, np.ones(1), [self.EDGE, self.EDGE, self.DARK] if not plate else [self.CLOTH_UV] * 3, self.DARK, 1.15)
            for turn, long in ((-26.0, 0.150), (17.0, 0.185)):
                s = np.linspace(0, 1, 6)
                a = np.radians(turn)
                line = back + np.stack([np.sin(a) * long * s, -np.cos(a) * long * s, -0.010 - 0.050 * s + 0.030 * np.sin(np.pi * s * 1.3)], 1)
                half = np.array([0.008, 0.015, 0.018, 0.020, 0.022, 0.016])[:, None]
                across = np.array([np.cos(a), np.sin(a), 0])
                q = np.stack([line + across * half, line - across * half])
                uv = np.stack([place(self.CLOTH, s, v) for v in (0.0, 1.0)])
                turned = facing(q, out)
                m.grid(q, uv, one(q), turned)
                m.grid(q - out * 0.004, uv, one(q), not turned)
        x0, y0, x1, y1 = self.CLOTH
        p.boards(self.CLOTH, look.board, grain=0.06, light=1.08, dark=0.9)
        for y in (y0 + 8, y1 - 9):
            p.lines([(x0, y), (x1, y)], INK, 15)
        p.lines([(x1 - 46, y0), (x1 - 46, y1)], look.rim, 20)

    CLOTH_UV = [700 / BIG, 965 / BIG]

    def save(self, name):
        self.p.im = self.p.im.filter(ImageFilter.GaussianBlur(0.8))
        save(os.path.join(ROOT, "assets", "props", name, name + ".glb"), name, self.m, self.p.im)
        return self.p.im


def driftwood_cap():
    c = Helm(DRIFTWOOD)
    for part in (c.bowl, c.band, c.boss, c.keel, c.neck, c.cheeks):
        part()
    return c.save("hlm_driftwood_cap")


def kabuto(name, look, horns, stone, knob=False):
    """The Guardian's finer helmets: lacquered plates, blades from the brow round a stone, and the same short neck guard."""
    c = Helm(look)
    c.bowl(True)
    c.band()
    c.neck()
    c.cheeks()
    c.m.line = 0.7
    for pair in horns:
        c.horns(**pair)
    c.stone(**stone)
    if knob:
        c.stone(0.024, 0.016, 0.168, 0.012)
    return c.save(name)


def headband(name, look, horns=(), leaves=None, stone=None, **band):
    """The Duelist's: his hair stays free."""
    c = Helm(look)
    c.headband(**band)
    c.m.line = 0.7
    for pair in horns:
        c.horns(**pair)
    if leaves:
        c.leaves(**leaves)
    if stone:
        c.stone(**stone)
    return c.save(name)


# ---------------------------------------------------------------- gloves: a guard round each forearm, over the sleeve
def bracers(name, look, wraps=False, points=0.0, gem=True):
    h = Hero()
    m, p = Piece(h.names), Paint(look)
    CUFF, PLATE, CORD = (0, 0, 1024, 420), (0, 440, 420, 860), (440, 440, 1010, 540)
    EDGE, DARK = [470 / BIG, 590 / BIG], [540 / BIG, 590 / BIG]
    GEM = [[(620 + 60 * i) / BIG, 590 / BIG] for i in range(3)]
    d = ImageDraw.Draw(p.im)
    for x, c in ((470, look.rim), (540, look.board_dark), (620, look.gem[0]), (680, look.gem[1]), (740, look.gem[2])):
        d.rectangle([x - 25, 565, x + 25, 615], fill=c)
    root, wrist = h.joint("LeftForeArm"), h.joint("LeftHand")
    arm = (wrist - root) / np.linalg.norm(wrist - root)
    out = np.cross(np.array([0.0, 0, 1]), arm)
    out = out / np.linalg.norm(out) * np.sign(out[0])
    fore = np.cross(arm, out) * np.sign(np.cross(arm, out)[2])
    limb = np.isin(h.w.argmax(1), [h.names.index(n) for n in ("LeftArm", "LeftForeArm", "LeftHand")])
    tris = h.t[limb[h.t].all(1)]

    def on_sleeve(deg, s, lift, even=False):
        """`lift` metres outside the sleeve, s metres down from the elbow, at an angle round the arm (0 = outward, 90 = forward)."""
        deg, s, lift = (np.asarray(x, float) for x in np.broadcast_arrays(deg, s, lift))
        a = np.radians(deg.ravel())
        way = np.cos(a)[:, None] * out + np.sin(a)[:, None] * fore
        start = root + arm * s.ravel()[:, None]
        far, bones = h.hit(tris, start, way)
        far = np.where(far == 0, np.median(far[far > 0]), far)
        lost = bones.sum(1) < 0.5
        bones[lost] = 0
        bones[lost, h.names.index("LeftForeArm")] = 1
        if even:
            ring, b = far[:-1], bones[:-1]
            for _ in range(3):
                ring = np.maximum((np.roll(ring, 1) + 2 * ring + np.roll(ring, -1)) / 4, far[:-1] * 0.98)
                b = (np.roll(b, 1, 0) + 2 * b + np.roll(b, -1, 0)) / 4
            far, bones = np.append(ring, ring[0]), np.concatenate([b, b[:1]])
        return (start + way * (far + lift.ravel())[:, None]).reshape(deg.shape + (3,)), bones.reshape(deg.shape + (-1,))

    m.line = 0.6
    turn = np.linspace(-180, 180, 13)
    away = np.cos(np.radians(turn))[:, None] * out + np.sin(np.radians(turn))[:, None] * fore
    steps = ((0.030, 0.002, 0.0), (0.032, 0.010, 0.05), (0.070, 0.011, 0.48), (0.108, 0.014, 0.94), (0.112, 0.003, 1.0)) if not wraps else \
            ((0.036, 0.002, 0.0), (0.038, 0.007, 0.05), (0.072, 0.009, 0.5), (0.106, 0.007, 0.95), (0.108, 0.002, 1.0))
    rows = [on_sleeve(turn, s, o, True) for s, o, _ in steps]
    q = np.array([r[0] for r in rows])
    m.grid(q, np.array([place(CUFF, (turn + 180) / 360, v) for _, _, v in steps]), np.array([r[1] for r in rows]), facing(q, away))
    x0, y0, x1, y1 = CUFF
    if wraps:  # a long strip of cloth, wound round and round
        p.boards(CUFF, look.board, grain=0.08)
        for i in range(-1, 5):
            for dx in range(-1, 2):
                a, b = (dx * 1024, y0 + i * 100 + 60), ((dx + 1) * 1024, y0 + i * 100 + 160)
                p.lines([a, b], INK, 13)
                p.lines([(a[0], a[1] - 14), (b[0], b[1] - 14)], look.board_light, 6)
    else:
        for i in range(2):
            a = y0 + i * 210
            p.boards((x0, a, x1, a + 210), look.board)
            p.lines([(x0, a + 24), (x1, a + 24)], look.rim, 30)
            p.lines([(x0, a + 18), (x1, a + 18)], look.rim_light, 8)
            p.lines([(x0, a + 44), (x1, a + 44)], INK, 9)
            p.lines([(x0, a + 206), (x1, a + 206)], INK, 12)
        p.lines([(x0, y1 - 22), (x1, y1 - 22)], look.rim, 28)
        for i in range(8):
            p.stud((i + 0.5) * 128, y0 + 130, 13, wide=0.7), p.stud((i + 0.5) * 128, y0 + 320, 13, wide=0.7)
    if wraps:  # two bands crossed over the back of the arm
        for sign in (1, -1):
            k = np.linspace(0, 1, 5)
            a, s = -62 + 124 * k, 0.071 + sign * 0.026 * (2 * k - 1)
            rows = [on_sleeve(a, s + e, 0.014 + 0.002 * sign) for e in (-0.0085, 0.0085)]
            q = np.array([r[0] for r in rows])
            line = np.cos(np.radians(a))[:, None] * out + np.sin(np.radians(a))[:, None] * fore
            m.grid(q, np.array([place(CORD, k, v) for v in (0.0, 1.0)]), np.array([r[1] for r in rows]), facing(q, line))
        p.boards(CORD, look.rim, grain=0.05, light=1.15, dark=0.9)
        for y in (CORD[1] + 8, CORD[3] - 9):
            p.lines([(CORD[0], y), (CORD[2], y)], INK, 16)
    else:  # a plate on the back of the arm
        u = np.linspace(-1, 1, 5)
        pts, ins, uvs, bones = [], [], [], []
        for s, o, v in ((0.020, 0.018, 0.0), (0.064, 0.024, 0.5), (0.118, 0.030, 1.0)):
            peak = points * (np.abs(np.abs(u) * 2 - 1) if v == 0 else 0 * u)  # a crown of three points at the elbow
            f, b = on_sleeve(u * 58, s - peak, o + peak * 0.5)
            pts.append(f), bones.append(b), uvs.append(place(PLATE, (u + 1) / 2, v))
            ins.append(on_sleeve(u * 58, s - peak, o + peak * 0.5 - 0.010)[0])
        pts, ins, uvs, bones = (np.array(x) for x in (pts, ins, uvs, bones))
        line = np.cos(np.radians(u * 58))[:, None] * out + np.sin(np.radians(u * 58))[:, None] * fore
        if facing(pts, line):
            pts, ins, uvs, bones = pts[:, ::-1], ins[:, ::-1], uvs[:, ::-1], bones[:, ::-1]
        m.slab(pts, ins, uvs, bones, EDGE, DARK)
        x0, y0, x1, y1 = PLATE
        p.boards(PLATE, look.rim, grain=0.08, light=1.2, dark=0.85)
        loop = [(x0 + 8, y0 + 8), (x0 + 8, y1 - 8), (x1 - 8, y1 - 8), (x1 - 8, y0 + 8)]
        p.lines(loop + loop[:2], INK, 20)
        p.lines([(x0 + 26, y0 + 30), (x1 - 26, y0 + 30)], look.rim_light, 12)
        for x in (x0 + 74, x1 - 74):
            p.stud(x, (y0 + y1) // 2, 20)
        if look.cracks:
            p.seam([(x0 + 120, y0 + 40), (x0 + 96, y0 + 130), (x0 + 140, y0 + 170)])
    if gem:
        (at,), (w,) = on_sleeve([0.0], 0.071, 0.019 if wraps else 0.027)
        jewel(m, p, at, -arm, fore, out, 0.022, 0.016, w, GEM, EDGE, 1.4)
    pair = Piece(h.names)
    pair.join(m, (1, -1), h.names)
    p.im = p.im.filter(ImageFilter.GaussianBlur(0.8))
    save(os.path.join(ROOT, "assets", "props", name, name + ".glb"), name, pair, p.im, h)
    return p.im


# ---------------------------------------------------------------- the sets, after their icons in the bag (assets/ui/items41)
SILVER = ((240, 246, 252), (172, 188, 208), (92, 108, 136))
ICE = ((238, 252, 255), (134, 214, 240), (52, 124, 178))
BRONZE = ((255, 226, 160), (222, 164, 84), (150, 94, 46))
AMBER_STONE = ((255, 240, 196), (240, 178, 84), (150, 88, 44))
TEAL_STONE = ((206, 255, 240), (74, 202, 184), (22, 112, 120))
RED_STONE = ((255, 176, 160), (214, 58, 62), (126, 24, 46))
ICE_STONE = ((236, 254, 255), (128, 222, 246), (44, 138, 194))

CEDAR_GUARDIAN = Look(((222, 92, 74), (174, 48, 48), (98, 24, 40)), BRONZE, ((150, 92, 56), (92, 50, 38)), (244, 200, 120), AMBER_STONE, trim=True)
SHRINE_GUARDIAN = Look(((84, 100, 140), (48, 60, 94), (28, 34, 58)), GOLD, ((206, 70, 60), (142, 36, 44)), (255, 214, 120), RED_STONE, trim=True, cracks=True)
SEA_GATE = Look(((96, 176, 220), (44, 112, 164), (22, 60, 104)), ICE, ((150, 92, 56), (92, 50, 38)), (236, 250, 252), ICE_STONE, trim=True, waves=True)
DRIFT_DUELIST = Look(((112, 146, 190), (62, 96, 146), (36, 58, 96)), ((250, 232, 190), (222, 190, 138), (150, 114, 74)), ((176, 106, 66), (128, 72, 46)), (246, 228, 186),
                     ((226, 234, 240), (160, 176, 190), (92, 106, 124)))
CEDAR_DUELIST = Look(((84, 150, 206), (40, 92, 156), (24, 50, 100)), SILVER, ((226, 150, 82), (164, 92, 48)), (226, 234, 244), TEAL_STONE)
SHRINE_DUELIST = Look(((70, 88, 124), (40, 52, 84), (24, 30, 52)), GOLD, ((40, 156, 152), (22, 104, 112)), (252, 208, 118), TEAL_STONE, cracks=True)
TIDEWALKER = Look(((226, 238, 246), (176, 200, 220), (40, 76, 122)), ICE, ((72, 150, 204), (34, 86, 146)), (190, 240, 252), ICE_STONE, waves=True)
for look in (SHRINE_DUELIST, CEDAR_DUELIST):
    look.leaf = ICE if look is SHRINE_DUELIST else SILVER

PIECES = {
    "fit_driftwood_guard": lambda n: plate_chest(n, DRIFTWOOD),
    "hlm_driftwood_cap": lambda n: driftwood_cap(),
    "glv_driftwood_bracers": lambda n: bracers(n, DRIFTWOOD),
    "fit_cedar_bastion": lambda n: plate_chest(n, CEDAR_GUARDIAN, True, False, inset=True, size=1.06),
    "hlm_cedar_kabuto": lambda n: kabuto(n, CEDAR_GUARDIAN, [dict(first=8, last=52, rise=0.170, wide=0.030)], dict(high=0.046, wide=0.030)),
    "glv_cedar_gauntlets": lambda n: bracers(n, CEDAR_GUARDIAN),
    "fit_shrine_aegis": lambda n: plate_chest(n, SHRINE_GUARDIAN, True, False, inset=True, size=1.06, horn=0.075),
    "hlm_shrine_kabuto": lambda n: kabuto(n, SHRINE_GUARDIAN, [dict(first=8, last=56, rise=0.150, wide=0.026), dict(first=6, last=30, rise=0.200, wide=0.020, out=0.024, away=0.010)],
                                         dict(high=0.050, wide=0.032), True),
    "glv_shrine_fists": lambda n: bracers(n, SHRINE_GUARDIAN, points=0.022),
    "fit_sea_gate_bulwark": lambda n: plate_chest(n, SEA_GATE, True, False, leaf=True, size=1.06, horn=0.075),
    "fit_driftwood_skirmisher": lambda n: robe_chest(n, DRIFT_DUELIST),
    "hlm_driftwood_band": lambda n: headband(n, DRIFT_DUELIST, plate=True),
    "glv_driftwood_wraps": lambda n: bracers(n, DRIFT_DUELIST, True, gem=False),
    "fit_cedar_gale": lambda n: robe_chest(n, CEDAR_DUELIST, [dict(lames=2, sides=(1,), inset=True, size=0.94)]),
    "hlm_cedar_circlet": lambda n: headband(n, CEDAR_DUELIST, [dict(first=9, last=50, rise=0.105, wide=0.021, base=0.022, out=0.020)], dict(spread=(0,), rise=0.105, wide=0.018), dict(high=0.038, wide=0.025, base=0.022, out=0.024), tails=False),
    "glv_cedar_vambraces": lambda n: bracers(n, CEDAR_DUELIST, True),
    "fit_shrine_tempest": lambda n: robe_chest(n, SHRINE_DUELIST, [dict(lames=2, inset=True, size=0.94, horn=0.070)]),
    "hlm_shrine_crown": lambda n: headband(n, SHRINE_DUELIST, [dict(first=9, last=54, rise=0.150, wide=0.026, base=0.022, out=0.020)], dict(spread=(-15, 15), rise=0.150, wide=0.026), dict(high=0.044, wide=0.028, base=0.022, out=0.026), tails=False),
    "glv_shrine_grips": lambda n: bracers(n, SHRINE_DUELIST, True),
    "fit_tidewalker_haori": lambda n: robe_chest(n, TIDEWALKER, [dict(lames=2, sides=(1,), leaf=True, size=0.94, horn=0.070), dict(lames=2, sides=(-1,), leaf=True, size=0.80)]),
}


def build(name):
    picture = PIECES[name](name)
    if os.environ.get("SHEET"):  # a folder for the painted sheets, to look at
        picture.save(os.path.join(os.environ["SHEET"], name + ".png"))


if __name__ == "__main__":
    pick = sys.argv[1:] or list(PIECES)
    with ProcessPoolExecutor(3) as pool:
        list(pool.map(build, pick))
