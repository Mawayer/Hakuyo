"""What people built on the Dusk Coast: paving, sea walls, stairs, stone lanterns, and the small things of a village."""
import numpy as np
from shape import Piece, fit, tile, turned, unit
from nature import rock

JOINERY, FESTIVAL, SALVAGE, SHORE = range(4)


def slab(p, x0, z0, x1, z1, top, deep, index, shade, bevel=0.035, sheet=SHORE):
    """A paving stone: its worn face and four cut edges, open underneath."""
    b = bevel
    a = [(x0 + b, top, z0 + b), (x1 - b, top, z0 + b), (x1 - b, top, z1 - b), (x0 + b, top, z1 - b)]
    o = [(x0, top - b, z0), (x1, top - b, z0), (x1, top - b, z1), (x0, top - b, z1)]
    u = [(x, top - deep, z) for x, _, z in o]
    mid = [(x0 + x1) / 2, top - deep, (z0 + z1) / 2]
    p.flat(a, sheet, index, shade=shade, away=mid)
    for j in range(4):
        k = (j + 1) % 4
        p.flat([o[j], o[k], a[k], a[j]], sheet, index, uv=[(0, 0.13), (1, 0.13), (1, 0.03), (0, 0.03)], shade=shade * 1.05, away=mid)
        p.flat([u[j], u[k], o[k], o[j]], sheet, index, shade=shade * 0.66, away=mid)


def quay(seed):
    """Two metres of the landing: big stones of a few sizes, no two with quite the same face."""
    r = np.random.default_rng(seed)
    p = Piece()
    cut = r.uniform(-0.30, 0.30)
    rows = [(-1.0, cut), (cut, 1.0)]
    for z0, z1 in rows:
        n = 2 if z1 - z0 > 0.95 else 1 + int(r.random() < 0.8)
        xs = [-1.0] + ([r.uniform(-0.35, 0.35)] if n == 2 else []) + [1.0]
        for x0, x1 in zip(xs, xs[1:]):
            g = 0.012
            slab(p, x0 + g, z0 + g, x1 - g, z1 - g, -r.uniform(0, 0.012), 0.16, (4, 4, 3, 4, 4)[int(r.integers(5))], r.uniform(0.94, 1.05))
    p.flat([(-1, -0.10, -1), (1, -0.10, -1), (1, -0.10, 1), (-1, -0.10, 1)], SHORE, 2, shade=0.55, away=(0, -1, 0))
    return p.done()


def sea_wall(seed, bare=15):
    """Courses of squared stone under the landing, darker toward the water; only its bare sides (a bit each: +z, +x, -z, -x)."""
    r = np.random.default_rng(seed)
    p = Piece()
    y = -0.10
    for c, tall in enumerate((0.42, 0.50, 0.52, 0.56, 0.60)):
        out = 1.0 - 0.012 * c
        shift = 0.5 * (c % 2)
        for side in [k for k in range(4) if bare >> k & 1]:
            R = turned(90 * side)
            edges = [-1.0, -1.0 + 0.55 + shift * 0.6, 0.45 + shift * 0.2, 1.0]
            for a, b in zip(edges, edges[1:]):
                q = [(a, y - tall, out), (b, y - tall, out), (b, y, out), (a, y, out)]
                g = 0.022
                f = [(a + g, y - tall + g, out + 0.03), (b - g, y - tall + g, out + 0.03), (b - g, y - g, out + 0.03), (a + g, y - g, out + 0.03)]
                s = (1.0, 0.95, 0.86, 0.74, 0.62)[c] * r.uniform(0.92, 1.06)
                index = 3 if c < 3 else 2
                p.flat([R @ v for v in f], SHORE, index, shade=s, away=(0, y, 0))
                for j in range(4):
                    k = (j + 1) % 4
                    p.flat([R @ np.array(v) for v in (q[j], q[k], f[k], f[j])], SHORE, 2, uv=[(0, 0.6), (1, 0.6), (1, 0.4), (0, 0.4)], shade=s * 0.72, away=(0, y, 0))
        y -= tall
    p.block((0, (y - 3.96) / 2, 0), (1.94, y + 3.96, 1.94), SHORE, 2, 0.02, shade=0.55)
    return p.done()


def step(seed):
    """One tread six metres wide, of three stones, worn pale down the middle where everyone walks."""
    r = np.random.default_rng(seed)
    p = Piece()
    a, b = -1.0 + r.uniform(-0.5, 0.3), 1.0 + r.uniform(-0.3, 0.5)
    for x0, x1, index, s in ((-3.0, a, 3, 0.96), (a, b, 4, 1.10), (b, 3.0, 3, 0.96)):
        slab(p, x0 + 0.012, -0.27, x1 - 0.012, 0.25, r.uniform(0.0, 0.016), 0.42, index, s * r.uniform(0.95, 1.05), 0.045)
    return p.done()


def lantern():
    """A stone lantern, two metres and a bit. Its lamp hangs where the old one's did: the game lights it there."""
    p = Piece()
    S, D = (FESTIVAL, 12), (SHORE, 3)

    def drum(levels, sides=6, turn=np.pi / 6, sheet_tile=S):
        a = np.arange(sides) * 2 * np.pi / sides + turn
        for (y0, r0, s0), (y1, r1, s1) in zip(levels, levels[1:]):
            A, B = (np.column_stack([np.cos(a) * r_, np.full(sides, y_), np.sin(a) * r_]) for y_, r_ in ((y0, r0), (y1, r1)))
            for j in range(sides):
                k = (j + 1) % sides
                thin = abs(y1 - y0) + abs(r1 - r0) < 0.09
                p.flat([A[j], A[k], B[k], B[j]], *sheet_tile, uv=[(0, 0.12), (1, 0.12), (1, 0.02), (0, 0.02)] if thin else None, shade=s1, away=(0, (y0 + y1) / 2 - (0.4 if r1 < r0 else -0.4) * (abs(y1 - y0) < abs(r1 - r0)), 0))
    drum([(-0.18, 0.50, 0.8), (0.10, 0.50, 0.9), (0.15, 0.46, 1.1), (0.15, 0.34, 1.0), (0.26, 0.30, 0.95), (0.31, 0.24, 1.1)])
    drum([(0.31, 0.175, 0.9), (0.62, 0.150, 0.95), (0.66, 0.178, 1.1), (0.72, 0.178, 0.95), (0.76, 0.150, 0.8), (1.00, 0.165, 0.9)], 8, 0)
    drum([(1.00, 0.20, 0.62), (1.12, 0.40, 0.70), (1.19, 0.42, 1.12), (1.22, 0.38, 1.05), (1.22, 0.0, 1.0)])
    for a in np.arange(6) * np.pi / 3 + np.pi / 6:  # the posts of the lamp's house
        p.block((np.cos(a) * 0.265, 1.46, np.sin(a) * 0.265), (0.075, 0.50, 0.075), *S, bevel=0.012, turn=turned(-np.degrees(a)), shade=0.95)
    a = np.arange(6) * np.pi / 3 + np.pi / 6
    for j in range(6):
        k = (j + 1) % 6
        q = [(np.cos(a[j]) * 0.245, 1.24, np.sin(a[j]) * 0.245), (np.cos(a[k]) * 0.245, 1.24, np.sin(a[k]) * 0.245)]
        p.flat([*q, (q[1][0], 1.69, q[1][2]), (q[0][0], 1.69, q[0][2])], FESTIVAL, 15, away=(0, 1.46, 0))
    # the roof: six ribs that curl up at their ends
    n = 6
    rings = [(0.13, 2.06, 2.06), (0.30, 1.93, 1.90), (0.45, 1.84, 1.79), (0.60, 1.86, 1.745)]
    P = []
    for far, rib, dip in rings:
        P.append([(np.cos(np.pi / n * j) * far * (1.0 if j % 2 == 0 else 0.90), rib if j % 2 == 0 else dip, np.sin(np.pi / n * j) * far * (1.0 if j % 2 == 0 else 0.90)) for j in range(2 * n)])
    for q in range(3):
        for j in range(2 * n):
            k = (j + 1) % (2 * n)
            p.flat([P[q + 1][j], P[q + 1][k], P[q][k], P[q][j]], FESTIVAL, 5, shade=(1.10, 1.0, 0.92)[q], away=(0, 0.6, 0))
    for j in range(2 * n):
        k = (j + 1) % (2 * n)
        low = [(x, y - 0.07, z) for x, y, z in (P[3][j], P[3][k])]
        p.flat([low[0], low[1], P[3][k], P[3][j]], FESTIVAL, 6, uv=[(0, 0.10), (1, 0.10), (1, 0.0), (0, 0.0)], shade=1.1, away=(0, 1.8, 0))
        p.flat([low[0], low[1], (0, 1.70, 0)], *S, shade=0.55, away=(0, 3, 0))
    drum([(2.03, 0.13, 0.9), (2.08, 0.15, 1.1), (2.11, 0.08, 0.9), (2.17, 0.105, 1.05), (2.23, 0.085, 1.1), (2.31, 0.0, 1.1)], 6, 0)
    return p.done()


def jizo(seed=0):
    """A small stone child in a red bib: the ones who look after travellers."""
    p = Piece()
    p.block((0, 0.09, 0), (0.44, 0.20, 0.40), SHORE, 4, 0.03, shade=0.9)
    rings = [(0.19, 0.165, 0.80), (0.32, 0.180, 0.92), (0.50, 0.160, 1.0), (0.60, 0.115, 1.0), (0.64, 0.085, 0.80), (0.68, 0.125, 0.92), (0.77, 0.155, 1.0), (0.86, 0.138, 1.06), (0.93, 0.075, 1.1), (0.95, 0.0, 1.1)]
    p.limb([(0, y, 0) for y, _, _ in rings], [q for _, q, _ in rings], SHORE, 4, 9, [s for *_, s in rings])
    bib = []
    for a in np.linspace(-1.05, 1.05, 6):
        bib.append(((np.sin(a) * 0.135, 0.625, np.cos(a) * 0.135), (np.sin(a) * 0.215, 0.40 - 0.07 * np.cos(a * 1.4), np.cos(a) * 0.215)))
    for (a, b), (c, d) in zip(bib, bib[1:]):
        p.flat([b, d, c, a], FESTIVAL, 2, shade=1.05, away=(0, 0.5, 0))
    p.limb([(-0.06, 0.785, 0.140), (-0.025, 0.775, 0.156)], [0.007, 0.007], SHORE, 2, 4, 0.7)
    p.limb([(0.06, 0.785, 0.140), (0.025, 0.775, 0.156)], [0.007, 0.007], SHORE, 2, 4, 0.7)
    return p.done()


def rubble(seed, long=2.0, tall=0.52):
    """A low wall of field stones, dry laid."""
    r = np.random.default_rng(seed)
    p = Piece()
    for row, (y, size, n) in enumerate(((0.10, 0.27, 5), (0.32, 0.23, 5), (tall - 0.05, 0.20, 6))):
        for j in range(n):
            x = -long / 2 + long * (j + 0.5 + 0.25 * (row % 2) - 0.12) / n
            v, i = rock(1000 + seed * 40 + row * 8 + j, np.array([1.10 * long / n * 0.56, size * 0.72, size * 0.95]), 6, 1, (3, 4, 4)[int(r.integers(3))])
            q = Piece()
            q.v, q.i, q.n = [v.astype(float)], [i], len(v)
            p.join(q, (x, y - 0.12, r.normal(0, 0.03)), r.uniform(-14, 14))
    return p.done()


def well():
    p = Piece()
    n = 8
    for row in range(3):
        for j in range(n):
            a = 2 * np.pi * (j + 0.5 * (row % 2)) / n
            p.block((np.cos(a) * 0.62, 0.14 + row * 0.25, np.sin(a) * 0.62), (0.25, 0.245, 0.50), SHORE, (4, 3, 4)[(j + row) % 3], 0.03, turned(-np.degrees(a)), shade=(0.84, 0.95, 1.04)[row])
    p.flat([(np.cos(t) * 0.56, 0.42, np.sin(t) * 0.56) for t in np.arange(10) * np.pi / 5], SHORE, 13, shade=0.42, away=(0, -1, 0))
    for s in (-1, 1):
        p.block((s * 0.80, 1.10, 0), (0.13, 2.2, 0.13), JOINERY, 1, 0.02)
        p.block((s * 0.80, 0.10, 0), (0.24, 0.22, 0.24), SHORE, 4, 0.03)
    p.block((0, 2.02, 0), (1.95, 0.12, 0.12), JOINERY, 0, 0.02)
    for s in (-1, 1):  # a small shingled roof
        q = [(-1.10, 2.06, s * 0.62), (1.10, 2.06, s * 0.62), (1.10, 2.48, 0), (-1.10, 2.48, 0)]
        p.flat(q, JOINERY, 14, shade=1.05, away=(0, 1.6, 0))
        p.flat([(x, y - 0.06, z) for x, y, z in q], JOINERY, 0, shade=0.6, away=(0, 4, 0))
        p.block((0, 2.04, s * 0.62), (2.26, 0.09, 0.07), JOINERY, 0, 0.012, shade=1.05)
    p.block((0, 2.50, 0), (2.30, 0.11, 0.16), JOINERY, 0, 0.03, shade=1.05)
    p.limb([(-0.68, 1.72, 0), (0.68, 1.72, 0)], [0.075, 0.075], JOINERY, 2, 8, 1.0, (True, True))
    p.limb([(0.10, 1.66, 0.0), (0.10, 1.18, 0.02)], [0.014, 0.014], SALVAGE, 7, 5)
    p.limb([(0.10, 0.93, 0.02), (0.10, 1.10, 0.02), (0.10, 1.16, 0.02)], [0.105, 0.128, 0.130], SALVAGE, 3, 9, [0.85, 1.0, 1.1], (True, False))
    return p.done()


def bench():
    p = Piece()
    for x in (-0.55, 0.55):
        p.block((x, 0.19, 0), (0.10, 0.40, 0.34), JOINERY, 0, 0.015)
    for z in (-0.115, 0.115):
        p.block((0, 0.42, z), (1.50, 0.075, 0.215), JOINERY, 2, 0.02)
    p.block((0, 0.20, 0), (1.15, 0.07, 0.06), JOINERY, 0, 0.012)
    return p.done()


def firewood():
    r = np.random.default_rng(4)
    p = Piece()
    for row in range(4):
        for j in range(6 - row % 2):
            x = -0.62 + 0.235 * j + 0.118 * (row % 2)
            q = 0.105 + r.uniform(-0.012, 0.012)
            p.limb([(x, 0.11 + row * 0.195, -0.36 + r.uniform(-0.05, 0.05)), (x, 0.11 + row * 0.195, 0.36 + r.uniform(-0.05, 0.05))], [q, q], SALVAGE, (1, 4, 1)[int(r.integers(3))], 6, 0.95)
            t = np.arange(6) * np.pi / 3
            p.flat([(x + np.cos(k) * q, 0.11 + row * 0.195 + np.sin(k) * q, 0.40) for k in t], SALVAGE, 3, shade=1.05, away=(x, 0.3, 0))
            p.flat([(x + np.cos(k) * q, 0.11 + row * 0.195 + np.sin(k) * q, -0.40) for k in t], SALVAGE, 3, shade=0.9, away=(x, 0.3, 0))
    for x in (-0.80, 0.70):
        p.block((x, 0.48, 0), (0.07, 0.98, 0.10), JOINERY, 0, 0.012)
    return p.done()


def fish_rack():
    p = Piece()
    for x in (-0.95, 0.95):
        for s in (-1, 1):
            p.limb([(x, 0, s * 0.34), (x * 0.985, 1.42, -s * 0.05)], [0.036, 0.030], JOINERY, 1, 6)
    for y, z in ((1.32, 0.0), (0.88, 0.14), (0.88, -0.14)):
        p.limb([(-1.12, y, z), (1.12, y, z)], [0.026, 0.026], JOINERY, 2, 6, 1, (True, True))
        for j in range(6):
            x = -0.78 + j * 0.31
            c = [(x, y - 0.03, z), (x + 0.055, y - 0.13, z), (x + 0.018, y - 0.27, z), (x + 0.062, y - 0.34, z), (x - 0.062, y - 0.34, z), (x - 0.018, y - 0.27, z), (x - 0.055, y - 0.13, z)]
            p.flat(c, SALVAGE, 11 if j % 3 else 4, shade=1.05, away=(x, y - 0.2, -1))
    return p.done()


def signpost():
    p = Piece()
    p.block((0, 0.80, 0), (0.12, 1.70, 0.12), JOINERY, 1, 0.02, top=0.9)
    p.block((0.26, 1.36, 0.02), (0.86, 0.24, 0.05), JOINERY, 3, 0.02, turned(8))
    p.block((-0.20, 1.06, 0.02), (0.74, 0.21, 0.05), JOINERY, 2, 0.02, turned(-14))
    for k in (-1, 0, 1):
        p.block((0.26 + k * 0.17, 1.36, 0.05 - k * 0.022), (0.075, 0.10, 0.012), JOINERY, 13, 0.003, turned(8))
    p.block((0, 1.68, 0), (0.24, 0.06, 0.24), JOINERY, 0, 0.018)
    q = rock(77, np.array([0.30, 0.2, 0.26]), 7, 1, 4)
    b = Piece()
    b.v, b.i, b.n = [q[0].astype(float)], [q[1]], len(q[0])
    p.join(b)
    return p.done()


def make(old):
    out = {"QuayTile": quay(1), "QuayTileB": quay(2), "QuayTileC": quay(5), "GraniteStep": step(1), "GraniteStepB": step(4), "GraniteStepC": step(9),
           "StoneLight": lantern(), "Jizo": jizo(), "Rubble": rubble(1), "RubbleB": rubble(2), "Well": well(), "Bench": bench(), "Firewood": firewood(), "FishRack": fish_rack(), "Signpost": signpost()}
    out.update({"SeaWall%d" % k: sea_wall(k, k) for k in range(1, 16)})
    flat = {}
    for name, (v, i) in out.items():
        flat[name + ".v"], flat[name + ".i"] = v, i
    return flat
