"""Builds the placeholder hats, capes and helmets the hero wears until Astra's own models exist.

    python tools/gear_art/make_props.py

Each is authored in the hero mesh's own bind space (metres, front = +Z), so GearLook hangs it on its
bone with that bone's bind pose and nothing else. Every piece is a closed shell with one 256 px
texture, inside the armor_prop cap of docs/PERF_BUDGET.md. No Meshy credits.
"""
import io
import os
from concurrent.futures import ProcessPoolExecutor

os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")  # the pieces already run side by side
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import glb

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TEX = 256
INK = (32, 24, 34)


def rgb(text):
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4))


class Mesh:
    def __init__(self):
        self.v, self.uv, self.t = [], [], []

    def grid(self, points, uvs, flip=False):
        """A sheet of rows x columns points."""
        rows, cols = len(points), len(points[0])
        base = len(self.v)
        for r in range(rows):
            self.v += [tuple(p) for p in points[r]]
            self.uv += [tuple(p) for p in uvs[r]]
        for r in range(rows - 1):
            for c in range(cols - 1):
                a, b, d, e = base + r * cols + c, base + r * cols + c + 1, base + (r + 1) * cols + c, base + (r + 1) * cols + c + 1
                for tri in ((a, d, b), (b, d, e)):
                    self.t.append(tri[::-1] if flip else tri)

    def normals(self):
        """Smooth across shared positions, so the outline pass has no gaps at the texture's seams."""
        v = np.array(self.v, float)
        t = np.array(self.t)
        face = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
        keep = np.linalg.norm(face, axis=1) > 1e-10
        self.t = [tuple(x) for x in t[keep]]
        t, face = t[keep], face[keep]
        keys = {}
        ids = np.array([keys.setdefault(tuple(np.round(p, 5)), len(keys)) for p in v])
        total = np.zeros((len(keys), 3))
        for k in range(3):
            np.add.at(total, ids[t[:, k]], face)
        n = total[ids]
        return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)

    def transform(self, matrix, offset, start=0):
        for i in range(start, len(self.v)):
            self.v[i] = tuple(matrix @ np.array(self.v[i]) + offset)


def turn_x(deg):
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def tilt(mesh, deg, pivot=(0.0, 1.05, 0.0)):
    """Leans a whole hat back about the middle of the head, so the face stays open."""
    p = np.array(pivot)
    mesh.transform(turn_x(deg), p - turn_x(deg) @ p)


def turn_y(deg):
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def turn_z(deg):
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


def lathe(mesh, profile, segments, v0, v1, squash=(1.0, 1.0), centre=(0.0, 0.0)):
    """A closed profile [(radius, y), ...] from the outside round to the inside, turned about Y.
    The texture's u runs round from the front, v down the profile between v0 and v1."""
    p = np.array(profile, float)
    run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    run = v0 + (v1 - v0) * run / run[-1]
    points, uvs = [], []
    for (r, y), v in zip(p, run):
        ang = np.linspace(0, 2 * np.pi, segments + 1)
        points.append(np.stack([np.sin(ang) * r * squash[0] + centre[0], np.full_like(ang, y),
                                np.cos(ang) * r * squash[1] + centre[1]], 1))
        uvs.append(np.stack([ang / (2 * np.pi), np.full_like(ang, v)], 1))
    mesh.grid(points, uvs)


def sweep(mesh, profile, half_deg, segments, thick, v1=0.86):
    """A cloak: rows [(half width x, depth z, y)] swept round the back by half_deg to each side,
    `thick` deep, closed at its edges. u runs across it, v down it; below v1 is the lining."""
    ang = np.radians(np.linspace(-half_deg, half_deg, segments + 1))
    outer, inner, uv_o, uv_i = [], [], [], []
    rows = len(profile)
    for i, (hx, dz, y) in enumerate(profile):
        fold = 1.0 + 0.045 * (i / (rows - 1)) * np.cos(ang * 7.0)  # soft folds, deeper at the hem
        ox, oz = np.sin(ang) * hx * fold, -np.cos(ang) * dz * fold
        ix, iz = np.sin(ang) * (hx * fold - thick), -np.cos(ang) * (dz * fold - thick)
        yy = np.full_like(ang, y)
        u = np.linspace(0, 1, segments + 1)
        outer.append(np.stack([ox, yy, oz], 1))
        inner.append(np.stack([ix, yy, iz], 1))
        uv_o.append(np.stack([u, np.full_like(u, v1 * i / (rows - 1))], 1))
        uv_i.append(np.stack([u, np.full_like(u, 0.93)], 1))
    mesh.grid(outer, uv_o, True)
    mesh.grid(inner, uv_i)
    edge = lambda a, b: np.stack([a, b], 0)
    for row, flip in ((0, True), (rows - 1, False)):
        mesh.grid(edge(outer[row], inner[row]), [uv_o[row], uv_o[row]], not flip)
    for col, flip in ((0, False), (segments, True)):
        a = np.array([r[col] for r in outer])
        b = np.array([r[col] for r in inner])
        ua = np.array([r[col] for r in uv_o])
        mesh.grid(edge(a, b), [ua, ua], not flip)


def plate(mesh, outline, thick, u, v, uv_size=0.0):
    """A flat shape in XY facing +Z, `thick` deep, bulging a little at its middle."""
    o = np.array(outline, float)
    if np.sum(o[:, 0] * np.roll(o[:, 1], -1) - np.roll(o[:, 0], -1) * o[:, 1]) < 0:
        o = o[::-1]
    mid = o.mean(0)
    span = max(np.ptp(o, axis=0).max(), 1e-6)
    base = len(mesh.v)
    for z in (thick * 0.5, -thick * 0.5):
        for p in o:
            mesh.v.append((p[0], p[1], z))
            mesh.uv.append((u + (p[0] - mid[0]) / span * uv_size, v - (p[1] - mid[1]) / span * uv_size))
        mesh.v.append((mid[0], mid[1], z * 1.7))
        mesh.uv.append((u, v))
    n = len(o)
    for i in range(n):
        j = (i + 1) % n
        mesh.t += [(base + n, base + i, base + j), (base + 2 * n + 1, base + n + 1 + j, base + n + 1 + i),
                   (base + i, base + n + 1 + i, base + n + 1 + j), (base + i, base + n + 1 + j, base + j)]


# ---------------------------------------------------------------- paint
def canvas(color):
    return Image.new("RGB", (TEX, TEX), rgb(color))


def grain(im, amount, seed, stretch=(1, 14)):
    """Long soft streaks, so a flat colour reads as cloth or wood."""
    rng = np.random.default_rng(seed)
    small = rng.normal(0, 1, (TEX // stretch[1] + 1, TEX // stretch[0] + 1))
    noise = Image.fromarray(((small - small.min()) / np.ptp(small) * 255).astype(np.uint8)).resize((TEX, TEX), Image.BICUBIC)
    n = np.asarray(noise, float)[..., None] / 255.0 - 0.5
    return Image.fromarray(np.clip(np.asarray(im, float) * (1 + n * amount), 0, 255).astype(np.uint8))


def shade(im, top, bottom, until=1.0):
    y = np.clip(np.linspace(0, 1, TEX) / until, 0, 1)[:, None, None]
    return Image.fromarray(np.clip(np.asarray(im, float) * (top + (bottom - top) * y), 0, 255).astype(np.uint8))


def band(d, v, wide, color, ink=2):
    y = v * TEX
    d.rectangle([0, y - wide / 2 - ink, TEX, y + wide / 2 + ink], fill=INK)
    d.rectangle([0, y - wide / 2, TEX, y + wide / 2], fill=rgb(color))
    d.rectangle([0, y - wide / 2, TEX, y - wide / 2 + max(1, wide * 0.25)], fill=tuple(min(255, int(c * 1.22)) for c in rgb(color)))


def spot(d, u, v, r, color):
    x, y = u * TEX, v * TEX
    d.ellipse([x - r - 2, y - r - 2, x + r + 2, y + r + 2], fill=INK)
    d.ellipse([x - r, y - r, x + r, y + r], fill=rgb(color))
    d.ellipse([x - r * 0.5, y - r * 0.6, x, y - r * 0.1], fill=(255, 246, 220))


def swatch(d, u, v, size, color):
    """A patch of plain colour for the plates."""
    d.rectangle([u * TEX - size, v * TEX - size, u * TEX + size, v * TEX + size], fill=rgb(color))


def hair():
    """Points all over the hero's hair, on the model that is in the game now."""
    doc, blob = glb.load(os.path.join(ROOT, "assets", "characters", "hero", "hero.glb"))
    prim = doc["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    v, marks = (glb.accessor(doc, blob, at[k]).astype(float) for k in ("POSITION", "TEXCOORD_1"))
    t = glb.accessor(doc, blob, prim["indices"]).reshape(-1, 3)
    t = t[(marks[t, 1] > 0.5).all(1)]
    share = np.array([(i, j, 4 - i - j) for i in range(5) for j in range(5 - i)]) / 4.0
    return np.unique(np.einsum("kc,tcj->tkj", share, v[t]).reshape(-1, 3).round(4), axis=0)


def outermost(start, way, v, t):
    """How far each ray gets before it leaves the mesh for good; 0 where it misses."""
    a, e1, e2 = v[t[:, 0]], v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]
    out = np.zeros(len(way))
    for i in range(0, len(way), 2000):
        o, d = start[i:i + 2000, None], way[i:i + 2000, None]
        p = np.cross(d, e2[None])
        det = (p * e1).sum(2)
        det = np.where(np.abs(det) < 1e-12, 1e-12, det)
        s = o - a
        u = (s * p).sum(2) / det
        q = np.cross(s, e1[None])
        w = (d * q).sum(2) / det
        far = (e2 * q).sum(2) / det
        out[i:i + 2000] = np.where((u >= -1e-6) & (w >= -1e-6) & (u + w <= 1 + 1e-6) & (far > 0), far, 0).max(1)
    return out


def fit(mesh, ring=0.0, air=0.004, middle=(0.0, 1.0, 0.0)):
    """Lets a hat out until no hair comes through it, in one smooth swell so that it keeps its shape.
    A band (ring: how far out its outer face lies) grows level, and only for the hair at that face's own height: what is
    above it falls over its sloped top. Everything else grows from the middle of the head."""
    pts, c = hair(), np.array(middle)

    def ways(p):
        d = p - c
        if ring:
            d = d * [1, 0, 1]
        r = np.maximum(np.linalg.norm(d, axis=1), 1e-9)
        return d / r[:, None], r

    def swell(d):
        x, y, z = d[:, 0] ** 2, d[:, 1], d[:, 2]  # the same on both sides
        if ring:
            turn = np.arccos(np.clip(z, -1, 1))
            return np.stack([np.cos(k * turn) for k in range(5)], 1)
        return np.stack([x ** i * y ** j * z ** k for i in range(3) for j in range(5) for k in range(5) if 2 * i + j + k <= 4], 1)

    # only the farthest hair in every direction matters
    way, r = ways(pts)
    level = pts[:, 1] / 0.006 if ring else np.degrees(np.arcsin(np.clip(way[:, 1], -1, 1))) / 3
    cell = np.round(np.degrees(np.arctan2(way[:, 0], way[:, 2])) / 3) * 10000 + np.round(level)
    order = np.lexsort((-r, cell))
    pts = pts[order[np.unique(cell[order], return_index=True)[1]]]
    way, r = ways(pts)
    start = np.where([bool(ring)] * 3, pts * [0, 1, 0] + c * [1, 0, 1], c)
    v, t = np.array(mesh.v, float), np.array(mesh.t)
    grown = np.zeros(len(way))
    for _ in range(6):
        reach = outermost(start, way, v, t)
        need = r + air - reach
        under = reach - grown > max(ring, 1e-6)
        if not under.any() or need[under].max() <= 0:
            break
        own = ways(v)[0]
        a, b = swell(way[under]), swell(own)
        rows, want = np.vstack([a, b]), np.concatenate([np.maximum(need[under], 0), np.zeros(len(b))])
        k = np.zeros(rows.shape[1])
        for _ in range(60):  # as little as it takes, but nowhere less than the hair needs
            short = np.concatenate([a @ k < need[under], b @ k < 0])
            w = np.where(short, 30.0, 0.3)
            k = np.linalg.lstsq(np.vstack([rows * w[:, None], np.eye(len(k)) * 1e-3]), np.concatenate([want * w, np.zeros(len(k))]), rcond=None)[0]
        most = need[under].max()
        v = v + own * np.clip(b @ k, 0, most)[:, None]
        grown += np.clip(swell(way) @ k, 0, most)
    mesh.v = [tuple(p) for p in v]
    reach = outermost(start, way, v, t)
    under = reach - grown > max(ring, 1e-6)
    print("  hair left outside: %d of %d points, most %.1f mm" % ((r > reach)[under].sum(), under.sum(), max(0, (r - reach)[under].max() * 1000)))


def finish(name, mesh, im):
    folder = os.path.join(ROOT, "assets", "props", name)
    os.makedirs(folder, exist_ok=True)
    out = io.BytesIO()
    im.save(out, "PNG", optimize=True)
    n = mesh.normals()
    glb.save(os.path.join(folder, name + ".glb"), name, np.array(mesh.v), n, np.array(mesh.uv), np.array(mesh.t), out.getvalue())
    v = np.array(mesh.v)
    print("%-22s %4d tris %4d verts  y %.3f..%.3f  r %.3f" % (name, len(mesh.t), len(v), v[:, 1].min(), v[:, 1].max(),
                                                            np.hypot(v[:, 0], v[:, 2]).max()))


LEAF = [(0, -0.06), (0.018, -0.03), (0.022, 0.01), (0.012, 0.045), (0, 0.07), (-0.012, 0.04), (-0.02, 0.005), (-0.016, -0.032)]
DIAMOND = [(0, -0.036), (0.022, 0), (0, 0.042), (-0.022, 0)]


# ---------------------------------------------------------------- hats
def rain_kasa():
    m = Mesh()
    lathe(m, [(0.001, 1.312), (0.03, 1.300), (0.13, 1.232), (0.24, 1.150), (0.335, 1.076), (0.343, 1.060), (0.328, 1.056),
              (0.24, 1.124), (0.13, 1.206), (0.001, 1.282)], 26, 0.02, 0.98)
    im = shade(canvas("c99653"), 1.12, 0.92, 0.5)
    d = ImageDraw.Draw(im)
    for i in range(26):  # split bamboo, tied in rings
        x = i * TEX / 26
        d.line([x, 0, x, TEX], fill=rgb("8d5c31"), width=2)
    for v in (0.10, 0.2, 0.31, 0.42):
        d.line([0, v * TEX, TEX, v * TEX], fill=rgb("7a4b2a"), width=3)
        d.line([0, v * TEX + 3, TEX, v * TEX + 3], fill=rgb("ecc27e"), width=1)
    band(d, 0.485, 9, "6e4227")
    d.rectangle([0, 0.55 * TEX, TEX, TEX], fill=rgb("7b5233"))
    d.rectangle([0, 0, TEX, 0.055 * TEX], fill=rgb("a13a34"))
    tilt(m, -7)
    fit(m)
    finish("cos_woven_rain_kasa", m, grain(im, 0.16, 3))


def ferry_hat():
    m = Mesh()
    # a tall soft crown leaning back, over a brim turned up at the sides
    lathe(m, [(0.001, 1.262), (0.13, 1.262), (0.205, 1.246), (0.232, 1.205), (0.246, 1.105), (0.252, 1.062), (0.300, 1.050),
              (0.338, 1.074), (0.334, 1.058), (0.298, 1.030), (0.244, 1.036), (0.236, 1.09), (0.2, 1.21), (0.001, 1.236)], 24, 0.02, 0.98,
          (1.0, 1.02))
    im = shade(canvas("35538f"), 1.18, 0.86, 0.55)
    d = ImageDraw.Draw(im)
    band(d, 0.425, 20, "d99a45")
    d.line([0, 0.27 * TEX, TEX, 0.27 * TEX], fill=rgb("5c7fc0"), width=3)
    band(d, 0.575, 6, "e8b765")
    d.rectangle([0, 0.62 * TEX, TEX, TEX], fill=rgb("263a66"))
    im = grain(im, 0.12, 5)
    d = ImageDraw.Draw(im)
    swatch(d, 0.12, 0.9, 16, "f3e6c4")
    swatch(d, 0.32, 0.9, 16, "c8413d")
    start = len(m.v)
    plate(m, [(x * 1.5, y * 1.9) for x, y in LEAF], 0.014, 0.12, 0.9)
    m.transform(turn_y(78) @ turn_z(-24), np.array([0.258, 1.205, 0.03]), start)
    start = len(m.v)
    plate(m, DIAMOND, 0.022, 0.32, 0.9)
    m.transform(turn_y(80), np.array([0.262, 1.095, 0.045]), start)
    tilt(m, -6)
    fit(m)
    finish("cos_ferry_hat", m, im)


# ---------------------------------------------------------------- capes
def pine_cape():
    m = Mesh()
    sweep(m, [(0.105, 0.112, 0.752), (0.165, 0.140, 0.722), (0.196, 0.158, 0.675), (0.204, 0.172, 0.590), (0.212, 0.186, 0.490),
              (0.226, 0.204, 0.385), (0.236, 0.216, 0.330)], 92, 18, 0.017)
    im = shade(canvas("3f7a55"), 1.2, 0.72, 0.86)
    d = ImageDraw.Draw(im)
    for i in range(9):
        x = (i + 0.5) * TEX / 9
        d.line([x, 0.2 * TEX, x + 3, 0.86 * TEX], fill=rgb("2c5a41"), width=5)
    d.rectangle([0, 0, TEX, 0.17 * TEX], fill=rgb("8fae5a"))
    d.line([0, 0.17 * TEX, TEX, 0.17 * TEX], fill=INK, width=3)
    band(d, 0.80, 8, "d8a24a")
    # one pale leaf low on the back
    x, y = TEX * 0.5, TEX * 0.56
    leaf = [(x + a * 520, y - b * 520) for a, b in LEAF]
    d.polygon(leaf, fill=rgb("efe3b8"), outline=INK)
    d.line([x, y + 30, x, y - 32], fill=rgb("8a7a48"), width=2)
    d.rectangle([0, 0.87 * TEX, TEX, TEX], fill=rgb("234635"))
    im = grain(im, 0.14, 7, (14, 1))
    d = ImageDraw.Draw(im)
    swatch(d, 0.9, 0.96, 9, "e8b14e")
    for side in (-1, 1):
        start = len(m.v)
        plate(m, DIAMOND, 0.020, 0.9, 0.96)
        m.transform(turn_y(side * 52), np.array([side * 0.150, 0.712, 0.075]), start)
    finish("cos_pine_cape", m, im)


def dockworker_mantle():
    m = Mesh()
    sweep(m, [(0.108, 0.114, 0.756), (0.172, 0.142, 0.728), (0.212, 0.162, 0.676), (0.226, 0.178, 0.610), (0.236, 0.194, 0.520),
              (0.242, 0.204, 0.470)], 112, 20, 0.018)
    im = shade(canvas("2f5c8a"), 1.15, 0.8, 0.86)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, TEX, 0.36 * TEX], fill=rgb("8d5a35"))
    d.line([0, 0.36 * TEX, TEX, 0.36 * TEX], fill=INK, width=4)
    for i in range(0, TEX, 12):
        d.line([i, 0.32 * TEX, i + 6, 0.32 * TEX], fill=rgb("e0b070"), width=2)
    for i in range(8):  # the harbour's wave
        x = i * TEX / 8
        d.arc([x, 0.6 * TEX, x + TEX / 8, 0.72 * TEX], 180, 360, fill=rgb("f0e6cc"), width=5)
    band(d, 0.80, 8, "f0e6cc")
    d.rectangle([0, 0.87 * TEX, TEX, TEX], fill=rgb("1f3552"))
    im = grain(im, 0.14, 9, (12, 1))
    d = ImageDraw.Draw(im)
    swatch(d, 0.9, 0.96, 9, "e8b14e")
    for side in (-1, 1):
        start = len(m.v)
        plate(m, DIAMOND, 0.020, 0.9, 0.96)
        m.transform(turn_y(side * 40), np.array([side * 0.120, 0.722, 0.108]), start)
    finish("cos_dockworker_mantle", m, im)


# ---------------------------------------------------------------- helmets
def dome(m, segments=22, low=1.010):
    lathe(m, [(0.001, 1.268), (0.09, 1.258), (0.165, 1.226), (0.222, 1.168), (0.254, 1.092), (0.268, low + 0.01), (0.284, low - 0.006),
              (0.270, low - 0.014), (0.248, low + 0.01), (0.236, 1.09), (0.19, 1.18), (0.001, 1.244)], segments, 0.02, 0.98)


def driftwood_cap():
    m = Mesh()
    dome(m)
    im = shade(canvas("8a5735"), 1.2, 0.88, 0.5)
    im = grain(im, 0.4, 11, (3, 60))
    d = ImageDraw.Draw(im)
    for u in (0.0, 0.25, 0.5, 0.75, 1.0):  # iron straps over the crown
        x = u * TEX
        d.rectangle([x - 11, 0, x + 11, 0.5 * TEX], fill=INK)
        d.rectangle([x - 8, 0, x + 8, 0.5 * TEX], fill=rgb("8494a3"))
        d.rectangle([x - 8, 0, x - 4, 0.5 * TEX], fill=rgb("b9c6d0"))
    band(d, 0.485, 20, "7d8d9c")
    for i in range(8):
        spot(d, (i + 0.5) / 8, 0.485, 4, "c8d2da")
    d.rectangle([0, 0.56 * TEX, TEX, TEX], fill=rgb("3d2a22"))
    tilt(m, -9)
    fit(m)
    finish("hlm_driftwood_cap", m, im)


def cedar_kabuto():
    m = Mesh()
    dome(m)
    # the lacquered neck guard behind
    sweep(m, [(0.262, 0.262, 1.02), (0.292, 0.296, 0.962), (0.312, 0.318, 0.905)], 96, 14, 0.018, 0.40)
    im = canvas("a8372f")
    im = shade(im, 1.22, 0.8, 0.5)
    d = ImageDraw.Draw(im)
    for i in range(12):
        x = (i + 0.5) * TEX / 12
        d.line([x, 0, x, 0.44 * TEX], fill=rgb("6f1f22"), width=3)
    band(d, 0.485, 20, "dca548")
    for i in range(12):
        spot(d, i / 12 + 1 / 24, 0.485, 3, "fbe3a0")
    d.rectangle([0, 0.56 * TEX, TEX, TEX], fill=rgb("3b1d22"))
    im = grain(im, 0.1, 13)
    d = ImageDraw.Draw(im)
    swatch(d, 0.1, 0.9, 16, "f0bd58")
    swatch(d, 0.3, 0.9, 16, "f7ecd0")
    for side in (-1, 1):  # the gold horns
        start = len(m.v)
        plate(m, [(0.012, -0.01), (0.075, 0.028), (0.128, 0.098), (0.146, 0.172), (0.098, 0.112), (0.046, 0.062), (0.008, 0.036)], 0.020, 0.1, 0.9)
        m.transform(np.diag([side, 1, 1]).astype(float), np.zeros(3), start)
        if side < 0:  # mirrored: turn its faces back out
            first = next(i for i, t in enumerate(m.t) if min(t) >= start)
            m.t[first:] = [t[::-1] for t in m.t[first:]]
        m.transform(turn_x(-14), np.array([0, 1.056, 0.258]), start)
    start = len(m.v)
    plate(m, [(x * 1.35, y * 1.35) for x, y in DIAMOND], 0.030, 0.3, 0.9)
    m.transform(turn_x(-10), np.array([0, 1.062, 0.274]), start)
    tilt(m, -9)
    fit(m)
    finish("hlm_cedar_kabuto", m, im)


def headband(name, cloth, trim, gem, crest):
    m = Mesh()
    # its inner edge runs well into the hair, so no gap shows from above
    lathe(m, [(0.150, 1.072), (0.226, 1.052), (0.243, 1.030), (0.240, 1.004), (0.150, 0.996), (0.150, 1.072)], 30, 0.02, 0.60, (1.0, 1.0))
    im = shade(canvas(cloth), 1.15, 0.85, 0.6)
    d = ImageDraw.Draw(im)
    band(d, 0.20, 5, trim)
    band(d, 0.325, 5, trim)
    im = grain(im, 0.12, 17)
    d = ImageDraw.Draw(im)
    swatch(d, 0.1, 0.86, 16, gem)
    swatch(d, 0.3, 0.86, 16, trim)
    swatch(d, 0.5, 0.86, 16, cloth)
    if crest:  # two swept wings and a stone
        for side in (-1, 1):
            start = len(m.v)
            first = len(m.t)
            plate(m, [(0.012, -0.022), (0.060, -0.004), (0.108, 0.030), (0.142, 0.082), (0.092, 0.050), (0.044, 0.030), (0.010, 0.026)], 0.018, 0.3, 0.86)
            m.transform(np.diag([side, 1, 1]).astype(float), np.zeros(3), start)
            if side < 0:
                m.t[first:] = [t[::-1] for t in m.t[first:]]
            m.transform(turn_y(side * 20), np.array([side * 0.004, 1.026, 0.240]), start)
        start = len(m.v)
        plate(m, DIAMOND, 0.028, 0.1, 0.86)
        m.transform(np.eye(3), np.array([0, 1.030, 0.252]), start)
    else:  # an iron plate in front, and the knot's two tails behind
        start = len(m.v)
        plate(m, [(-0.052, -0.021), (0.052, -0.021), (0.060, 0.0), (0.052, 0.021), (-0.052, 0.021), (-0.060, 0.0)], 0.018, 0.1, 0.86)
        m.transform(np.eye(3), np.array([0, 1.027, 0.242]), start)
        for side in (-1, 1):
            start = len(m.v)
            plate(m, [(-0.017, 0.0), (0.017, 0.0), (0.024, -0.10), (0.010, -0.148), (-0.004, -0.128), (-0.020, -0.142)], 0.014, 0.5, 0.86)
            m.transform(turn_x(12) @ turn_z(side * 15), np.array([side * 0.014, 1.026, -0.246]), start)
    tilt(m, -7)
    fit(m, ring=0.236)
    finish(name, m, im)


ALL = {"rain_kasa": (), "ferry_hat": (), "pine_cape": (), "dockworker_mantle": (), "driftwood_cap": (), "cedar_kabuto": (),
       "headband": ("hlm_driftwood_band", "3c5f99", "c7894b", "9fb0be", False)}


def build(job):
    globals()[job[0]](*job[1])


if __name__ == "__main__":
    jobs = list(ALL.items()) + [("headband", ("hlm_cedar_circlet", "586b86", "dfe8ee", "58c7ac", True))]
    with ProcessPoolExecutor(len(jobs)) as pool:
        list(pool.map(build, jobs))
