"""Pines, rocks, basalt and what grows on the Dusk Coast. make() gives every piece by name, as pieces.npz has them."""
import numpy as np
from shape import Piece, ball, creased, fit, tile, turned, unit

SHORE = 3
SLATE_DARK, SLATE, STONE, BARK, DRIFT, NEEDLE, PINE, LEAF, SAGE, GOLD, CREAM = 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12


def pad(r, centre, size, high, seed_turn, under=0.52, tone=1.0):
    """One cloud of needles: a low dome with a ragged hem, dark beneath."""
    p = Piece()
    rings = [(0.38, 0.92, 7), (0.76, 0.62, 12), (1.0, 0.12, 24)]
    pos, nrm, uv, sh = [(0, 1.0, 0)], [(0, 1, 0)], [(0.5, 0.5)], [1.12]
    tris, first, before = [], [], 0
    for q, (far, up, n) in enumerate(rings):
        first.append(len(pos))
        for j in range(n):
            a = 2 * np.pi * (j + 0.5 * (q % 2)) / n + seed_turn
            f = far * (1 + r.normal(0, 0.05))
            y = up + r.normal(0, 0.05)
            if q == 2:
                f *= 1.06 if j % 2 else 0.93
                y += -0.15 if j % 2 else 0.05
            pos.append((np.cos(a) * f, y, np.sin(a) * f))
            nrm.append((np.cos(a) * far * 0.9, 1.15 - 0.55 * far, np.sin(a) * far * 0.9))
            uv.append((0.5 + 0.5 * np.cos(a) * far, 0.5 + 0.5 * np.sin(a) * far))
            sh.append((1.10, 1.0, 0.80 if j % 2 else 0.72)[q])
    n0 = rings[0][2]
    tris += [(0, 1 + j, 1 + (j + 1) % n0) for j in range(n0)]
    for q in (0, 1):
        a0, na, b0, nb = first[q], rings[q][2], first[q + 1], rings[q + 1][2]
        i = j = 0
        while i < na or j < nb:  # sew the two rings together
            if j < nb and (i >= na or (j + 0.5 * ((q + 1) % 2)) / nb <= (i + 0.5 * (q % 2)) / na):
                tris.append((a0 + i % na, b0 + j % nb, b0 + (j + 1) % nb))
                j += 1
            else:
                tris.append((a0 + i % na, b0 + j % nb, a0 + (i + 1) % na))
                i += 1
    scale = np.array([size[0], high, size[1]])
    pos = np.array(pos) * scale + centre
    p.add(pos, np.array(nrm) / scale * scale.mean(), tile(SHORE, PINE, uv), np.array(sh) * tone, tris)
    # beneath
    hem = pos[first[2]:]
    low = np.vstack([hem, np.asarray(centre) + [0, high * 0.12, 0]])
    m = len(hem)
    p.add(low, np.tile([0, -1.0, 0], (m + 1, 1)), tile(SHORE, NEEDLE, [(0.5 + 0.5 * np.cos(j), 0.5 + 0.5 * np.sin(j)) for j in range(m + 1)]), under, [(j, (j + 1) % m, m) for j in range(m)])
    return p


def pine(seed, trunk, pads, girth=0.24):
    """`trunk`: the line it grew along. `pads`: (how far up the line, sideways x, up, z, half width, half depth, height)."""
    r = np.random.default_rng(seed)
    p = Piece()
    T = np.array(trunk, float)
    k = np.linspace(0, 1, 9)
    along = np.linspace(0, 1, len(T))
    # a soft curve through the points
    line = np.column_stack([np.interp(k, along, T[:, c]) for c in range(3)])
    line[1:-1] = (line[:-2] + 2 * line[1:-1] + line[2:]) / 4
    p.limb(line, girth * np.array([1.9, 1.12, 0.95, 0.88, 0.80, 0.70, 0.60, 0.48, 0.34]), SHORE, BARK, 7, np.linspace(0.78, 1.08, 9))
    for a in (0.3, 2.3, 4.4):  # roots
        d = np.array([np.cos(a + seed), 0, np.sin(a + seed)])
        p.limb([[0, 1.4 * girth, 0], d * 1.25 * girth + [0, 0.55 * girth, 0], d * 2.75 * girth + [0, -0.06, 0]], np.array([0.75, 0.55, 0.16]) * girth, SHORE, BARK, 5, [1, 0.9, 0.75])
    for up, x, y, z, w, d, h in pads:
        root = np.array([np.interp(up, k, line[:, c]) for c in range(3)])
        end = root + [x, y, z]
        if abs(x) + abs(z) > 0.3:
            bend = root * 0.45 + end * 0.55 + [0, -0.10 * np.hypot(x, z), 0]
            p.limb([root, bend, end + [0, 0.1, 0]], np.array([0.42, 0.30, 0.16]) * girth, SHORE, BARK, 5, [0.9, 0.85, 0.7])
        t = r.uniform(0, 6)
        p.join(pad(r, end, (w, d), h, t))
        # a smaller cloud leaning on the big one keeps its outline from being a plain oval
        a = r.uniform(0, 2 * np.pi)
        p.join(pad(r, end + np.array([np.cos(a) * w * 0.62, -0.10 * h, np.sin(a) * d * 0.62]), (w * 0.60, d * 0.62), h * 0.78, t + 1, tone=0.94))
    return p.done()


def rock(seed, size, cuts=13, times=2, sheet_tile=SLATE, moss=None, floor=-0.12, keep=(0.60, 0.86)):
    """A boulder: a ball with flat cuts taken off it, soft where cuts barely meet and sharp where they do."""
    r = np.random.default_rng(seed)
    v, f = ball(times)
    v = v * (1 + 0.05 * r.standard_normal((len(v), 1)))
    planes = unit(r.standard_normal((cuts, 3)) * [1, 0.8, 1])
    planes = np.vstack([planes, unit([0.15, 1, 0.1])])
    for n in planes:
        over = np.maximum(v @ n - r.uniform(*keep), 0)
        v = v - over[:, None] * n
    v[:, 1] = np.maximum(v[:, 1], floor)
    f = f[~np.all(v[f][:, :, 1] <= floor + 1e-6, axis=1)]
    v = v * size
    v[:, 1] -= floor * size[1] + 0.10 * size[1]
    pos, nrm, tris = creased(v, f)
    p = Piece()
    face = unit(np.cross(pos[tris[:, 1]] - pos[tris[:, 0]], pos[tris[:, 2]] - pos[tris[:, 0]]))
    top = v[:, 1].max()
    green = np.zeros(len(tris), bool)
    if moss is not None:
        green = (face[:, 1] > 0.72) & (pos[tris][:, :, 1].mean(1) > top * 0.42)
    for which, index in ((~green, sheet_tile), (green, moss)):
        if not which.any():
            continue
        used, ix = np.unique(tris[which], return_inverse=True)
        q, n = pos[used], nrm[used]
        flat = np.where(np.abs(n[:, 1:2]) > 0.6, q[:, [0, 2]] / size[[0, 2]], np.column_stack([(q[:, 0] + q[:, 2]) / (size[0] + size[2]) * 1.4, q[:, 1] / size[1] - 0.4]))
        shade = 0.80 + 0.28 * np.clip(q[:, 1] / top, 0, 1)
        p.add(q, n, tile(SHORE, index, 0.5 + 0.46 * flat), shade, ix.reshape(-1, 3))
    return p.done()


def heap(seeds, spots, times=1, cuts=8, index=SLATE):
    p = Piece()
    for s, (x, z, size, turn) in zip(seeds, spots):
        v, i = rock(s, np.array([1.0, 0.72, 0.8]) * size, cuts, times, index)
        q = Piece()
        q.v, q.i, q.n = [v.astype(float)], [i], len(v)
        p.join(q, (x, -0.03 * size, z), turn)
    return p.done()


def column(p, x, z, radius, low, high, turn, lean, r, index=SLATE):
    """One six-sided stone, its top edge worn off and one or two cracks round it."""
    a = np.arange(6) * np.pi / 3 + turn
    cut = min(0.13, radius * 0.22)
    marks = [low] + sorted(r.uniform(low + (high - low) * 0.25, high - (high - low) * 0.12, 1 if high - low > 1.2 else 0)) + [high - cut]

    def ring(y, k):
        s = (y - low) / max(high - low, 0.01)
        return np.column_stack([x + np.cos(a) * radius * k + lean[0] * s, np.full(6, y), z + np.sin(a) * radius * k + lean[1] * s])
    middle = [x, (low + high) / 2, z]
    for m in range(len(marks) - 1):
        slip = 1 - 0.035 * (m % 2)
        A, B = ring(marks[m], slip * 1.02), ring(marks[m + 1] - (0.03 if m + 1 < len(marks) - 1 else 0), slip)
        sa, sb = (0.72 + 0.28 * (marks[q] - low) / (high - low) for q in (m, m + 1))
        for j in range(6):
            k = (j + 1) % 6
            q = np.array([A[j], A[k], B[k], B[j]])
            n = np.cross(q[1] - q[0], q[3] - q[0])
            n = n if n @ (q.mean(0) - middle) > 0 else -n
            p.add(q, np.tile(n, (4, 1)), tile(SHORE, SLATE_DARK, [(0, 1), (1, 1), (1, 0), (0, 0)]), np.array([sa, sa, sb, sb]), [(0, 1, 2), (0, 2, 3)])
    B, C = ring(high - cut, 1.0), ring(high, 1 - cut / radius)
    for j in range(6):
        k = (j + 1) % 6
        p.flat([B[j], B[k], C[k], C[j]], SHORE, index, uv=[(0, 0.12), (1, 0.12), (1, 0.03), (0, 0.03)], shade=1.10, away=[x, low, z])
    p.flat(C, SHORE, index, shade=1.04, away=[x, low, z])


def basalt(seed, wide, deep, low, high, radius, fall=0.5):
    """Columns side by side, tallest at the back, stepping down to the sides."""
    r = np.random.default_rng(seed)
    p = Piece()
    step = radius * np.sqrt(3) * 0.99
    rows = int(np.ceil(2 * deep / (radius * 1.5)))
    for m in range(rows):
        z = -deep + radius + m * radius * 1.5
        for x in np.arange(-wide + radius + (m % 2) * step / 2, wide - radius * 0.6, step):
            far = np.hypot(x / wide, z / deep * 0.8)
            top = low + (high - low) * np.clip(1.02 - fall * far ** 1.4 - 0.16 * (m / rows) - r.uniform(0, 0.17), 0.2, 1)
            column(p, x + r.normal(0, 0.02), z + r.normal(0, 0.02), radius * 0.985, low, top, np.pi / 6, r.normal(0, 0.03, 2), r)
    return p.done()


def blades(p, r, n, tall, spread, width, index, lean=0.55, at=(0, 0), tip=1.12):
    for j in range(n):
        a = 2 * np.pi * (j + r.uniform(-0.3, 0.3)) / n
        d = np.array([np.cos(a), 0, np.sin(a)])
        side = np.array([-d[2], 0, d[0]]) * width * r.uniform(0.8, 1.2)
        h, out = tall * r.uniform(0.62, 1.0), lean * tall * r.uniform(0.5, 1.15)
        root = np.array([at[0], -0.03, at[1]]) + d * spread * r.uniform(0.1, 1)
        mid, end = root + d * out * 0.38 + [0, h * 0.68, 0], root + d * out + [0, h, 0]
        pos = [root - side, root + side, mid + side * 0.8, mid - side * 0.8, end]
        n1 = unit(d * 0.35 + [0, 1, 0])
        p.add(pos, np.tile(n1, (5, 1)), tile(SHORE, index, [(0.2, 0.95), (0.8, 0.95), (0.7, 0.45), (0.3, 0.45), (0.5, 0.05)]), [0.60, 0.60, 0.98, 0.98, tip], [(0, 1, 2), (0, 2, 3), (3, 2, 4)])


def tuft(seed, index=LEAF, n=11, tall=0.46):
    r = np.random.default_rng(seed)
    p = Piece()
    blades(p, r, n, tall, 0.12, 0.026, index)
    blades(p, r, 5, tall * 0.62, 0.20, 0.024, SAGE if index == LEAF else LEAF, 0.8)
    return p.done()


def plumes(seed):
    """Pampas: a low tussock and a few pale feathers over it."""
    r = np.random.default_rng(seed)
    p = Piece()
    blades(p, r, 12, 0.52, 0.13, 0.022, SAGE, 0.75)
    for j in range(5):
        a = r.uniform(0, 2 * np.pi)
        d = np.array([np.cos(a), 0, np.sin(a)])
        h = r.uniform(0.62, 0.92)
        base, neck = d * 0.05, d * 0.13 + [0, h * 0.62, 0]
        side = np.array([-d[2], 0, d[0]])
        p.add([base - side * 0.008, base + side * 0.008, neck], np.tile(UPISH(d), (3, 1)), tile(SHORE, GOLD, [(0.4, 1), (0.6, 1), (0.5, 0)]), [0.7, 0.7, 1.0], [(0, 1, 2)])
        tip = neck + d * 0.17 + [0, h * 0.36, 0]
        for w in (side * 0.062, d * 0.05 + np.array([0, -0.02, 0])):
            m = neck * 0.52 + tip * 0.48
            p.add([neck, m + w, tip, m - w], np.tile(UPISH(d), (4, 1)), tile(SHORE, CREAM, [(0.5, 1), (1, 0.5), (0.5, 0), (0, 0.5)]), [0.80, 0.96, 1.06, 0.92], [(0, 1, 2), (0, 2, 3)])
    return p.done()


def UPISH(d):
    return unit(np.asarray(d) * 0.3 + [0, 1, 0])


def flowers(seed, sheet, petal, heart, n=8, tall=0.34, big=0.075):
    r = np.random.default_rng(seed)
    p = Piece()
    blades(p, r, 8, 0.17, 0.20, 0.028, LEAF, 0.9)
    for j in range(n):
        a, q = r.uniform(0, 2 * np.pi), 0.34 * np.sqrt(r.uniform(0.02, 1))
        root = np.array([np.cos(a) * q * 0.7, -0.02, np.sin(a) * q * 0.7])
        head = np.array([np.cos(a) * q, tall * r.uniform(0.6, 1.0), np.sin(a) * q])
        s = np.array([-np.sin(a), 0, np.cos(a)]) * 0.008
        p.add([root - s, root + s, head], np.tile([0, 1.0, 0], (3, 1)), tile(SHORE, LEAF, [(0.4, 1), (0.6, 1), (0.5, 0.1)]), [0.6, 0.6, 0.9], [(0, 1, 2)])
        tilt = unit(np.array([np.cos(a), 0, np.sin(a)]) * 0.4 + [0, 1, 0])
        u = unit(np.cross(tilt, [0.3, 0, 1]))
        w = np.cross(tilt, u)
        ring = [head + (u * np.cos(t) + w * np.sin(t)) * big * (1.0 if k % 2 else 0.52) + tilt * (0.012 if k % 2 else 0) for k, t in enumerate(np.arange(10) * np.pi / 5 + r.uniform(0, 1))]
        p.add(ring + [head], np.tile(tilt, (11, 1)), tile(sheet, petal, [(0.5 + 0.4 * np.cos(k), 0.5 + 0.4 * np.sin(k)) for k in range(11)]), [1.12] * 10 + [0.86], [(k, (k + 1) % 10, 10) for k in range(10)])
        e = head + tilt * 0.016
        p.add([e + u * 0.018, e - u * 0.010 + w * 0.016, e - u * 0.010 - w * 0.016], np.tile(tilt, (3, 1)), tile(1, heart, [(0.4, 0.4), (0.6, 0.4), (0.5, 0.6)]), 1.1, [(0, 1, 2)])
    return p.done()


def driftwood(seed):
    r = np.random.default_rng(seed)
    p = Piece()
    p.limb([[-0.85, 0.06, 0.05], [-0.35, 0.10, -0.04], [0.15, 0.09, 0.03], [0.62, 0.15, -0.06], [0.88, 0.26, -0.14]], [0.10, 0.105, 0.085, 0.06, 0.018], SHORE, DRIFT, 6, 1.05, (True, False))
    p.limb([[0.10, 0.12, 0.02], [0.26, 0.24, 0.14], [0.34, 0.40, 0.18]], [0.05, 0.035, 0.012], SHORE, DRIFT, 5)
    p.limb([[-0.42, 0.10, -0.02], [-0.50, 0.17, -0.20]], [0.045, 0.015], SHORE, DRIFT, 5)
    return p.done()


def make(old):
    """`old`: the pieces of Astra's kit. Where a new one has a wall in the game it fills the old one's box."""
    def box(name):
        v = old[name + ".v"]
        return v[:, :3].min(0), v[:, :3].max(0)
    out = {}
    out["WindPine"] = pine(3, [(0, -0.05, 0), (0.10, 0.9, 0.05), (0.55, 1.8, -0.02), (0.62, 2.7, 0.08), (0.20, 3.6, 0.0), (-0.05, 4.2, 0.02)], [
        (0.36, 1.45, 0.55, 0.35, 1.05, 0.82, 0.40), (0.50, -1.45, 0.55, -0.20, 1.10, 0.86, 0.42), (0.62, 1.05, 0.62, -0.55, 0.98, 0.76, 0.38),
        (0.76, -0.95, 0.45, 0.55, 0.96, 0.78, 0.38), (1.0, 0.10, 0.10, 0.0, 1.12, 0.94, 0.50)])
    out["CliffPine"] = pine(8, [(0, -0.05, 0), (-0.14, 1.1, 0.04), (0.16, 2.2, -0.05), (0.02, 3.3, 0.05), (0.20, 4.3, 0.0), (0.16, 4.75, 0)], [
        (0.44, -1.15, 0.42, 0.30, 0.98, 0.76, 0.38), (0.54, 1.25, 0.40, -0.25, 1.00, 0.78, 0.38), (0.72, -0.85, 0.35, -0.45, 0.90, 0.70, 0.36),
        (0.82, 0.80, 0.30, 0.40, 0.84, 0.68, 0.35), (1.0, 0.0, 0.05, 0.0, 0.92, 0.78, 0.50)], 0.20)
    # leaning far out, for the edges of cliffs and the shore
    out["LeaningPine"] = pine(15, [(0, -0.05, 0), (0.45, 0.8, 0.0), (1.15, 1.5, 0.05), (1.75, 2.2, 0.0), (2.35, 2.6, 0.05), (2.75, 2.8, 0)], [
        (0.52, -0.55, 0.95, 0.35, 1.0, 0.8, 0.40), (0.70, 0.35, 0.85, -0.65, 0.95, 0.78, 0.38), (0.86, 0.10, 0.25, 0.85, 0.86, 0.72, 0.34), (1.0, 0.35, 0.10, 0.0, 1.08, 0.88, 0.44)], 0.22)
    out["LowPine"] = pine(21, [(0, -0.05, 0), (0.08, 0.3, 0.02), (0.02, 0.6, 0.0), (0.05, 0.8, 0)], [
        (0.5, 0.55, 0.12, 0.15, 0.66, 0.54, 0.34), (0.7, -0.50, 0.14, -0.15, 0.62, 0.52, 0.32), (1.0, 0, 0.12, 0, 0.60, 0.54, 0.36)], 0.10)
    out["Bluff"] = fit(rock(5, np.array([1.5, 1.35, 1.22]), 14, 2, SLATE, LEAF), *box("Bluff"))
    out["Crag"] = fit(rock(6, np.array([1.5, 1.35, 1.22]), 14, 2, SLATE), *box("Bluff"))
    out["Reef"] = fit(rock(12, np.array([1.25, 0.9, 0.85]), 11, 2, STONE), *box("Reef"))
    out["Shingle"] = heap([31, 32, 33], [(0.0, 0.0, 0.42, 20), (0.62, 0.28, 0.26, 80), (-0.36, 0.34, 0.17, 140)], 1, 7, STONE)
    out["Pebbles"] = heap([41, 42, 43, 44], [(0.0, 0.0, 0.17, 10), (0.32, 0.12, 0.12, 60), (-0.20, 0.24, 0.10, 100), (0.10, -0.30, 0.08, 170)], 1, 5, STONE)
    lo, hi = box("SeaBreak")
    out["SeaBreak"] = fit(basalt(51, 1.95, 1.85, lo[1], hi[1], 0.52), lo, hi)
    lo, hi = box("Dike")
    out["Dike"] = fit(basalt(57, 1.65, 1.65, lo[1], hi[1], 0.56, 0.62), lo, hi)
    p = Piece()
    r = np.random.default_rng(61)
    lo, hi = box("Column")
    column(p, 0, 0, 0.84, lo[1], hi[1], 0, (0, 0), r)
    out["Column"] = fit(p.done(), lo, hi)
    p = Piece()
    for x, z, w, h in [(0.0, 0.0, 0.24, 0.58), (0.38, 0.14, 0.20, 0.36), (-0.34, 0.20, 0.21, 0.40), (0.10, 0.42, 0.17, 0.22), (-0.10, -0.38, 0.19, 0.30), (-0.70, 0.02, 0.15, 0.16), (0.74, -0.12, 0.14, 0.14)]:
        column(p, x, z, w, -0.14, h, 0.5, r.normal(0, 0.05, 2), r)
    out["CinderFan"] = p.done()
    out["ReedTuft"] = tuft(71)
    out["GoldTuft"] = tuft(72, GOLD, 10, 0.42)
    out["DuneGrass"] = plumes(73)
    out["SunPoppies"] = flowers(81, 1, 2, 13)
    out["PearlDaisies"] = flowers(82, SHORE, 15, 3, 10, 0.28, 0.062)
    out["DuskBells"] = flowers(83, SHORE, SLATE, 3, 7, 0.42, 0.066)
    out["Driftwood"] = driftwood(91)
    flat = {}
    for name, (v, i) in out.items():
        flat[name + ".v"], flat[name + ".i"] = v, i
    return flat


if __name__ == "__main__":
    lib = np.load("pieces.npz")
    for name, a in make({k: lib[k] for k in lib.files}).items():
        if name.endswith(".i"):
            print("%-12s %5d" % (name[:-2], len(a)))
