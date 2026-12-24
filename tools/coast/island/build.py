"""Builds what the Dusk Coast is drawn with, from the terrain, the layout and the pieces beside this file.

    python tools/coast/island/build.py            about a minute; writes tools/coast/island/out (not kept in git)
    tools/godot.ps1 -s tools/coast/island/pack.gd puts it into region1/land.scn and region1/coast/*.res

The light is all painted in beforehand: nothing on the island is lit while the game runs.
  light.png   sunlight (red), contact shadows (green), lamp light (blue) on the ground, 7 px a metre
  ground.png  road (red), grass (green), ash (blue), metres from the waterline (alpha), 3.5 px a metre
  paint.png   the brush the ground is painted with: wash (red), ragged edges (green), blades (blue), sand (alpha)
  atlas.png   the four sheets of painted tiles side by side, for everything that stands (tiles.py)
  cells.bin   the ground (F_*, 12 m) and the pieces (A_*, 7.5 m), each vertex with its own shade, sun and lamp light
"""
from pathlib import Path
import json
import sys
import time
import numpy as np
from PIL import Image, ImageDraw
import terrain as T
import nature
import props
import scatter
import tiles

HERE = Path(__file__).parent
OUT = HERE / "out"
RECT = (-8.0, -232.0, 320.0, 240.0)  # x, z, width, depth of both maps
FINE, SOFT = 7.0, 3.5  # px a metre
SUN = np.array([0.50, 0.95, -0.72])  # toward the sun; the same line is in region1/air.gdshaderinc
SUN /= np.linalg.norm(SUN)
LEAN = -SUN[[0, 2]] / SUN[1]  # a shadow's step along the ground for each metre of height
GRASSY = {"ReedTuft", "GoldTuft", "PearlDaisies", "SunPoppies", "DuskBells", "DuneGrass"}
FLAT = {"QuayTile", "QuayTileB", "QuayTileC", "GraniteStep", "GraniteStepB", "GraniteStepC", "GateSeal", *("SeaWall%d" % k for k in range(16))}  # the ground of the paved places: gets shadows, gives none
BURNING = {"HarbourLight", "LanternLine", "FisherHouse", "NetHouse", "TideShrine", "EmberPit"}  # always lit
FLAMES = [(0, 9), (1, 15)]  # sheet and tile of what glows
rng = np.random.default_rng(2027)
began = time.time()


def say(*what):
    print("[island] %5.1f s" % (time.time() - began), *what, flush=True)


def ease(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def ground_at(x, z):
    """Height of the walked ground, on the same two triangles a square metre as the collision."""
    u = np.clip(x + 4, 0, 307.999)
    v = np.clip(-z + 4, 0, 227.999)
    i, j = u.astype(int), v.astype(int)
    u, v = u - i, v - j
    a, b, c, d = T.H[j, i], T.H[j, i + 1], T.H[j + 1, i], T.H[j + 1, i + 1]
    return a + (b - a) * u + (c - a) * v + (d - b - c + a) * np.maximum(0, u + v - 1)


def cloud(shape, size, seed, slope=1.7):
    """Smooth noise that tiles, about -1 to 1; `size` in pixels of its largest shapes."""
    r = np.random.default_rng(seed)
    f = np.fft.rfft2(r.standard_normal(shape))
    k = np.hypot(np.fft.fftfreq(shape[0])[:, None], np.fft.rfftfreq(shape[1])[None])
    low = 1.0 / size
    f *= np.where(k < low * 0.6, 0, 1 / np.maximum(k, low) ** slope)
    n = np.fft.irfft2(f, s=shape)
    return np.clip(n / n.std() * 0.5, -1.5, 1.5).astype("f4")


def blur(a, r):
    """Three box blurs, which is close to a round one of radius r pixels."""
    n = max(1, int(round(r)))
    for _ in range(3):
        for axis in (0, 1):
            pad = [(0, 0), (0, 0)]
            pad[axis] = (n + 1, n)
            c = np.cumsum(np.pad(a, pad, mode="edge"), axis=axis, dtype="f8")
            w = 2 * n + 1
            a = ((c[w:] - c[:-w]) if axis == 0 else (c[:, w:] - c[:, :-w])).astype("f4") / w
    return a


# ---------------------------------------------------------------- the ground
def ground_mesh():
    ny, nx = T.H.shape
    gy, gx = np.gradient(T.H)
    n = np.dstack([-gx, np.ones_like(gx), gy])  # z = -y
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    i, j = np.meshgrid(np.arange(nx), np.arange(ny))
    pos = np.dstack([i - 4.0, T.H, 4.0 - j]).reshape(-1, 3)
    tone = turf(T.X, T.Y).reshape(-1, 3)
    a = (j[:-1, :-1] * nx + i[:-1, :-1])[T.D[:-1, :-1] >= -21]
    tris = np.concatenate([np.column_stack([a, a + nx, a + 1]), np.column_stack([a + 1, a + nx, a + nx + 1])])  # Godot's front is clockwise
    col = np.column_stack([tone, np.ones(len(tone))])
    return pos, n.reshape(-1, 3), np.zeros((len(pos), 2)), col, tris


def turf(x, y):
    """The grass's own colour: sage on the meadow, deep under the pines, dry gold on the plateau."""
    c = np.broadcast_to(np.array([0.545, 0.600, 0.375]), (*x.shape, 3)).copy()

    def to(rgb, t):
        nonlocal c
        c = c + (np.array(rgb) - c) * t[..., None]
    to([0.545, 0.555, 0.40], ease((56 - y) / 20))
    to([0.355, 0.485, 0.365], ease((y - 96) / 26) * ease((160 - x) / 30))
    to([0.655, 0.605, 0.395], ease((x - 140) / 26) * ease((y - 108) / 20))
    to([0.430, 0.455, 0.415], ease((x - 204) / 16))  # moss on the black coast
    big = cloud((256, 384), 40, 5)[: x.shape[0], : x.shape[1]] if x.shape[0] <= 256 else 0
    return np.clip(c * (1 + 0.10 * big[..., None] * np.array([1.0, 0.75, 0.4])), 0, 1)


def ground_map():
    w, h = int(RECT[2] * SOFT), int(RECT[3] * SOFT)
    x, z = np.meshgrid(RECT[0] + (np.arange(w) + 0.5) / SOFT, RECT[1] + (np.arange(h) + 0.5) / SOFT)
    y = -z
    _, D, beach, road, trail, clear = T.grid(x, y)
    big, mid = cloud((h, w), 60, 11), cloud((h, w), 16, 12)
    volc = ease((x - 209 + 3 * np.cos(0.3 * y)) / 18)
    way = np.maximum(0.5 + (2.45 - road + 0.55 * mid) / 1.9, 0.5 + (1.5 - trail + 0.45 * mid) / 1.7)
    way = np.maximum(way, 0.5 + (5.6 - clear + 1.6 * big + 0.8 * mid) / 3.2)  # the camps have worn the ground bare
    sandy = np.maximum(ease((12 - D + 5 * big) / 7), beach * ease((30 - D) / 10))
    yard = ease((51 - y) / 9) * ease((x - 53) / 9) * ease((130 - x) / 8)
    wreck = ease((50 - y) / 12) * ease((62 - x) / 10)
    sandy = np.maximum(sandy, np.maximum(yard * 0.90, wreck * 0.84))
    grass = 1.02 - sandy + 0.34 * big + 0.16 * mid
    grass = grass * (1 - volc) + volc * (0.16 + 0.42 * big)
    ash = volc + 0.12 * mid
    out = np.dstack([way, grass, ash, 0.5 + D / 24.0])
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype("u1"), "RGBA")


def paint():
    """512 px that tile. Strokes are drawn nine times so they run over the edges."""
    n = 512
    r = np.random.default_rng(7)

    def strokes(count, long, wide, lean, lo, hi, base, soft):
        im = Image.new("L", (n * 3, n * 3), base)
        d = ImageDraw.Draw(im)
        for _ in range(count):
            x, y = r.uniform(0, n, 2)
            a = lean + r.normal(0, 0.22)
            l, w = long * r.uniform(0.5, 1.3), wide * r.uniform(0.5, 1.3)
            t = np.linspace(-1, 1, 9)
            bend = r.uniform(-0.25, 0.25) * l
            px, py = t * l / 2, bend * t * t + 0
            half = w / 2 * np.sqrt(np.clip(1 - np.abs(t) ** 2.6, 0, 1)) * (1 + 0.25 * r.standard_normal(9))
            edge = np.concatenate([np.column_stack([px, py - half]), np.column_stack([px, py + half])[::-1]])
            e = edge @ np.array([[np.cos(a), np.sin(a)], [-np.sin(a), np.cos(a)]])
            v = int(r.uniform(lo, hi))
            for ox in (0, n, 2 * n):
                for oy in (0, n, 2 * n):
                    if -long < x + ox - n < n + long and -long < y + oy - n < n + long:
                        d.polygon([(q[0] + x + ox, q[1] + y + oy) for q in e], fill=v)
        a = np.asarray(im.crop((n, n, 2 * n, 2 * n)), "f4") / 255
        return a if soft == 0 else np.fft.irfft2(np.fft.rfft2(a) * np.exp(-2 * (np.pi * soft) ** 2 * (np.fft.fftfreq(n)[:, None] ** 2 + np.fft.rfftfreq(n)[None] ** 2)), s=(n, n))

    wash = 0.6 * strokes(900, 150, 34, 0.35, 70, 185, 128, 2.2) + 0.4 * strokes(1500, 60, 12, 0.35, 70, 185, 128, 1.0)
    rag = 0.5 + 0.34 * cloud((n, n), 100, 21, 2.1) + 0.55 * (strokes(1500, 34, 13, 0.5, 60, 196, 128, 1.3) - 0.5)
    # tufts: a few blades fanning up out of one point, light with a dark root
    im = Image.new("L", (n * 3, n * 3), 128)
    d = ImageDraw.Draw(im)
    for _ in range(520):
        x, y = r.uniform(0, n, 2)
        size = r.uniform(6, 13)
        light = r.random() < 0.55
        blades = []
        for k in range(r.integers(3, 6)):
            a = r.normal(0, 0.55)
            blades.append((np.sin(a) * size, -np.cos(a) * size * r.uniform(0.6, 1.0), a))
        v = int(r.uniform(165, 215) if light else r.uniform(52, 92))
        for ox in (0, n, 2 * n):
            for oy in (0, n, 2 * n):
                X, Y = x + ox, y + oy
                for bx, by, a in blades:
                    d.polygon([(X - 1.7, Y), (X + 1.7, Y), (X + bx * 0.55 + 1.0, Y + by * 0.62), (X + bx, Y + by)], fill=v)
    blade = np.asarray(im.crop((n, n, 2 * n, 2 * n)), "f4") / 255
    # sand: long low ripples, and here and there a pebble or a shell with its own small shadow
    u, v = np.meshgrid(np.arange(n) / n, np.arange(n) / n)
    warp = cloud((n, n), 200, 31, 2.0)
    ripple = np.sin(2 * np.pi * (v * 11 + u * 3) + 2.6 * warp)
    sand = 0.5 + 0.034 * ripple * (0.6 + 0.6 * cloud((n, n), 150, 32, 2.0)) + 0.06 * (strokes(1800, 34, 5, 0.2, 60, 196, 128, 0.6) - 0.5)
    im = Image.new("L", (n * 3, n * 3), 128)
    d = ImageDraw.Draw(im)
    for _ in range(15):
        x, y = r.uniform(0, n, 2)
        a, b = r.uniform(2.5, 6.5), r.uniform(1.6, 3.6)
        v0 = int(r.uniform(170, 220) if r.random() < 0.5 else r.uniform(70, 95))
        for ox in (0, n, 2 * n):
            for oy in (0, n, 2 * n):
                X, Y = x + ox, y + oy
                d.ellipse((X - a + 0.6, Y - b + 1.8, X + a + 0.6, Y + b + 2.2), fill=88)
                d.ellipse((X - a, Y - b, X + a, Y + b), fill=v0)
    sand += np.asarray(im.crop((n, n, 2 * n, 2 * n)), "f4") / 255 - 0.502
    out = np.dstack([wash, rag, blade, sand])
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype("u1"), "RGBA")


# ---------------------------------------------------------------- the pieces
def turn(t):
    t = np.radians(t)
    return np.array([[np.cos(t), 0, np.sin(t)], [0, 1, 0], [-np.sin(t), 0, np.cos(t)]])


def place_all():
    lib = np.load(HERE / "pieces.npz")
    lib = {k: lib[k] for k in lib.files}
    lib.update(nature.make(lib))
    lib.update(props.make(lib))
    kit(lib)
    layout, walls = scatter.growth(json.loads((HERE / "layout.json").read_text(encoding="utf-8")))
    (OUT / "walls.json").write_text(json.dumps(walls))
    P, N, UV, S, I, kind, base = [], [], [], [], [], [], 0
    names = []
    for name, x, up, z, t, size in layout:
        v, ix = lib[name + ".v"], lib[name + ".i"].astype("i4")
        size = np.broadcast_to(np.array(size, "f4"), 3)
        R = turn(t)
        P.append((v[:, :3] * size) @ R.T + [x, up, z])
        n = (v[:, 3:6] / size) @ R.T
        N.append(n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6))
        UV.append(v[:, 6:8])
        S.append(v[:, 8])
        I.append(ix.reshape(-1, 3) + base)
        kind.append(np.full(ix.size // 3, len(names), "i4"))
        names.append(name)
        base += len(v)
    return [np.concatenate(a).astype("f4") for a in (P, N, UV, S)] + [np.concatenate(I), np.concatenate(kind), np.array(names)]


def on_atlas(uv):
    """A piece's u is its sheet's number and its place on it; here is where that is on the one atlas."""
    k = np.floor(uv[:, 0])
    return np.column_stack([(k % 2 + uv[:, 0] - k) / 2, (k // 2 + uv[:, 1]) / 2])


def kit(lib):
    """The pieces the roadside's sights are made of (tools/coast/roadside_bake.gd), so both are always the same."""
    names = json.loads((HERE.parent / "kit.json").read_text(encoding="utf-8"))
    table, data = {}, b""
    for name in names:
        v, i = lib[name + ".v"].astype("<f4"), lib[name + ".i"].astype("<i4").reshape(-1)
        table[name] = {"at": len(data), "verts": len(v), "indices": i.size}
        data += v.tobytes() + i.tobytes()
    (HERE.parent / "kit.bin").write_bytes(data)
    (HERE.parent / "kit.json").write_text(json.dumps(table, indent=1) + "\n", encoding="utf-8", newline="\n")


def px(x, z):
    return (x - RECT[0]) * FINE, (z - RECT[1]) * FINE


def draw(size, polys, values=None, mode="L"):
    im = Image.new(mode, size, 0 if values is None else -9)
    d = ImageDraw.Draw(im)
    flat = polys.reshape(len(polys), 6)
    if values is None:
        for p in flat.tolist():
            d.polygon(p, fill=255)
    else:
        for p, v in zip(flat.tolist(), values.tolist()):
            d.polygon(p, fill=v)
    return np.asarray(im, "f4")


def light(P, UV, I, kind, names):
    size = (int(RECT[2] * FINE), int(RECT[3] * FINE))
    who = names[kind]
    tri = P[I]
    flat = np.isin(who, list(FLAT))
    # where the sun's line through each corner meets the ground
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    hx, hz = x.copy(), z.copy()
    for _ in range(3):
        up = np.maximum(y - np.maximum(ground_at(hx, hz), -0.1), 0)
        hx, hz = x + LEAN[0] * up, z + LEAN[1] * up
    shade = np.stack(px(hx, hz), 1)[I]
    lift = tri[:, :, 1].mean(1) - ground_at(tri[:, :, 0].mean(1), tri[:, :, 2].mean(1))
    solid = ~flat & ~np.isin(who, list(GRASSY))
    sun = np.ones(size[::-1], "f4")
    for lo, hi, r in [(-9, 0.9, 1), (0.9, 2.8, 1.6), (2.8, 99, 2.6)]:
        pick = solid & (lift >= lo) & (lift < hi)
        sun *= 1 - np.clip(blur(draw(size, shade[pick]) / 255, r) * 1.08, 0, 1)
    say("shadows")
    down = np.stack(px(x, z), 1)[I]
    touch = draw(size, down[~flat & (lift < 0.45) & ~np.isin(who, list(GRASSY))]) / 255
    tuft = draw(size, down[np.isin(who, list(GRASSY)) & (lift < 0.3)]) / 255
    over = draw(size, down[solid & (lift < 5)]) / 255
    near = np.clip(blur(touch, 1.6) * 1.15, 0, 1)
    contact = (1 - 0.62 * near) * (1 - 0.34 * blur(touch, 5)) * (1 - 0.30 * blur(over, 8)) * (1 - 0.34 * np.clip(blur(tuft, 1.5) * 1.6, 0, 1))
    say("contact")
    # the top of everything, for what stands over or before a corner
    order = np.argsort(tri[:, :, 1].mean(1))
    order = order[~np.isin(who[order], list(GRASSY))]
    top = draw(size, down[order], tri[order][:, :, 1].mean(1), "F")
    gx, gz = np.meshgrid(RECT[0] + (np.arange(size[0]) + 0.5) / FINE, RECT[1] + (np.arange(size[1]) + 0.5) / FINE)
    top = np.maximum(top, ground_at(gx, gz))
    # lamp light
    tile = np.floor(UV[I[:, 0]] % 1 * 4).astype(int)
    code = np.floor(UV[I[:, 0], 0]).astype(int) * 16 + tile[:, 0] + tile[:, 1] * 4
    flame = np.isin(code, [s * 16 + t for s, t in FLAMES])
    burns = flame & np.isin(who, list(BURNING))
    c = tri[burns].mean(1)
    area = np.linalg.norm(np.cross(tri[burns][:, 1] - tri[burns][:, 0], tri[burns][:, 2] - tri[burns][:, 0]), axis=1)
    glow = np.zeros(size[::-1], "f4")
    qx, qz = px(c[:, 0], c[:, 2])
    np.add.at(glow, (np.clip(qz, 0, size[1] - 1).astype(int), np.clip(qx, 0, size[0] - 1).astype(int)), area)
    glow = blur(glow, 6) * 60 + blur(glow, 13) * 210
    glow = 1 - np.exp(-glow)
    say("lamps", burns.sum(), "glow up to %.2f" % glow.max())
    face = np.ones(len(P), "f4")
    face[I[flame].reshape(-1)] = 0.5
    face[I[flat].reshape(-1)] = 0.0
    return np.clip(sun, 0, 1), np.clip(contact, 0, 1), glow, top, face


def corners(P, N, S, top, glow):
    """Every corner's own light: is the sun hidden by something taller, how closed in is it, does a lamp reach it."""
    h, w = top.shape

    def at(a, x, z):
        u, v = px(x, z)
        return a[np.clip(v, 0, h - 1).astype(int), np.clip(u, 0, w - 1).astype(int)]
    p = P + N * 0.12
    tilt = SUN[1] / np.hypot(SUN[0], SUN[2])
    away = SUN[[0, 2]] / np.hypot(SUN[0], SUN[2])
    hidden = np.zeros(len(P), "f4")
    for s in (0.35, 0.6, 0.9, 1.3, 1.8, 2.5, 3.4, 4.6, 6.2, 8.4):
        over = at(top, p[:, 0] + away[0] * s, p[:, 2] + away[1] * s) - (p[:, 1] + tilt * s)
        hidden = np.maximum(hidden, np.clip(over / (0.12 + 0.10 * s), 0, 1))
    closed = np.zeros(len(P), "f4")
    for a in np.arange(8) * np.pi / 4:
        horizon = np.zeros(len(P), "f4")
        for s in (0.3, 0.8, 1.8):
            horizon = np.maximum(horizon, (at(top, p[:, 0] + np.cos(a) * s, p[:, 2] + np.sin(a) * s) - p[:, 1]) / np.hypot(s, 0.35))
        closed += np.clip(horizon, 0, 1.4) / 1.4 / 8
    foot = np.clip((P[:, 1] - np.maximum(ground_at(P[:, 0], P[:, 2]), -0.2)) / 0.55, 0, 1)
    shade = S * (1 - 0.46 * closed) * (0.70 + 0.30 * foot)
    lit = at(glow, P[:, 0], P[:, 2]) * np.exp(-np.clip(P[:, 1] - ground_at(P[:, 0], P[:, 2]) - 2.6, 0, 9))
    return np.column_stack([np.clip(shade / 1.25, 0, 1), 1 - hidden, lit, np.ones(len(P))])


def cells(tag, step, pos, nrm, uv, col, tris, out):
    mid = pos[tris].mean(1)
    key = np.floor(mid[:, [0, 2]] / step).astype(int)
    code = key[:, 0] * 4096 + key[:, 1]
    order = np.argsort(code, kind="stable")
    table = []
    for part in np.split(order, np.flatnonzero(np.diff(code[order])) + 1):
        used, ix = np.unique(tris[part], return_inverse=True)
        a, b = key[part[0]]
        table.append(["%s_%d_%d" % (tag, a, -b), len(used), ix.size])
        for data, kind in [(pos[used], "<f4"), (nrm[used], "<f4"), (uv[used], "<f4"), (np.round(np.clip(col[used], 0, 1) * 255), "u1"), (ix.reshape(-1), "<i4")]:
            out.write(np.ascontiguousarray(data).astype(kind).tobytes())
    return table


def main():
    OUT.mkdir(exist_ok=True)
    (OUT / ".gdignore").write_text("")
    for name, make, source in [("paint", paint, "build.py"), ("atlas", tiles.atlas, "tiles.py"), ("ground", ground_map, "build.py")]:
        f = OUT / (name + ".png")
        if not f.exists() or f.stat().st_mtime < (HERE / source).stat().st_mtime:  # these take the longest, and rarely change
            make().save(f)
    say("ground painted")
    P, N, UV, S, I, kind, names = place_all()
    say(len(names), "pieces,", len(I), "triangles")
    sun, contact, glow, top, face = light(P, UV, I, kind, names)
    Image.fromarray((np.dstack([sun, contact, glow]) * 255 + 0.5).astype("u1")).save(OUT / "light.png")
    face[(face == 0) & (N[:, 1] < 0.7)] = 1.0  # only what is walked on
    col = corners(P, N, S, top, glow)
    col[:, 3] = face
    say("corners lit")
    with open(OUT / "cells.bin", "wb") as f:
        pos, nrm, uv, tone, tris = ground_mesh()
        table = cells("F", 12.0, pos, nrm, uv, tone, tris, f)
        ground = len(table)
        table += cells("A", 7.5, P, N, on_atlas(UV), col, I, f)
    (OUT / "cells.json").write_text(json.dumps(table))
    say(ground, "ground cells,", len(table) - ground, "of pieces")


if __name__ == "__main__":
    sys.exit(main())
