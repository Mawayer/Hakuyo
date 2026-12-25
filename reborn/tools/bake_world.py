"""Bakes the whole world of Hakuyo Reborn: ground, painted light, trees, buildings, what blocks and what carries you.

    python reborn/tools/bake_world.py        about half a minute; writes reborn/data and reborn/tex
    ... --paint                               also paints the tiles, leaves and noise again

x is east, z is south, y is up, metres. The camera's first look is north (-z): meadow, town and its tree, stair, summit.
The modelling kit and the painted tiles are the ones the Dusk Coast was built with (tools/coast/island).
"""
from pathlib import Path
import json
import math
import sys
import time
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).parent
OUT = HERE.parent
KIT = OUT.parent / "tools" / "coast" / "island"
sys.path.insert(0, str(KIT))
import nature  # noqa: E402
import tiles  # noqa: E402
from shape import Piece, creased, ball, tile, turned, unit  # noqa: E402

JOINERY, FESTIVAL, SALVAGE, SHORE = range(4)
HALF = 180.0
CELL = 1.5
N = int(2 * HALF / CELL) + 1  # 241
TEX = 2048
SUN = np.array([-0.60, 0.62, -0.34])
SUN /= np.linalg.norm(SUN)
VOID = -46.0
began = time.time()


def say(*a):
    print("[world] %5.1f s" % (time.time() - began), *a, flush=True)


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(n, metres, seed, slope=1.9):
    """Smooth noise over the whole square, about -1 to 1."""
    r = np.random.default_rng(seed)
    f = np.fft.rfft2(r.standard_normal((n, n)))
    k = np.hypot(np.fft.fftfreq(n)[:, None], np.fft.rfftfreq(n)[None]) * n / (2 * HALF)
    f *= np.where(k < 0.4 / metres, 0, 1 / np.maximum(k, 1 / metres) ** slope)
    out = np.fft.irfft2(f, s=(n, n))
    return np.clip(out / out.std() * 0.5, -1.5, 1.5)


def smax(a, b, k):
    h = np.clip(0.5 + 0.5 * (a - b) / k, 0, 1)
    return b + (a - b) * h + k * h * (1 - h)


# ------------------------------------------------------------------ the lie of the land
POOLS = [(-116, -14, 11.0, 15.0), (-101, -27, 8.0, 13.2), (-99, -7, 8.5, 12.4), (-86, -18, 7.0, 10.6), (-85, 1, 7.5, 9.6), (-104, 11, 8.0, 11.2),
         (-72, -9, 6.0, 8.0), (-76, 15, 7.0, 7.4), (-93, 26, 8.0, 8.6), (-113, 28, 7.5, 9.8), (-126, 8, 7.0, 12.6)]
RAMPS = [  # from x, z, y  to x, z, y, half width
    ((0, 66, 4.6), (0, 47, 12.0), 7.0),
    ((-36, 88, 4.0), (-80, 40, 6.6), 7.5),
    ((36, 88, 4.0), (82, 38, 8.6), 7.5)]
STAIR = ((0, -14, 12.0), (0, -82, 46.0), 5.2)
BRIDGES = [((-35.5, 16, 12.0), (-62, 8, 8.6), 2.6, 2.6), ((35.5, 16, 12.0), (62, 6, 10.2), 2.6, 2.6)]
SUMMIT = (0.0, -112.0, 46.0)
TOWN = (0.0, 20.0, 12.0)
RITUAL = (108.0, -8.0, 10.0)


def heights(x, z, res):
    n1, n2, n3 = noise(res, 40, 1), noise(res, 16, 2), noise(res, 70, 3)
    wob = 3.2 * n2 + 3.5 * n1
    H = np.full(x.shape, VOID)

    def region(d, h, wide=8.0, k=1.2):
        nonlocal H
        H = smax(h - 62 * ss(0, wide, d) - 0.8 * np.maximum(d - wide, 0), H, k)
    # the starting meadow
    region(np.hypot(x / 1.12, (z - 106)) - 47 + wob, 4.0 + 1.5 * n1 + 0.7 * n2 + 2.2 * ss(20, 46, np.hypot(x, z - 106)) * np.maximum(n3, 0))
    # the west, warm springs in steps
    west = 6.4 + 7.5 * ss(-60, -122, x) + 1.0 * n1
    region(np.hypot(x + 98, z - 4) - 42 + wob, west)
    # the maple hollow
    region(np.hypot(x - 100, z + 2) - 44 + wob, 10.0 + 2.4 * n1 * ss(12, 24, np.hypot(x - RITUAL[0], z - RITUAL[1])) + 0.6 * n2)
    # the summit
    region(np.hypot(x - SUMMIT[0], z - SUMMIT[1]) - 33 + 0.6 * wob, SUMMIT[2] + 0.0 * x, 10)
    # the town on its table
    region(np.hypot(x - TOWN[0], z - TOWN[1]) - 36 + 0.5 * wob, TOWN[2] + 0.0 * x, 7)

    def along(a, b):
        ax, az, ay = a
        bx, bz, by = b
        vx, vz = bx - ax, bz - az
        t = np.clip(((x - ax) * vx + (z - az) * vz) / (vx * vx + vz * vz), 0, 1)
        return np.hypot(x - ax - vx * t, z - az - vz * t), ay + (by - ay) * t, t
    for a, b, w in RAMPS:
        d, h, t = along(a, b)
        region(d - w - 2.5 + 0.35 * wob, h, 8, 0.4)
        H = H + (h - H) * (1 - ss(w - 2.5, w + 1.0, d))
    a, b, w = STAIR
    d, h, t = along(a, b)
    region(d - w - 5.0 + 0.35 * wob, h - 0.6, 9, 0.4)
    H = H + (h - H) * (1 - ss(w, w + 1.4, d))
    # flat places
    for cx, cz, y, r, soft in [(TOWN[0], TOWN[1], TOWN[2], 30, 5), (SUMMIT[0], SUMMIT[1], SUMMIT[2], 27, 4), (RITUAL[0], RITUAL[1], RITUAL[2], 13, 8), (0, 126, 4.2, 8, 10)]:
        d = np.hypot(x - cx, z - cz)
        H = H + (y - H) * (1 - ss(r, r + soft, d))
    # basins with a raised lip
    for cx, cz, r, y in sorted(POOLS, key=lambda p: p[3]):
        q = np.arctan2(z - cz, x - cx)
        rr = r * (1 + 0.07 * np.sin(3 * q + cx) + 0.05 * np.sin(5 * q + cz))
        d = np.hypot(x - cx, z - cz) - rr
        H = H + (y + 0.22 - H) * (1 - ss(0.4, 5.0, d)) * (d > -0.2)
        H = np.where(d <= -0.2, y + 0.22 - 0.95 * ss(-0.2, -2.4, d), H)
    return H


g = np.linspace(-HALF, HALF, N)
gx, gz = np.meshgrid(g, g)
H = heights(gx, gz, N)
# grids of other sizes would draw other noise: every map below reads this one
say("ground", N, "x", N, "from %.1f to %.1f" % (H.min(), H.max()))


def h_at(x, z):
    u = np.clip((np.asarray(x, float) + HALF) / CELL, 0, N - 1.001)
    v = np.clip((np.asarray(z, float) + HALF) / CELL, 0, N - 1.001)
    i, j = u.astype(int), v.astype(int)
    u, v = u - i, v - j
    return (H[j, i] * (1 - u) + H[j, i + 1] * u) * (1 - v) + (H[j + 1, i] * (1 - u) + H[j + 1, i + 1] * u) * v


def slope_at(x, z):
    e = 1.0
    return np.hypot(h_at(np.asarray(x) + e, z) - h_at(np.asarray(x) - e, z), h_at(x, np.asarray(z) + e) - h_at(x, np.asarray(z) - e)) / (2 * e)


# ------------------------------------------------------------------ pieces
LIB = {}  # name -> (verts, indices, kind)
raw = np.load(KIT / "pieces.npz")
for k in raw.files:
    if k.endswith(".v"):
        LIB[k[:-2]] = (raw[k], raw[k[:-2] + ".i"].reshape(-1, 3), "kit")


def as_piece(name):
    v, i, _ = LIB[name]
    p = Piece()
    p.v, p.i, p.n = [v.astype(float)], [i.astype(int)], len(v)
    return p


def merged(*names):
    p = Piece()
    for n in names:
        p.join(as_piece(n))
    return p.done()


def add(name, piece, kind="kit"):
    LIB[name] = (*piece, kind)


add("House1", merged("FisherHouse", "FisherHouseRoof"))
add("House2", merged("NetHouse", "NetHouseRoof"))
add("Shrine", merged("TideShrine", "TideShrineRoof"))


def lathe(p, profile, sheet, index, sides=24, shade=1.0, at=(0, 0, 0)):
    """Something turned round the y axis: a list of (radius, height) from the bottom up."""
    pr = np.array(profile, float)
    d = np.gradient(pr, axis=0)
    pos, nrm, uv = [], [], []
    for k, (r, y) in enumerate(pr):
        for j in range(sides + 1):
            a = 2 * np.pi * j / sides
            pos.append((r * np.cos(a) + at[0], y + at[1], r * np.sin(a) + at[2]))
            nrm.append((d[k, 1] * np.cos(a), -d[k, 0], d[k, 1] * np.sin(a)))
            uv.append((j / sides * 3 % 1.0001, 1 - k / (len(pr) - 1)))
    m = sides + 1
    t = [q for k in range(len(pr) - 1) for j in range(sides) for q in ((k * m + j, (k + 1) * m + j, (k + 1) * m + j + 1), (k * m + j, (k + 1) * m + j + 1, k * m + j + 1))]
    p.add(pos, nrm, tile(sheet, index, uv), shade, t)


def great_bell():
    p = Piece()
    lathe(p, [(0.0, 0.25), (1.5, 0.25), (1.72, 0.0), (1.8, 0.12), (1.62, 0.55), (1.5, 1.2), (1.42, 1.3), (1.42, 1.5), (1.36, 1.6), (1.28, 2.5), (1.14, 3.1), (0.8, 3.5), (0.3, 3.68), (0.0, 3.7)], FESTIVAL, 3, 28)
    for k in range(4):
        R = turned(90 * k)
        p.block(R @ np.array([0, 2.05, 1.32]), (0.30, 0.9, 0.12), FESTIVAL, 2, 0.02, R)
        p.block(R @ np.array([0, 1.0, 1.55]), (0.55, 0.55, 0.10), FESTIVAL, 9, 0.05, R)
    p.limb([[-0.3, 3.6, 0], [-0.25, 4.1, 0], [0.25, 4.1, 0], [0.3, 3.6, 0]], [0.12] * 4, FESTIVAL, 3, 8)
    return p.done()


def bell_frame():
    p = Piece()
    for s in (-1, 1):
        for q in (-1, 1):
            p.limb([[s * 3.5, -0.4, q * 1.5], [s * 3.0, 3.6, q * 0.9], [s * 2.6, 7.4, q * 0.35]], [0.32, 0.28, 0.24], FESTIVAL, 1, 9)
        p.block((s * 3.15, 2.6, 0), (0.28, 0.32, 2.9), FESTIVAL, 0)
        p.block((s * 3.45, 0.1, 0), (1.2, 0.7, 4.4), SHORE, 4, 0.08)
    p.block((0, 7.2, 0), (7.6, 0.46, 0.5), FESTIVAL, 1, 0.05)
    p.block((0, 7.75, 0), (8.8, 0.3, 1.5), FESTIVAL, 5, 0.05)
    for s in (-1, 1):  # a roof of two slopes
        R = np.array([[1, 0, 0], [0, math.cos(0.5 * s), -math.sin(0.5 * s)], [0, math.sin(0.5 * s), math.cos(0.5 * s)]])
        p.block((0, 8.25, 0.85 * s), (9.6, 0.22, 2.2), FESTIVAL, 4, 0.04, R)
    p.block((0, 8.85, 0), (9.9, 0.34, 0.42), FESTIVAL, 3, 0.05)
    p.limb([[-2.2, 7.0, 0], [-1.1, 6.35, 0.1], [0, 6.15, 0.12], [1.1, 6.35, 0.1], [2.2, 7.0, 0]], [0.13, 0.19, 0.22, 0.19, 0.13], SALVAGE, 7, 8, long=2)
    return p.done()


def torii(high, wide, dark=False):
    p = Piece()
    r = 0.052 * high
    red = 1 if not dark else 0
    for s in (-1, 1):
        p.limb([[s * wide * 0.5, 0, 0], [s * wide * 0.485, high * 0.5, 0], [s * wide * 0.46, high * 0.94, 0]], [r * 1.12, r, r * 0.94], FESTIVAL, 2, 12)
        lathe(p, [(r * 1.7, -0.6), (r * 1.7, high * 0.07), (r * 1.35, high * 0.09), (r * 1.2, high * 0.10)], SHORE, 2, 12, at=(s * wide * 0.5, 0, 0))
        lathe(p, [(r * 1.18, high * 0.885), (r * 1.25, high * 0.90), (r * 1.25, high * 0.93), (r * 1.0, high * 0.945)], FESTIVAL, 3, 12, at=(s * wide * 0.462, 0, 0))
    p.block((0, high * 0.77, 0), (wide * 1.12, high * 0.062, r * 1.3), FESTIVAL, 2, 0.03)
    xs = np.linspace(-1, 1, 9)
    for a, b in zip(xs, xs[1:]):  # the lintel, lifting at its ends
        ya, yb = (high * (0.965 + 0.055 * abs(q) ** 2.4) for q in (a, b))
        c, l = (a + b) / 2, (b - a) * wide * 0.68
        t = math.atan2(yb - ya, l)
        R = np.array([[math.cos(t), -math.sin(t), 0], [math.sin(t), math.cos(t), 0], [0, 0, 1]])
        p.block((c * wide * 0.68, (ya + yb) / 2, 0), (l * 1.03, high * 0.055, r * 1.7), FESTIVAL, 2, 0.02, R)
        p.block((c * wide * 0.70, (ya + yb) / 2 + high * 0.045, 0), (l * 1.06, high * 0.04, r * 2.6), FESTIVAL, 4, 0.02, R)
    p.block((0, high * 0.865, r * 0.2), (wide * 0.10, high * 0.13, r * 0.7), FESTIVAL, 3, 0.03)
    p.block((0, high * 0.865, r * 0.62), (wide * 0.07, high * 0.10, 0.04), JOINERY, 8, 0.01)
    rope = [[x * wide * 0.44, high * (0.735 - 0.055 * (1 - x * x)), r * 1.1] for x in np.linspace(-1, 1, 11)]
    p.limb(rope, [high * 0.010 + high * 0.012 * (1 - abs(x)) for x in np.linspace(-1, 1, 11)], SALVAGE, 7, 7, long=3)
    for x in (-0.6, -0.2, 0.2, 0.6):
        y = high * (0.735 - 0.055 * (1 - x * x))
        for k in range(3):
            p.block((x * wide * 0.44 + (0.03 if k % 2 else -0.03) * high, y - high * (0.03 + 0.032 * k), r * 1.1), (high * 0.034, high * 0.034, 0.02), JOINERY, 7, 0.004)
    return p.done()


def bridge(length, half, rise):
    """A red arched bridge along +x, from x = 0; its walked line is rise * sin(pi t)."""
    p = Piece()
    n = int(length / 0.62)
    y = lambda t: rise * math.sin(math.pi * t)
    for k in range(n):
        t = (k + 0.5) / n
        lean = math.atan2(y((k + 1) / n) - y(k / n), length / n)
        R = np.array([[math.cos(lean), -math.sin(lean), 0], [math.sin(lean), math.cos(lean), 0], [0, 0, 1]])
        p.block((t * length, y(t) - 0.09, 0), (length / n * 1.0, 0.18, half * 2), JOINERY, 2 if k % 3 else 1, 0.02, R, 0.94 + 0.08 * ((k * 7) % 5) / 5)
    ts = np.linspace(0, 1, 15)
    for s in (-1, 1):
        p.limb([[t * length, y(t) + 1.12, s * half * 0.97] for t in ts], [0.11] * 15, FESTIVAL, 2, 8, long=4)
        p.limb([[t * length, y(t) + 0.62, s * half * 0.97] for t in ts], [0.06] * 15, FESTIVAL, 2, 6, long=4)
        p.limb([[t * length, y(t) - 0.34, s * half * 0.86] for t in ts], [0.24] * 15, FESTIVAL, 0, 6, long=4)
        for t in np.linspace(0.0, 1, 11):
            p.block((t * length, y(t) + 0.55, s * half * 0.97), (0.20, 1.35, 0.20), FESTIVAL, 2, 0.02)
            p.block((t * length, y(t) + 1.32, s * half * 0.97), (0.26, 0.20, 0.26), FESTIVAL, 3, 0.05)
    return p.done()


def stair_block(width, deep, high):
    p = Piece()
    n = 3
    for k in range(n):
        w = width / n
        p.block((-width / 2 + w * (k + 0.5), -high * 0.9, 0), (w * 0.985, high * 1.9, deep), SHORE, 4 if (k % 2) else 0, 0.05, None, 0.96 + 0.05 * k)
    return p.done()


def lamp_post():
    p = Piece()
    p.limb([[0, -0.3, 0], [0, 1.6, 0], [0, 3.1, 0]], [0.09, 0.075, 0.07], FESTIVAL, 0, 7)
    p.limb([[0, 2.85, 0], [0.4, 3.2, 0], [0.85, 3.1, 0]], [0.05, 0.05, 0.04], FESTIVAL, 0, 6)
    lathe(p, [(0.0, 2.2), (0.16, 2.2), (0.29, 2.38), (0.31, 2.6), (0.27, 2.82), (0.15, 2.96), (0.0, 2.96)], FESTIVAL, 15, 10, at=(0.85, 0, 0))
    lathe(p, [(0.17, 2.95), (0.18, 3.02), (0.0, 3.05)], FESTIVAL, 0, 8, at=(0.85, 0, 0))
    return p.done()


def stall(cloth, sheet):
    p = Piece()
    for x in (-1.5, 1.5):
        for z in (-0.8, 0.8):
            p.limb([[x, -0.1, z], [x, 2.5 + (0.35 if z < 0 else 0), z]], [0.07, 0.06], JOINERY, 0, 6)
    p.block((0, 0.5, 0.55), (3.0, 1.0, 0.7), JOINERY, 1, 0.04)
    p.block((0, 1.04, 0.55), (3.3, 0.10, 0.95), JOINERY, 3, 0.02)
    m = 8
    for k in range(m):
        x0, x1 = -1.8 + 3.6 * k / m, -1.8 + 3.6 * (k + 1) / m
        q = [(x0, 2.92, -1.1), (x1, 2.92, -1.1), (x1, 2.45, 1.35), (x0, 2.45, 1.35)]
        use = (sheet, cloth) if k % 2 else (FESTIVAL, 11)
        p.flat(q, *use, away=(0, 0, 0))
        p.flat([(a, b - 0.03, c) for a, b, c in q], *use, shade=0.62, away=(0, 9, 0))
        p.flat([(x0, 2.45, 1.35), (x1, 2.45, 1.35), (x1, 2.14, 1.4), (x0, 2.14, 1.4)], *use, away=(0, 2.4, 0))
    r = np.random.default_rng(cloth)
    for k in range(9):
        a = r.uniform(-1.4, 1.4)
        p.join(Piece())
        v, i = ball(1)
        s = r.uniform(0.10, 0.16)
        p.add(v * s + [a, 1.09 + s * 0.8, r.uniform(0.3, 0.85)], v, tile(FESTIVAL, int(r.choice([2, 3, 14, 6])), np.tile([0.5, 0.4], (len(v), 1))), 1.0, i)
    return p.done()


def ring_wall(radius, high, thick, sheet, index, sides=40, coping=0):
    p = Piece()
    for k in range(sides):
        a = 2 * np.pi * (k + 0.5) / sides
        R = turned(-math.degrees(a) + 90)
        l = 2 * math.pi * radius / sides
        p.block((radius * math.cos(a), high / 2 - 0.1, radius * math.sin(a)), (l * 0.985, high + 0.2, thick), sheet, index, 0.05, R, 0.94 + 0.10 * ((k * 5) % 7) / 7)
        p.block((radius * math.cos(a), high + 0.06, radius * math.sin(a)), (l * 1.0, 0.16, thick * 1.25), SHORE, coping, 0.04, R)
    return p.done()


def crystal(seed, tall):
    r = np.random.default_rng(seed)
    p = Piece()
    for k in range(6):
        a = 2 * np.pi * k / 6 + r.uniform(-0.3, 0.3)
        l = tall * (1.0 if k == 0 else r.uniform(0.35, 0.7))
        lean = np.array([math.cos(a), 0, math.sin(a)]) * (0.05 if k == 0 else 0.42) * l
        w = 0.13 * l + 0.07
        top, mid, low = lean + [0, l, 0], lean * 0.72 + [0, l * 0.72, 0], np.array([lean[0] * 0.1, -0.2, lean[2] * 0.1])
        ring = lambda c, q: [c + q * np.array([math.cos(t), 0, math.sin(t)]) for t in np.arange(5) * 2 * np.pi / 5]
        A, B = ring(low, w), ring(mid, w * 0.95)
        for j in range(5):
            m = (j + 1) % 5
            p.flat([A[j], A[m], B[m], B[j]], SHORE, 14, shade=0.95 + 0.12 * (j % 2), away=(low + mid) / 2)
            p.flat([B[j], B[m], top], SHORE, 14, shade=1.10 + 0.12 * (j % 2), away=(low + mid) / 2)
    return p.done()


def isle(seed, r0, deep):
    """A floating isle: a grassy lid (drawn by the ground's own colour) over hanging rock."""
    r = np.random.default_rng(seed)
    p = Piece()
    sides = 22
    prof = [(1.0, 0.0), (1.05, -0.05), (0.98, -0.13), (0.78, -0.28), (0.60, -0.46), (0.36, -0.72), (0.14, -0.93), (0.0, -1.0)]
    jag = r.normal(0, 0.07, sides)
    pts = np.zeros((len(prof), sides, 3))
    for k, (q, y) in enumerate(prof):
        for j in range(sides):
            a = 2 * np.pi * j / sides
            w = 1 + 0.06 * math.sin(3 * a + seed) + 0.04 * math.sin(5 * a + 2 * seed)
            f = r0 * q * w * (1 + (jag[j] if k > 1 else 0)) * (1 + (r.normal(0, 0.06) if 1 < k < 7 else 0))
            pts[k, j] = (f * math.cos(a), y * deep * (1 + (r.normal(0, 0.05) if 1 < k < 7 else 0)), f * math.sin(a))
    for k in range(1, len(prof) - 1):
        for j in range(sides):
            m = (j + 1) % sides
            p.flat([pts[k, j], pts[k, m], pts[k + 1, m], pts[k + 1, j]], SHORE, (4, 3, 3, 2, 2, 2, 2)[k - 1], shade=(1.05, 0.98, 0.9, 0.82, 0.74, 0.66, 0.6)[k - 1] * r.uniform(0.92, 1.08), away=(0, pts[k, j][1] * 0.8, 0))
    top = []
    for k, q in enumerate((0.0, 0.45, 0.8, 1.0, 1.05)):
        for j in range(sides):
            e = pts[1, j] if k == 4 else pts[0, j] * q
            top.append((e[0], 0.03 if k < 4 else -0.05 * deep, e[2]))
    q = Piece()
    t = []
    for k in range(4):
        for j in range(sides):
            m = (j + 1) % sides
            t += [(k * sides + j, (k + 1) * sides + m, (k + 1) * sides + j), (k * sides + j, k * sides + m, (k + 1) * sides + m)]
    top = np.array(top)
    q.add(top, np.tile([0, 1.0, 0], (len(top), 1)), top[:, [0, 2]] / 10, 1.0, t)
    return p.done(), q.done()


# ---- trees: a limb of bark and a cloud of cards
def cards(blobs, count, size, seed, cell, flat=0.75):
    """Leaf cards over a few round blobs. The normals look away from each blob, so a tree is lit as one soft thing."""
    r = np.random.default_rng(seed)
    b = np.array(blobs, float)
    area = b[:, 3] ** 2
    pick = r.choice(len(b), count, p=area / area.sum())
    mid = np.average(b[:, :3], axis=0, weights=area)
    V, T = [], []
    lo, hi = b[:, 1].min() - b[:, 3].max() * 0.6, b[:, 1].max() + b[:, 3].max() * 0.7
    for k in pick:
        c, rad = b[k, :3], b[k, 3]
        d = unit(r.standard_normal(3) * [1, 0.9, 1] + [0, 0.25, 0])
        at = c + d * rad * np.array([1, flat, 1]) * r.uniform(0.62, 1.0)
        face = unit(d + 0.65 * r.standard_normal(3))
        u = unit(np.cross(face, unit(r.standard_normal(3))))
        w = np.cross(face, u)
        s = size * r.uniform(0.75, 1.25)
        n = unit(0.6 * unit(at - mid) + 0.55 * d + [0, 0.18, 0])
        shade = 0.55 + 0.5 * np.clip((at[1] - lo) / (hi - lo), 0, 1) + r.uniform(-0.05, 0.07)
        o = len(V)
        uv0 = np.array([cell % 2, cell // 2]) * 0.5
        flip = r.integers(2)
        for a, e in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            q = at + (u * a + w * e) * s * 0.5
            nn = unit(n + 0.35 * unit(q - at) * 0.6)
            uv = uv0 + 0.5 * np.array([(a * (1 if flip else -1) + 1) / 2 * 0.96 + 0.02, (e + 1) / 2 * 0.96 + 0.02])
            V.append([*q, *nn, *uv, shade])
        T += [(o, o + 1, o + 2), (o, o + 2, o + 3)]
    return np.array(V, "f4"), np.array(T)


def tree(seed, tall, spread, blobs, leaves, size, cell, girth, boughs=5):
    r = np.random.default_rng(seed)
    p = Piece()
    lean = r.normal(0, 0.10, 2) * tall
    line = np.array([[0, -0.4, 0], [lean[0] * 0.3, tall * 0.25, lean[1] * 0.1], [lean[0] * 0.2, tall * 0.48, lean[1] * 0.7], [lean[0], tall * 0.72, lean[1]]])
    k = np.linspace(0, 1, 8)
    line = np.column_stack([np.interp(k, np.linspace(0, 1, 4), line[:, c]) for c in range(3)])
    line[1:-1] = (line[:-2] + 2 * line[1:-1] + line[2:]) / 4
    p.limb(line, girth * np.array([2.1, 1.25, 1.02, 0.92, 0.82, 0.70, 0.56, 0.36]), SHORE, 5, 9, np.linspace(0.72, 1.05, 8), long=2)
    for a in np.arange(5) * 1.257 + seed:
        d = np.array([math.cos(a), 0, math.sin(a)])
        p.limb([[0, 1.5 * girth, 0], d * 1.5 * girth + [0, 0.6 * girth, 0], d * 3.4 * girth + [0, -0.12, 0]], np.array([0.8, 0.6, 0.15]) * girth, SHORE, 5, 6, [1, 0.9, 0.75])
    B = []
    for q in range(blobs):
        a = 2 * math.pi * q / blobs + r.uniform(-0.4, 0.4)
        far = spread * r.uniform(0.42, 0.72) if q else 0.0
        c = np.array([lean[0] + math.cos(a) * far, tall * r.uniform(0.66, 0.92) if q else tall * 0.98, lean[1] + math.sin(a) * far])
        B.append((*c, spread * r.uniform(0.40, 0.56) if q else spread * 0.55))
        if q <= boughs:
            root = line[4 + q % 3]
            p.limb([root, root * 0.4 + c * 0.6 + [0, -0.06 * tall, 0], c], np.array([0.5, 0.33, 0.12]) * girth, SHORE, 5, 6, [0.95, 0.85, 0.7])
    return p.done(), cards(B, leaves, size, seed + 50, cell)


for k in range(3):
    t, l = tree(11 + k, 6.6 + 0.8 * k, 3.7, 6, 62, 2.3, 0, 0.25)
    add("SakuraT%d" % k, t)
    add("SakuraL%d" % k, l, "leaf")
    t, l = tree(31 + k, 6.2 + 0.9 * k, 3.3, 6, 58, 2.1, 1, 0.23)
    add("MapleT%d" % k, t)
    add("MapleL%d" % k, l, "leaf")
t, l = tree(77, 29.0, 19.0, 17, 720, 5.4, 0, 1.75, 14)
add("GreatT", t)
add("GreatL", l, "leaf")
for k in range(2):
    v, i = cards([(0, 0.45, 0, 0.75), (0.5, 0.35, 0.3, 0.55)], 13, 1.15, 90 + k, 2)
    add("Bush%d" % k, (v, i), "leaf")


def bamboo(seed):
    r = np.random.default_rng(seed)
    p = Piece()
    B = []
    for k in range(5):
        x, z = r.uniform(-0.9, 0.9, 2)
        l = r.uniform(6.5, 9.5)
        bend = r.normal(0, 0.10, 2) * l
        line = [[x + bend[0] * q * q, l * q, z + bend[1] * q * q] for q in np.linspace(0, 1, 7)]
        p.limb(line, [0.085, 0.085, 0.08, 0.075, 0.065, 0.05, 0.02], SHORE, 9, 6, np.linspace(0.85, 1.2, 7), long=3)
        for q in (0.62, 0.78, 0.93):
            B.append((x + bend[0] * q * q, l * q, z + bend[1] * q * q, 0.85))
    return p.done(), cards(B, 34, 1.5, seed, 3)


for k in range(2):
    t, l = bamboo(140 + k)
    add("BambooT%d" % k, t)
    add("BambooL%d" % k, l, "leaf")

add("Bell", great_bell())
add("BellFrame", bell_frame())
add("ToriiBig", torii(15.0, 17.0))
add("Torii", torii(6.6, 9.6))
add("Post", lamp_post())
add("Stall0", stall(14, FESTIVAL))
add("Stall1", stall(10, SALVAGE))
add("Stall2", stall(15, JOINERY))
add("Ring", ring_wall(6.4, 0.75, 0.55, SHORE, 4))
add("Step", stair_block(10.4, 1.06, 0.50))
for k in range(2):
    add("Crystal%d" % k, crystal(5 + k, 2.4))
for k in range(4):
    add("Rock%d" % k, nature.rock(200 + k, np.array([(1.6, 1.1, 1.3), (2.6, 1.7, 2.0), (1.2, 2.0, 1.1), (3.6, 2.6, 2.7)][k]), 13, 2, 3 if k % 2 else 4, 10 if k != 2 else None))
for k, (a, b, w, rise) in enumerate(BRIDGES):
    add("Bridge%d" % k, bridge(math.hypot(b[0] - a[0], b[1] - a[1]), w, rise))

ISLES = [  # x, z, top, radius
    (-30, -30, 24.0, 6.5), (-44, -62, 35.0, 6.0), (-34, -92, 45.0, 5.0), (34, -34, 26.0, 7.0), (50, -68, 38.0, 5.5),
    (40, 118, 19.0, 6.5), (58, 96, 27.0, 5.0), (-62, 66, 22.0, 6.0), (-66, -50, 30.0, 5.0), (76, -58, 31.0, 6.0), (24, 56, 33.0, 5.5), (-24, -140, 58.0, 5.0)]
for k, (x, z, y, r) in enumerate(ISLES):
    rock, lid = isle(300 + k, r, r * 1.5)
    add("Isle%d" % k, rock)
    add("Lid%d" % k, lid, "lid")

# ------------------------------------------------------------------ setting it all down
rng = np.random.default_rng(2027)
PLACE = {}
ROUND = []  # x, z, r, bottom, top
BOX = []  # x, z, half x, half z, turn (rad), bottom, top, ridge (0 = flat; else metres the roof rises to the middle line)
SHADE = []  # canopies for the painted light: x, y, z, r, flat
WALLS = []  # x, z, hx, hz, turn, top
LAMPS = []  # x, y, z, reach, strength


def put(name, x, z, turn=0.0, size=1.0, y=None, tint=1.0):
    y = float(h_at(x, z)) if y is None else y
    PLACE.setdefault(name, []).append([round(float(q), 3) for q in (x, y, z, turn, size, tint)])
    return y


def tree_at(kind, x, z, size, y=None):
    k = int(rng.integers(3))
    a, t = rng.uniform(0, 2 * math.pi), rng.uniform(0, 1)
    y = put(kind + "T%d" % k, x, z, a, size, y)
    put(kind + "L%d" % k, x, z, a, size, y, t)
    ROUND.append([x, z, 0.42 * size, y - 1, y + 5.0 * size])
    SHADE.append([x, y + 5.6 * size, z, 3.6 * size, 0.7])


taken = []


def free(x, z, r):
    return all(math.hypot(x - a, z - b) > r + c for a, b, c in taken)


# the town
cx, cz, cy = TOWN
put("GreatT", cx, cz, 0.6, 1.0, cy + 0.6)
put("GreatL", cx, cz, 0.6, 1.0, cy + 0.6, 0.35)
put("Ring", cx, cz, 0, 1.0, cy)
ROUND.append([cx, cz, 2.6, cy - 2, cy + 20])
taken.append((cx, cz, 9))
for a in range(0, 360, 24):
    q = math.radians(a)
    SHADE.append([cx + 12 * math.cos(q), cy + 22, cz + 12 * math.sin(q), 6.5, 0.6])
SHADE.append([cx, cy + 25, cz, 10, 0.7])
for k, (deg, dist, kind, size) in enumerate([(28, 27, "House1", 1.65), (52, 26.5, "House2", 1.7), (128, 26.5, "House2", 1.7), (152, 27, "House1", 1.65), (208, 27.5, "House1", 1.65),
                                             (232, 27, "Shrine", 1.75), (308, 27, "House2", 1.75), (332, 27.5, "House1", 1.65)]):
    a = math.radians(deg)
    x, z = cx + dist * math.cos(a), cz + dist * math.sin(a)
    turn = math.atan2(cx - x, cz - z)
    put(kind, x, z, turn, size, cy)
    hx, hz = {"House1": (2.65, 2.0), "House2": (2.15, 1.7), "Shrine": (1.75, 1.6)}[kind]
    eave = {"House1": 2.95, "House2": 2.95, "Shrine": 2.9}[kind]
    BOX.append([x, z, hx * size, hz * size, turn, cy - 1, cy + eave * size, 1.3 * size])
    WALLS.append([x, z, hx * size * 1.12, hz * size * 1.12, turn, cy + 4.2 * size])
    taken.append((x, z, 5.5))
    LAMPS.append([x + math.sin(turn) * hz * size * 1.5, cy + 2, z + math.cos(turn) * hz * size * 1.5, 5.0, 0.8])
for deg, dist, k in [(8, 17, 0), (352, 17.5, 1), (172, 17, 2), (188, 17.5, 0), (75, 19, 1), (105, 19, 2)]:
    a = math.radians(deg)
    x, z = cx + dist * math.cos(a), cz + dist * math.sin(a)
    turn = math.atan2(cx - x, cz - z)
    put("Stall%d" % k, x, z, turn, 1.15, cy)
    BOX.append([x + 0.5 * math.sin(turn), z + 0.5 * math.cos(turn), 1.8, 0.6, turn, cy - 1, cy + 1.25, 0])
    WALLS.append([x, z, 2.0, 1.4, turn, cy + 3.1])
    taken.append((x, z, 3.0))
    LAMPS.append([x, cy + 2, z, 4.5, 0.7])
for deg in range(15, 360, 30):
    a = math.radians(deg)
    x, z = cx + 12.6 * math.cos(a), cz + 12.6 * math.sin(a)
    put("Post", x, z, -a, 1.1, cy)
    ROUND.append([x, z, 0.16, cy - 1, cy + 3.2])
    LAMPS.append([x + 0.9 * math.cos(a), cy + 2.8, z + 0.9 * math.sin(a), 6.0, 1.0])
for deg, dist in [(45, 21), (135, 21), (225, 21), (315, 21)]:
    a = math.radians(deg)
    put("LanternLine", cx + dist * math.cos(a), cz + dist * math.sin(a), -a + math.pi / 2, 1.5, cy)
for x, z, k in [(cx - 20, cz + 14, "SakeCask"), (cx - 19, cz + 15.2, "TeaCrate"), (cx + 20, cz + 14, "TeaCrate"), (cx + 21, cz + 13, "SakeCask"), (cx + 20.6, cz - 12, "TeaCrate"), (cx - 20.6, cz - 11, "SakeCask")]:
    put(k, x, z, rng.uniform(0, 6), 1.3, cy)
    ROUND.append([x, z, 0.55, cy - 1, cy + 1.1])
# gates over the four ways in
for x, z, turn, size, name in [(0, 46.5, 0, 1.15, "Torii"), (-34, 16.6, math.pi / 2 - 0.29, 1.0, "Torii"), (34, 16.6, math.pi / 2 + 0.36, 1.0, "Torii"), (0, -13.5, 0, 1.2, "Torii"),
                               (0, -84.5, 0, 1.0, "ToriiBig"), (0, 88, 0, 1.1, "ToriiBig")]:
    y = float(h_at(x, z))
    put(name, x, z, turn, size, y)
    w = (17.0 if name == "ToriiBig" else 9.6) * size / 2
    for s in (-1, 1):
        ROUND.append([x + s * w * math.cos(turn), z - s * w * math.sin(turn), 0.055 * (15 if name == "ToriiBig" else 6.6) * size + 0.1, y - 2, y + 13 * size if name == "ToriiBig" else y + 6])
    taken.append((x, z, w))
# the long stair, a gate every few steps
a, b, w = STAIR
steps = 66
for k in range(steps):
    t = (k + 0.5) / steps
    put("Step", 0, a[1] + (b[1] - a[1]) * t, 0, 1.0, a[2] + (b[2] - a[2]) * t + 0.24)
for k in range(9):
    t = 0.10 + 0.095 * k
    z, y = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
    put("Torii", 0, z, 0, 1.16, y - 0.1)
    for s in (-1, 1):
        ROUND.append([s * 5.55, z, 0.42, y - 2, y + 7])
        put("StoneLight", s * 7.0, z + 3.2, rng.uniform(0, 6), 1.1)
        LAMPS.append([s * 7.0, y + 2, z + 3.2, 6.0, 0.9])
# the summit
sx, sz, sy = SUMMIT
put("BellFrame", sx, sz - 27.5, 0, 1.9, sy)
put("Bell", sx, sz - 27.5, 0, 1.75, sy + 4.0)
BOX.append([sx - 6.3, sz - 27.5, 1.3, 4.3, 0, sy - 2, sy + 1.0, 0])
BOX.append([sx + 6.3, sz - 27.5, 1.3, 4.3, 0, sy - 2, sy + 1.0, 0])
for k in range(14):
    q = 2 * math.pi * (k + 0.5) / 14
    x, z = sx + 29 * math.cos(q), sz + 29 * math.sin(q)
    if abs(x) < 9 and z > sz or (abs(x) < 10 and z < sz):
        continue
    put(["PikeSentinel", "MoonStone", "TideStone", "SunStone"][k % 4], x, z, math.atan2(sx - x, sz - z), 1.5)
    ROUND.append([x, z, 1.3, sy - 3, sy + 5.5])
    WALLS.append([x, z, 1.2, 0.9, 0, sy + 5.5])
# the ritual in the maples
rx, rz, ry = RITUAL
put("GateSeal", rx, rz, 0, 4.2, ry + 0.03)
for k in range(7):
    q = 2 * math.pi * k / 7
    x, z = rx + 11 * math.cos(q), rz + 11 * math.sin(q)
    put("Crystal%d" % (k % 2), x, z, q, 1.0)
    ROUND.append([x, z, 0.6, ry - 2, ry + 2.2])
    LAMPS.append([x, ry + 1, z, 5.0, 0.7])
taken.append((rx, rz, 15))
# bridges
PLANKS = []
for k, (a, b, w, rise) in enumerate(BRIDGES):
    turn = math.atan2(-(b[1] - a[1]), b[0] - a[0])
    l = math.hypot(b[0] - a[0], b[1] - a[1])
    put("Bridge%d" % k, a[0], a[1], turn, 1.0, 0.0)
    PLACE["Bridge%d" % k][0][1] = 0.0
    PLANKS.append({"a": [a[0], a[2], a[1]], "b": [b[0], b[2], b[1]], "half": w, "rise": rise, "piece": "Bridge%d" % k})
del PLACE["Bridge0"], PLACE["Bridge1"]
# isles
for k, (x, z, y, r) in enumerate(ISLES):
    put("Isle%d" % k, x, z, 0, 1, y)
    put("Lid%d" % k, x, z, 0, 1, y)
    if r > 5.6:
        q = rng.uniform(0, 6.28)
        tree_at("Sakura" if z > -40 else "Maple", x + 0.55 * r * math.cos(q), z + 0.55 * r * math.sin(q), 0.62, y)
# trees, by country
ways = [((0, 128), (0, 47)), ((-36, 88), (-80, 40)), ((36, 88), (82, 38)), ((0, 88), (-36, 88)), ((0, 88), (36, 88)), ((82, 38), (rx, rz + 10)), ((62, 6), (92, -2)), ((-62, 8), (-84, 12))]


def off_way(x, z):
    best = 99.0
    for (ax, az), (bx, bz) in ways:
        vx, vz = bx - ax, bz - az
        t = min(max(((x - ax) * vx + (z - az) * vz) / (vx * vx + vz * vz), 0), 1)
        best = min(best, math.hypot(x - ax - vx * t, z - az - vz * t))
    return best


CAMPS = {  # the packs: kind of place, x, z, radius
    "meadow_a": (-17, 108, 9), "meadow_b": (20, 104, 9), "meadow_c": (-34, 116, 8), "meadow_d": (38, 98, 7), "pools_a": (-78, 34, 8), "pools_b": (-91, 12, 7), "pools_c": (-108, -2, 8), "pools_king": (-94, -36, 9),
    "maple_a": (78, 24, 8), "maple_b": (92, -30, 8), "maple_c": (124, 10, 8), "maple_d": (72, -8, 7), "ritual": (rx, rz, 11)}
for x, z, r in CAMPS.values():
    taken.append((x, z, r * 0.72))
for cx0, cz0, spread, kind, want, gap in [(0, 106, 52, "Sakura", 46, 5.6), (100, -2, 46, "Maple", 62, 4.6), (0, 20, 36, "Sakura", 9, 6.5)]:
    made = 0
    for _ in range(9000):
        if made >= want:
            break
        q, d = rng.uniform(0, 2 * math.pi), spread * math.sqrt(rng.uniform(0.05, 1))
        x, z = cx0 + d * math.cos(q), cz0 + d * math.sin(q)
        if float(slope_at(x, z)) > 0.42 or float(h_at(x, z)) < 1.5 or off_way(x, z) < 5.0 or not free(x, z, 1.5):
            continue
        if abs(x) < 8 and z > 80:  # the first look north stays open
            continue
        size = rng.uniform(0.85, 1.35) if kind == "Sakura" else rng.uniform(0.9, 1.45)
        tree_at(kind, x, z, size)
        taken.append((x, z, gap * 0.5 * size))
        made += 1
    say(kind, made, "trees")
for name, want, where in [("WindPine", 16, "west"), ("CliffPine", 10, "top"), ("Bamboo", 20, "west")]:
    made = 0
    for _ in range(6000):
        if made >= want:
            break
        q, d = rng.uniform(0, 2 * math.pi), math.sqrt(rng.uniform(0.2, 1))
        x, z = (-98 + 42 * d * math.cos(q), 4 + 42 * d * math.sin(q)) if where == "west" else (31.5 * math.cos(q), sz + 31.5 * math.sin(q))
        if float(slope_at(x, z)) > (0.5 if where == "west" else 0.9) or float(h_at(x, z)) < 3 or not free(x, z, 1.4) or off_way(x, z) < 4 or (where == "top" and abs(x) < 12):
            continue
        if where == "west" and any(math.hypot(x - a, z - b) < r + 1.2 for a, b, r, _ in POOLS):
            continue
        a = rng.uniform(0, 6.28)
        if name == "Bamboo":
            k = int(rng.integers(2))
            y = put("BambooT%d" % k, x, z, a, rng.uniform(0.8, 1.15))
            put("BambooL%d" % k, x, z, a, PLACE["BambooT%d" % k][-1][4], y, rng.uniform(0, 1))
            ROUND.append([x, z, 0.8, y - 1, y + 6])
        else:
            y = put(name, x, z, a, rng.uniform(1.1, 1.6))
            ROUND.append([x, z, 0.5, y - 1, y + 4])
        SHADE.append([x, y + 5.5, z, 2.8, 0.6])
        taken.append((x, z, 2.6))
        made += 1
# rocks: on the slopes, along the edges, a few in the grass
made = 0
for _ in range(30000):
    if made >= 210:
        break
    x, z = rng.uniform(-150, 150), rng.uniform(-150, 160)
    y, s = float(h_at(x, z)), float(slope_at(x, z))
    if y < -9 or (s < 0.9 and rng.uniform() > 0.02) or not free(x, z, 1.0) or off_way(x, z) < 6.5 or (abs(x) < 8.5 and -86 < z < -10):
        continue
    k = int(rng.integers(4))
    size = rng.uniform(0.7, 1.5) * (1.5 if s > 1.4 else 1.0)
    put("Rock%d" % k, x, z, rng.uniform(0, 6.28), size, y - 0.25 * size * min(s, 1.5))
    if s < 0.9:
        ROUND.append([x, z, 1.0 * size, y - 1, y + 1.2 * size])
        taken.append((x, z, 1.6 * size))
    made += 1
for name, want, size in [("Bush0", 60, 1.2), ("Bush1", 60, 1.2), ("SunPoppies", 90, 1.5), ("PearlDaisies", 110, 1.5)]:
    made = 0
    for _ in range(8000):
        if made >= want:
            break
        x, z = rng.uniform(-140, 140), rng.uniform(-60, 158)
        if float(h_at(x, z)) < 2 or float(slope_at(x, z)) > 0.5 or not free(x, z, 0.6) or off_way(x, z) < 3.6 or math.hypot(x, z - 20) < 24:
            continue
        if any(math.hypot(x - a, z - b) < r + 0.8 for a, b, r, _ in POOLS):
            continue
        put(name, x, z, rng.uniform(0, 6.28), size * rng.uniform(0.75, 1.3), None, rng.uniform(0, 1))
        made += 1
# the cultists' tents
for x, z, a in [(84, 30, 2.4), (70, 26, 0.6), (98, -36, 0.4), (86, -38, 5.8), (130, 14, 4.4), (128, 2, 5.2)]:
    y = put("BanditCanvas", x, z, a, 1.45)
    ROUND.append([x, z, 2.0, y - 1, y + 2.4])
    WALLS.append([x, z, 2.2, 2.2, a, y + 3.2])
    put("CampStandard", x + 3.2 * math.cos(a), z + 3.2 * math.sin(a), a, 1.5)
for x, z in [(78, 20), (92, -30), (124, 10)]:
    put("EmberPit", x, z, 0, 1.4)
    LAMPS.append([x, float(h_at(x, z)) + 1, z, 7.0, 1.2])
for x, z in [(-6, 84), (6, 84), (-6, 70), (6, 70), (-6.5, 100), (6.5, 100), (-40, 84), (-78, 44), (40, 84), (80, 42), (64, 12), (-64, 13), (-66, 2), (66, 0)]:
    y = put("StoneLight", x, z, rng.uniform(0, 6), 1.15)
    ROUND.append([x, z, 0.5, y - 1, y + 2.4])
    LAMPS.append([x, y + 2, z, 6.5, 0.9])
say("pieces", len(LIB), "set down", sum(len(v) for v in PLACE.values()))

# ------------------------------------------------------------------ painted light and ground
tx = (np.arange(TEX) + 0.5) / TEX * 2 * HALF - HALF
X, Z = np.meshgrid(tx.astype('f4'), tx.astype('f4'))
Y = h_at(X, Z).astype("f4")
S = np.hypot(*np.gradient(Y, 2 * HALF / TEX)).astype("f4")
n8, n3, n20, n1 = (noise(TEX, m, s).astype("f4") for m, s in ((8, 21), (2.6, 22), (24, 23), (0.9, 24)))

half = 1024
hx = (np.arange(half) + 0.5) / half * 2 * HALF - HALF
XX, ZZ = np.meshgrid(hx, hx)
YY = h_at(XX, ZZ) + 0.05
block = h_at(XX, ZZ)
for x, z, a, b, t, top in WALLS:
    dx, dz = XX - x, ZZ - z
    u, v = dx * math.cos(t) - dz * math.sin(t), dx * math.sin(t) + dz * math.cos(t)
    block = np.where((np.abs(u) < a) & (np.abs(v) < b), top, block)
light = np.ones((half, half))
flat = SUN[[0, 2]] / SUN[1]
px = half / (2 * HALF)
XX, ZZ, YY, block, light = (q.astype("f4") for q in (XX, ZZ, YY, block, light))
for up in np.concatenate([np.arange(0.5, 14, 0.7), np.arange(14, 60, 1.6)]).astype("f4"):
    ii = np.clip((XX + flat[0] * up + HALF) * px, 0, half - 1).astype(int)
    jj = np.clip((ZZ + flat[1] * up + HALF) * px, 0, half - 1).astype(int)
    over = block[jj, ii] - (YY + up)
    light = np.minimum(light, 1 - ss(-0.2, 0.9, over))
leafy = np.ones((half, half))
dap = noise(half, 1.6, 41)
for x, y, z, r, f in SHADE:
    ground = float(h_at(x, z)) if y - float(h_at(x, z)) < 40 else y
    up = (y - ground)
    sx0, sz0 = x - flat[0] * up, z - flat[1] * up
    lo_i, hi_i = (int(np.clip((q + HALF) * px, 0, half)) for q in (sx0 - r * 2.2, sx0 + r * 2.2))
    lo_j, hi_j = (int(np.clip((q + HALF) * px, 0, half)) for q in (sz0 - r * 2.2, sz0 + r * 2.2))
    if hi_i <= lo_i or hi_j <= lo_j:
        continue
    w = np.s_[lo_j:hi_j, lo_i:hi_i]
    d = np.hypot(XX[w] - sx0, ZZ[w] - sz0) / r + 0.20 * dap[w]
    leafy[w] = np.minimum(leafy[w], 1 - 0.86 * (1 - ss(0.66, 1.12, d)))
light = light * leafy
ao = np.ones((half, half))
for x, z, r, lo, hi in ROUND:
    i0, i1 = (int(np.clip((q + HALF) * px, 0, half)) for q in (x - r * 3 - 1, x + r * 3 + 1))
    j0, j1 = (int(np.clip((q + HALF) * px, 0, half)) for q in (z - r * 3 - 1, z + r * 3 + 1))
    if i1 > i0 and j1 > j0 and lo < float(h_at(x, z)) + 1:
        w = np.s_[j0:j1, i0:i1]
        ao[w] *= 1 - 0.55 * np.exp(-np.maximum(np.hypot(XX[w] - x, ZZ[w] - z) - r * 0.8, 0) / (0.35 * r + 0.25))
for x, z, a, b, t, top in WALLS:
    dx, dz = XX - x, ZZ - z
    u, v = np.abs(dx * math.cos(t) - dz * math.sin(t)) - a, np.abs(dx * math.sin(t) + dz * math.cos(t)) - b
    ao *= 1 - 0.5 * np.exp(-np.hypot(np.maximum(u, 0), np.maximum(v, 0)) / 0.7)
small = YY.reshape(half // 8, 8, half // 8, 8).mean((1, 3)).astype("f4")
soft = np.asarray(Image.fromarray(small).resize((half, half), Image.BILINEAR))
ao *= np.clip(1 - 0.16 * np.clip(soft - YY, 0, 3), 0.45, 1)
glow = np.zeros((half, half))
for x, y, z, r, s in LAMPS:
    glow = np.maximum(glow, s * np.exp(-((XX - x) ** 2 + (ZZ - z) ** 2) / (0.32 * r * r)))
LIGHT = np.stack([light, ao, np.clip(glow, 0, 1)], -1)
Image.fromarray((np.clip(LIGHT, 0, 1) * 255).astype("u1")).filter(ImageFilter.GaussianBlur(0.8)).save(OUT / "tex" / "light.png")
say("light")


def hexc(h):
    return np.array([int(h[k:k + 2], 16) for k in (0, 2, 4)], "f4") / 255


def mixc(a, b, t):
    return a * (1 - t[..., None]) + b * t[..., None]


wp = 3.0 * n20 + 1.2 * n8
d_meadow, d_west, d_maple, d_town, d_top = np.hypot(X, Z - 106) + wp, np.hypot(X + 98, Z - 4) + wp, np.hypot(X - 100, Z + 2) + wp, np.hypot(X, Z - 20), np.hypot(X, Z + 112)
v = np.clip(0.5 + 0.55 * n8 + 0.25 * n3, 0, 1)
green = mixc(hexc("4f9a4e"), hexc("a5cc5c"), v)
west = mixc(hexc("3f9576"), hexc("93cf8e"), v)
amber = mixc(hexc("b0632f"), hexc("eab052"), v)
heath = mixc(hexc("6f8f6a"), hexc("bccb8c"), v)
col = green
col = mixc(col, west, 1 - ss(38, 58, d_west))
col = mixc(col, amber, 1 - ss(38, 56, d_maple))
col = mixc(col, heath, 1 - ss(30, 40, d_top))
grass = np.ones((TEX, TEX), "f4")
# fallen petals and leaves, thick under the trees
pet = 1 - np.asarray(Image.fromarray((leafy * 255).astype("u1")).resize((TEX, TEX), Image.BICUBIC).filter(ImageFilter.GaussianBlur(9)), "f4") / 255
r = np.random.default_rng(8)
spk = np.asarray(Image.fromarray((r.random((TEX, TEX)) * 255).astype("u1")).filter(ImageFilter.GaussianBlur(0.7)), "f4") / 255
spk = (spk - spk.mean()) / spk.std()
fall = np.clip(0.18 + 1.1 * pet + 0.35 * n8, 0, 1)
drop = ss(1.15 - 1.0 * fall, 1.75 - 1.0 * fall, spk) * ss(0.08, 0.30, fall)
leafcol = mixc(np.broadcast_to(hexc("ffc6dc"), col.shape), np.broadcast_to(hexc("e8502e"), col.shape), 1 - ss(40, 58, d_maple))
sakura = (1 - ss(44, 62, d_meadow)) + (1 - ss(34, 44, d_town)) + (1 - ss(40, 58, d_maple))
col = mixc(col, leafcol, np.clip(0.8 * drop * np.clip(sakura, 0, 1), 0, 1))
# the ways: packed earth, worn at the edges
W = np.full((TEX, TEX), 99.0, "f4")
for (ax, az), (bx, bz) in ways:
    vx, vz = bx - ax, bz - az
    t = np.clip(((X - ax) * vx + (Z - az) * vz) / (vx * vx + vz * vz), 0, 1)
    W = np.minimum(W, np.hypot(X - ax - vx * t + 1.3 * n20, Z - az - vz * t + 1.3 * n8))
road = 1 - ss(2.0, 3.1, W + 0.55 * n3 + 0.25 * n1)
earth = mixc(hexc("c9985f"), hexc("ecc98d"), np.clip(0.5 + 0.5 * n3 + 0.2 * n1, 0, 1))
col = mixc(col, earth, 0.95 * road)
grass *= 1 - ss(0.1, 0.6, road)


def near(cx, cz, r):
    i0, i1, j0, j1 = (int(np.clip((q + HALF) / (2 * HALF) * TEX, 0, TEX)) for q in (cx - r, cx + r, cz - r, cz + r))
    return np.s_[j0:j1, i0:i1]


def paved(w, cx, cz, r0, r1, a, b, rows):
    """Rings of cut stone."""
    d, q = np.hypot(X[w] - cx, Z[w] - cz), np.arctan2(Z[w] - cz, X[w] - cx)
    ring = np.floor(d / rows)
    n = np.maximum(np.round(2 * np.pi * (ring + 0.5) * rows / (rows * 1.7)), 3)
    u = (q / (2 * np.pi) + 0.5) * n + 0.5 * (ring % 2)
    e = np.minimum(np.minimum(d / rows % 1, 1 - d / rows % 1) * rows, np.minimum(u % 1, 1 - u % 1) * 2 * np.pi * np.maximum(d, 0.3) / n)
    tone = np.sin(ring * 12.99 + np.floor(u) * 78.2) * 43758.5 % 1
    c = mixc(hexc(a), hexc(b), np.clip(0.75 * tone + 0.25 * v[w], 0, 1)) * (0.72 + 0.28 * ss(0.03, 0.12, e))[..., None]
    return c, 1 - ss(r0, r1, d + 0.7 * n3[w])


for ring in ((0, 20, 22.5, 24.5, "c9b195", "f0dcbb", 1.15), (0, -112, 25.5, 27.5, "8f8aa6", "cfc6d4", 1.5), (RITUAL[0], RITUAL[1], 11.5, 13.5, "8d6f86", "c9a4a8", 1.2)):
    w = near(ring[0], ring[1], ring[3] + 2)
    c, m = paved(w, *ring)
    col[w] = mixc(col[w], c, m)
    grass[w] *= 1 - m
# the springs: pale mineral lips
for x, z, r0, y in POOLS:
    w = near(x, z, r0 + 5)
    q = np.arctan2(Z[w] - z, X[w] - x)
    rr = r0 * (1 + 0.07 * np.sin(3 * q + x) + 0.05 * np.sin(5 * q + z))
    d = np.hypot(X[w] - x, Z[w] - z) - rr
    m = 1 - ss(0.6, 2.4, d + 0.7 * n3[w])
    c = mixc(col[w], mixc(hexc("f2e3c6"), hexc("d8b994"), np.clip(0.5 + 0.6 * n3[w], 0, 1)), m)
    col[w] = mixc(c, np.broadcast_to(hexc("6fc9c4"), c.shape), 0.75 * (1 - ss(-1.6, -0.2, d)))
    grass[w] *= 1 - m
steep = ss(0.75, 1.15, S)
grass *= 1 - ss(0.55, 0.9, S)
grass *= ss(-1, 1.5, Y)
grass *= np.clip(0.80 + 0.6 * n8, 0, 1)
col = np.clip(col * (1 + 0.05 * n1[..., None]), 0, 1)
Image.fromarray((col * 255).astype("u1")).save(OUT / "tex" / "ground.png")
# three channels, no alpha: resizing and importing would both wipe colour wherever alpha is 0
bw = np.clip(np.stack([grass, road, np.clip(1 - ss(38, 58, d_maple), 0, 1)], -1), 0, 1)
Image.fromarray((bw * 255).astype("u1")).resize((1024, 1024), Image.BOX).save(OUT / "tex" / "mask.png")
say("ground colours")

# the map: the same picture from above, its cliffs in shadow, the void left open
gy, gx1 = np.gradient(Y, 2 * HALF / TEX)
shade = np.clip((-(gx1 * SUN[0] + gy * SUN[2]) + SUN[1]) / np.sqrt(gx1 ** 2 + gy ** 2 + 1), 0, 1.2)
L = np.asarray(Image.open(OUT / "tex" / "light.png").resize((TEX, TEX), Image.BICUBIC), "f4") / 255
rockc = mixc(hexc("6b6383"), hexc("a493a0"), np.clip(0.5 + 0.5 * n8, 0, 1))
m = mixc(col, rockc, steep) * (0.45 + 0.42 * shade * L[..., 0] + 0.2 * L[..., 1])[..., None]
for x, z, r0, y in POOLS:
    w = near(x, z, r0 + 2)
    m[w] = mixc(m[w], np.broadcast_to(hexc("4fd0d6"), m[w].shape), 0.85 * (1 - ss(-0.6, 0.2, np.hypot(X[w] - x, Z[w] - z) - r0)))
alpha = ss(-9, -2, Y)
pic = Image.fromarray((np.clip(np.concatenate([m, alpha[..., None]], -1), 0, 1) * 255).astype("u1"), "RGBA")
d = ImageDraw.Draw(pic)
to = lambda x, z: ((x + HALF) / (2 * HALF) * TEX, (z + HALF) / (2 * HALF) * TEX)
for name, colour, r0 in [("SakuraL", (255, 178, 208, 255), 3.2), ("MapleL", (232, 86, 44, 255), 3.0), ("BambooL", (120, 190, 90, 255), 1.8), ("WindPine", (60, 122, 96, 255), 2.6)]:
    for k in PLACE:
        if k.startswith(name):
            for x, y, z, a, s, t in PLACE[k]:
                px0, pz0 = to(x, z)
                q = r0 * s * TEX / (2 * HALF)
                d.ellipse((px0 - q, pz0 - q + 3, px0 + q, pz0 + q + 3), fill=(50, 40, 70, 120))
                d.ellipse((px0 - q, pz0 - q, px0 + q, pz0 + q), fill=colour)
                d.ellipse((px0 - q * 0.8, pz0 - q * 0.8, px0 + q * 0.3, pz0 + q * 0.3), fill=tuple(min(255, c + 22) for c in colour[:3]) + (255,))
for x, z, hx0, hz0, t, lo, hi, ridge in BOX:
    if ridge:
        c, s = math.cos(t), math.sin(t)
        q = [to(x + u * c + w * s, z - u * s + w * c) for u, w in ((-hx0 * 1.2, -hz0 * 1.2), (hx0 * 1.2, -hz0 * 1.2), (hx0 * 1.2, hz0 * 1.2), (-hx0 * 1.2, hz0 * 1.2))]
        d.polygon(q, fill=(72, 92, 128, 255), outline=(40, 44, 70, 255))
for a, b, w, rise in BRIDGES:
    d.line([*to(a[0], a[1]), *to(b[0], b[1])], fill=(206, 66, 52, 255), width=int(w * 2 * TEX / (2 * HALF)))
for x, z, y, r0 in ISLES:
    px0, pz0 = to(x, z)
    q = r0 * TEX / (2 * HALF)
    d.ellipse((px0 - q, pz0 - q + 9, px0 + q, pz0 + q + 9), fill=(70, 60, 100, 150))
    d.ellipse((px0 - q, pz0 - q, px0 + q, pz0 + q), fill=(142, 200, 104, 255), outline=(235, 240, 200, 255), width=3)
q = 14 * TEX / (2 * HALF)
px0, pz0 = to(0, 20)
d.ellipse((px0 - q, pz0 - q, px0 + q, pz0 + q), fill=(255, 170, 205, 235))
d.ellipse((px0 - q * 0.8, pz0 - q * 0.85, px0 + q * 0.45, pz0 + q * 0.35), fill=(255, 200, 224, 235))
pic.resize((1024, 1024), Image.LANCZOS).save(OUT / "tex" / "map.png")
say("map")

# ------------------------------------------------------------------ pictures: tiles and leaves
bright = {"Joinery": {7: "plaster f3e4c4", 4: "roof 35538a", 5: "roof 4d74b0", 6: "roof 2a3f70"}, "Festival": {2: "lacquer d8402c", 1: "wood b03a2c", 3: "gold f8c258", 4: "roof 1f5a68", 5: "roof 2f8088"},
          "Shore": {0: "stone ecd4ae", 1: "stone cfa67c", 2: "slate 5d567a", 3: "slate 8a80a4", 4: "stone b9aab4", 5: "bark 6b4a4e", 6: "bark 8f6b52", 7: "needle 1d5450", 8: "needle 35806a", 9: "leaf 6fae4c", 10: "leaf 7fb24e", 14: "glass 8fe6ff"}}
for s, t in bright.items():
    for k, w in t.items():
        tiles.TILES[s][k] = w
PAINT = "--paint" in sys.argv or not (OUT / "tex" / "noise.png").exists()  # tiles, leaves and noise: only when asked for
if PAINT:
    tiles.atlas().save(OUT / "tex" / "atlas.png")
say("tiles")


def leaf_sheet():
    n = 1024
    big = Image.new("RGBA", (n * 2, n * 2), (255, 255, 255, 0))
    r = np.random.default_rng(4)
    for cell in range(4):
        im = Image.new("RGBA", (n, n), (235, 235, 235, 0))
        d = ImageDraw.Draw(im)
        many = (300, 250, 300, 210)[cell]
        for k in range(many):
            a, q = r.uniform(0, 2 * math.pi), math.sqrt(r.uniform(0, 1))
            x, y = n / 2 + q * n * 0.42 * math.cos(a), n / 2 + q * n * 0.42 * math.sin(a)
            late = k / many
            tone = 0.62 + 0.38 * late + r.uniform(-0.05, 0.05)
            c = int(255 * min(tone, 1))
            turn = r.uniform(0, 6.28)
            if cell == 0:  # five round petals
                s = r.uniform(34, 52)
                for p in range(5):
                    t = turn + p * 2 * math.pi / 5
                    ex, ey = x + math.cos(t) * s * 0.62, y + math.sin(t) * s * 0.62
                    d.ellipse((ex - s * 0.52, ey - s * 0.52, ex + s * 0.52, ey + s * 0.52), fill=(c, c, c, 255))
                w = int(c * 0.72)
                d.ellipse((x - s * 0.22, y - s * 0.22, x + s * 0.22, y + s * 0.22), fill=(w, w, w, 255))
            elif cell == 1:  # a maple's hand
                s = r.uniform(62, 92)
                pts = []
                for p in range(10):
                    t = turn + p * 2 * math.pi / 10
                    l = s * ((1.0 if p % 4 == 0 else 0.86) if p % 2 == 0 else 0.34)
                    pts.append((x + math.cos(t) * l, y + math.sin(t) * l))
                d.polygon(pts, fill=(c, c, c, 255))
            elif cell == 2:  # broad leaves
                s = r.uniform(48, 74)
                t = np.linspace(0, 1, 7)
                w = np.sin(np.pi * t) * s * 0.42
                q1 = [(x + math.cos(turn) * s * 1.6 * u - math.sin(turn) * v, y + math.sin(turn) * s * 1.6 * u + math.cos(turn) * v) for u, v in zip(t, w)]
                q2 = [(x + math.cos(turn) * s * 1.6 * u + math.sin(turn) * v, y + math.sin(turn) * s * 1.6 * u - math.cos(turn) * v) for u, v in zip(t[::-1], w[::-1])]
                d.polygon(q1 + q2, fill=(c, c, c, 255))
            else:  # bamboo: long blades, hanging
                s = r.uniform(90, 150)
                turn = math.pi / 2 + r.normal(0, 0.8)
                d.polygon([(x - math.sin(turn) * 13, y + math.cos(turn) * 13), (x + math.cos(turn) * s, y + math.sin(turn) * s), (x + math.sin(turn) * 13, y - math.cos(turn) * 13), (x - math.cos(turn) * 24, y - math.sin(turn) * 24)], fill=(c, c, c, 255))
        big.paste(im, ((cell % 2) * n, (cell // 2) * n))
    a = np.asarray(big.resize((n, n), Image.LANCZOS), "f4")
    # colour bleeds past the edge, so no pale line shows round a leaf
    rgb, al = a[..., :3], a[..., 3:]
    blur = Image.fromarray((rgb * (al / 255)).astype("u1")).filter(ImageFilter.GaussianBlur(9))
    wide = Image.fromarray(al[..., 0].astype("u1")).filter(ImageFilter.GaussianBlur(9))
    fill = np.asarray(blur, "f4") / np.maximum(np.asarray(wide, "f4")[..., None] / 255, 0.02)
    rgb = np.where(al > 128, rgb, np.clip(fill, 150, 255))
    Image.fromarray(np.concatenate([rgb, al], -1).astype("u1"), "RGBA").save(OUT / "tex" / "leaves.png")


if PAINT:
    leaf_sheet()


def soft_noise():
    """Three tiling noises for water, cloud and wind, plus a brush."""
    n = 512
    def f(size, seed, slope):
        r = np.random.default_rng(seed)
        q = np.fft.rfft2(r.standard_normal((n, n)))
        k = np.hypot(np.fft.fftfreq(n)[:, None], np.fft.rfftfreq(n)[None])
        q *= np.where(k < 0.5 / size, 0, 1 / np.maximum(k, 1 / size) ** slope)
        o = np.fft.irfft2(q, s=(n, n))
        return np.clip(0.5 + o / o.std() * 0.19, 0, 1)
    r = np.random.default_rng(3)
    pts = r.random((70, 2)) * n
    y, x = np.mgrid[0:n, 0:n]
    best = np.full((2, n, n), 1e9)
    for px0, py0 in pts:
        dx, dy = np.abs(x - px0), np.abs(y - py0)
        q = np.hypot(np.minimum(dx, n - dx), np.minimum(dy, n - dy))
        best = np.sort(np.concatenate([best, q[None]]), axis=0)[:2]
    cells = 1 - np.clip((best[1] - best[0]) / 16, 0, 1)
    out = np.stack([f(170, 1, 1.7), f(60, 2, 1.8), cells, f(9, 5, 1.4)], -1)
    Image.fromarray((out * 255).astype("u1"), "RGBA").save(OUT / "tex" / "noise.png")


if PAINT:
    soft_noise()
say("leaves, noise")

# ------------------------------------------------------------------ writing
blob = bytearray()
table = {}
used = set(PLACE) | {"Bridge0", "Bridge1", "Torii", "Post", "Crystal0", "Crystal1", "StoneLight", "Rock1", "Rock3"}
for name in sorted(used):
    v, i, kind = LIB[name]
    v = np.asarray(v, "f4").copy()
    if kind == "kit":  # sheet and tile to the place on the picture
        s = np.floor(np.clip(v[:, 6], 0, 3.999))
        v[:, 6], v[:, 7] = (s % 2 + v[:, 6] - s) * 0.5, (s // 2 + v[:, 7]) * 0.5
    i = np.asarray(i, "<u4").reshape(-1, 3)
    # Godot draws clockwise faces: turn each one its normals look away from
    a, b, c = (v[i[:, q], :3] for q in range(3))
    n = np.cross(b - a, c - a)
    m = v[i, 3:6].mean(1)
    wrong = (n * m).sum(1) > 0
    i[wrong] = i[wrong][:, [0, 2, 1]]
    table[name] = {"at": len(blob), "verts": len(v), "indices": int(i.size), "kind": kind}
    blob += v[:, 0:3].tobytes() + v[:, 3:6].tobytes() + v[:, 6:8].tobytes() + v[:, 8].tobytes() + i.tobytes()
(OUT / "data" / "pieces.bin").write_bytes(blob)
(OUT / "data" / "height.bin").write_bytes(H.astype("<f4").tobytes())
json.dump({"half": HALF, "cell": CELL, "n": N, "sun": SUN.tolist(), "pieces": table, "place": PLACE, "round": [[round(float(q), 3) for q in r] for r in ROUND],
           "box": [[round(float(q), 4) for q in r] for r in BOX], "bridges": PLANKS, "pools": POOLS, "isles": ISLES, "camps": CAMPS,
           "lamps": [[round(float(q), 2) for q in r] for r in LAMPS]}, open(OUT / "data" / "world.json", "w"), separators=(",", ":"))
tri = sum(table[k]["indices"] / 3 * len(PLACE.get(k, [])) for k in table)
say("written: %.1f MB of pieces, %d triangles set down" % (len(blob) / 1e6, tri))
