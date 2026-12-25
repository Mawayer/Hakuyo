"""Paints the island's map (assets/ui/map/dusk_coast.png) from the island itself: the same ground, roads, trees and
houses the baker sets out, so the two can't disagree. North up; IslandMap has its scale.

    python tools/coast/island/chart.py
"""
import json
from math import cos, pi, radians, sin
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import build
import scatter
import terrain as T

METRES, MIDDLE = (408.86, 230.0), (150.0, -110.0)  # IslandMap's
W, H = 2048, 1152
K = W / METRES[0]  # px a metre
UP = 2  # what is drawn on top is drawn this much larger
INK = np.array([38, 28, 54], "f4")
r = np.random.default_rng(42)


def at(x, y, k=1):
    return ((x - MIDDLE[0]) * K + W / 2) * k, ((-y - MIDDLE[1]) * K + H / 2) * k


def noise(cell, seed):
    q = np.random.default_rng(seed).normal(0, 1, (int(H / cell) + 3, int(W / cell) + 3)).astype("f4")
    return np.asarray(Image.fromarray(q).resize((int((W / cell + 3) * cell), int((H / cell + 3) * cell)), Image.BICUBIC))[:H, :W]


def mix(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[..., None]


def land():
    x, y = np.meshgrid((np.arange(W) + 0.5 - W / 2) / K + MIDDLE[0], -((np.arange(H) + 0.5 - H / 2) / K + MIDDLE[1]))
    # the land's shape at half the size: it is smooth, and this is what takes the time
    wide = lambda f: np.asarray(Image.fromarray(np.asarray(f, "f4")).resize((W, H), Image.BICUBIC))
    tall, D, _, road, trail, clear = map(wide, T.grid(*(g.reshape(H // 2, 2, W // 2, 2).mean((1, 3)) for g in (x, y))))
    m = np.asarray(build.ground_map(), "f4") / 255
    u = np.clip((x - build.RECT[0]) * build.SOFT, 0, m.shape[1] - 1).astype(int)
    v = np.clip((-y - build.RECT[1]) * build.SOFT, 0, m.shape[0] - 1).astype(int)
    grass, ash = m[v, u, 1], m[v, u, 2]
    big, mid, fine = noise(150, 1), noise(34, 2), noise(7, 3)
    c = lambda *k: np.array(k, "f4")
    # the land
    gold = T.ease((x - 137) / 26) * T.ease((y - 100) / 14)
    high = T.ease((y - 104) / 16)
    green = mix(mix(np.broadcast_to(c(143, 163, 92), x.shape + (3,)), c(92, 132, 92), high), c(196, 168, 88), gold)
    a = mix(np.broadcast_to(c(232, 188, 138), x.shape + (3,)), green, (grass - 0.5) * 6 + 0.5 + 0.3 * mid)
    a = mix(a, mix(np.broadcast_to(c(106, 94, 122), x.shape + (3,)), c(128, 126, 112), (grass - 0.52) * 5), (ash - 0.5) * 3 + 0.5)
    a = a * (1 + 0.035 * mid + 0.03 * big + 0.018 * fine)[..., None]
    gy, gx = np.gradient(tall, 1 / K)
    light = np.clip(1 + 0.30 * (-gx * 0.56 - gy * 0.62), 0.62, 1.22)  # the sun stands in the north-east
    a = a * light[..., None]
    steep = T.ease((np.hypot(gx, gy) - 0.55) / 0.35)
    hatch = 0.5 + 0.5 * np.sin((x * 0.8 + y * 0.25 + 0.5 * mid) * 5.2)
    a = mix(a, c(92, 66, 84), steep * (0.50 + 0.30 * hatch))
    way = np.maximum(T.ease((2.9 - road + 0.18 * mid) / 0.7), T.ease((2.05 - trail + 0.16 * mid) / 0.6) * 0.95)
    rim = np.maximum(T.ease((3.7 - road + 0.18 * mid) / 0.7), T.ease((2.75 - trail + 0.16 * mid) / 0.6))
    a = mix(a, a * 0.68, rim - way)
    camp = T.ease((7.6 - clear + 0.5 * mid) / 2.5)
    a = mix(a, c(226, 180, 132), camp * 0.55 * (1 - way))
    a = mix(a, c(250, 214, 158) * (1 + 0.02 * mid[..., None]), way)
    # the sea: pale over the shallows, indigo beyond, with the tide's lines
    out = np.clip(-D, 0, 99)
    s = mix(np.broadcast_to(c(118, 178, 182), x.shape + (3,)), c(62, 104, 142), out / 9)
    s = mix(s, c(44, 58, 108), (out - 6) / 30)
    s = s * (1 + 0.05 * big + 0.02 * mid)[..., None]
    for far, strong in ((2.2, 0.75), (5.2, 0.42), (9.4, 0.24), (15.0, 0.13)):
        line = np.clip(1 - np.abs(out - far - 0.35 * mid - 0.5 * big) / 0.34, 0, 1) * (0.6 + 0.4 * np.clip(fine + mid, -1, 1))
        s = mix(s, c(226, 236, 226), line * strong)
    a = np.where((D < 0)[..., None], s, a)
    shore = np.clip(1 - np.abs(D + 0.1) / 0.42, 0, 1)
    a = mix(a, INK, shore * 0.85)
    a = mix(a, c(246, 214, 170), np.clip(1 - np.abs(D - 1.3) / 0.8, 0, 1) * 0.35)
    return a


def things(layout):
    """Everything that stands, drawn as small signs of itself, the southern ones over the northern."""
    im = Image.new("RGBA", (W * UP, H * UP))
    shade = Image.new("L", im.size)
    d, g = ImageDraw.Draw(im), ImageDraw.Draw(shade)
    m = K * UP
    rgb = lambda *k: tuple(int(v) for v in k) + (255,)
    ink = rgb(*INK)

    def quad(x, y, w, h, turn, dx=0.0, dy=0.0):
        a = radians(turn)
        return [((x - MIDDLE[0] + u * cos(a) - v * sin(a) + dx) * m + W * UP / 2, (-(y + u * sin(a) + v * cos(a) + dy) - MIDDLE[1]) * m + H * UP / 2) for u, v in ((-w, -h), (w, -h), (w, h), (-w, h))]

    def blob(cx, cy, q, colour, n=14, ragged=0.09, target=d):
        target.polygon([(cx + cos(k * 2 * pi / n) * q * (1 + ragged * (-1) ** k), cy + sin(k * 2 * pi / n) * q * 0.86 * (1 + ragged * (-1) ** k)) for k in range(n)], fill=colour)
    paved = {"QuayTile", "GraniteStep"}
    for p in sorted(layout, key=lambda p: (p[0].rstrip("BC") not in paved, p[3])):
        name, x, y, t, size = p[0].rstrip("BC") if p[0][:-1] in paved else p[0], p[1], -p[3], p[4], np.broadcast_to(np.array(p[5], float), 3)
        cx, cy = at(x, y, UP)
        q = float(max(size)) * m
        if name == "QuayTile":
            d.polygon(quad(x, y, size[0], size[2], 0), fill=rgb(*(np.array([206, 172, 150]) * r.uniform(0.94, 1.05))), outline=rgb(160, 128, 124))
        elif name == "GraniteStep":
            d.polygon(quad(x, y, 3, 0.27, t), fill=rgb(214, 182, 152), outline=rgb(140, 112, 120))
        elif name.endswith("Pine"):
            low = name == "LowPine"
            q *= 0.75 if low else 1.75
            blob(cx - 0.55 * q, cy + 0.6 * q, q, 150, target=g)
            tone = np.array([52, 98, 84]) * r.uniform(0.9, 1.12)
            blob(cx, cy, q * 1.12, ink)
            blob(cx, cy, q, rgb(*tone))
            blob(cx + 0.20 * q, cy - 0.24 * q, q * 0.58, rgb(*(tone * 1.32)))
        elif name in ("Bluff", "Reef", "Crag", "SeaBreak", "Dike", "Column"):
            q *= {"Bluff": 0.95, "Reef": 0.8, "Crag": 0.9, "SeaBreak": 1.7, "Dike": 1.6, "Column": 0.6}[name]
            if q < 6:
                continue
            blob(cx - 0.35 * q, cy + 0.4 * q, q, 130, 6, 0.05, g)
            tone = np.array([112, 100, 126]) * r.uniform(0.92, 1.08)
            blob(cx, cy, q * 1.10, ink, 6, 0.05)
            blob(cx, cy, q * 0.95, rgb(*tone), 6, 0.05)
            blob(cx + 0.15 * q, cy - 0.2 * q, q * 0.55, rgb(*(tone * 1.25)), 6, 0.05)
        elif name.endswith("Roof") or name == "OldHall":
            w, h = {"FisherHouseRoof": (3.0, 2.6), "NetHouseRoof": (2.7, 2.3), "TideShrineRoof": (2.2, 2.2), "FracturedRoof": (0, 0), "OldHall": (6.2, 4.6)}[name]
            if not w:
                continue
            w, h = w * size[0], h * size[2]
            tone = np.array({"NetHouseRoof": [214, 134, 72], "OldHall": [72, 72, 110], "TideShrineRoof": [70, 136, 134]}.get(name, [82, 84, 128]))
            g.polygon(quad(x, y, w, h, t, -1.5, -1.6), fill=170)
            d.polygon(quad(x, y, w + 0.3, h + 0.3, t), fill=ink)
            d.polygon(quad(x, y, w, h, t), fill=rgb(*(tone * 0.80)))
            a, b, c_, e = quad(x, y, w, h, t)
            mid = [((a[k] + e[k]) / 2, (b[k] + c_[k]) / 2) for k in (0, 1)]
            top = sorted(((a, b), (e, c_)), key=lambda s: s[0][1] + s[1][1])[0]
            d.polygon([top[0], top[1], (mid[0][1], mid[1][1]), (mid[0][0], mid[1][0])], fill=rgb(*(tone * 1.12)))
            d.line([(mid[0][0], mid[1][0]), (mid[0][1], mid[1][1])], fill=rgb(*np.minimum(tone * 1.5, 255)), width=5)
        elif name == "BanditCanvas":
            blob(cx - 8, cy + 10, 2.5 * m, 150, 4, 0, g)
            d.polygon([(cx, cy - 2.7 * m), (cx + 2.6 * m, cy + 1.7 * m), (cx - 2.6 * m, cy + 1.7 * m)], fill=ink)
            d.polygon([(cx, cy - 2.2 * m), (cx + 2.1 * m, cy + 1.4 * m), (cx - 2.1 * m, cy + 1.4 * m)], fill=rgb(178, 66, 60))
            d.polygon([(cx, cy - 2.2 * m), (cx + 2.1 * m, cy + 1.4 * m), (cx + 0.3 * m, cy + 1.4 * m)], fill=rgb(214, 94, 74))
        elif name in ("SunStone", "MoonStone", "TideStone", "PikeSentinel", "TwinSentinel"):
            g.polygon(quad(x, y, 0.9, 0.9, 0, -0.9, -0.9), fill=170)
            d.polygon([(cx - 0.95 * m, cy + m), (cx - 0.7 * m, cy - 1.7 * m), (cx + 0.6 * m, cy - 1.9 * m), (cx + 0.95 * m, cy + m)], fill=ink)
            d.polygon([(cx - 0.6 * m, cy + 0.7 * m), (cx - 0.42 * m, cy - 1.4 * m), (cx + 0.36 * m, cy - 1.5 * m), (cx + 0.6 * m, cy + 0.7 * m)], fill=rgb(150, 134, 150))
        elif name in ("LintelRuin", "SeaTorii"):
            tone = rgb(176, 158, 158) if name == "LintelRuin" else rgb(206, 84, 66)
            wide = 2.6 if name == "LintelRuin" else 3.6
            d.polygon(quad(x, y, wide + 0.4, 1.0, t), fill=ink)
            d.polygon(quad(x, y, wide, 0.6, t), fill=tone)
        elif name in ("WreckBow", "FishingSkiff", "BrokenKeel"):
            a = radians(t)
            long, wide = {"WreckBow": (3.6, 1.7), "FishingSkiff": (2.4, 0.9), "BrokenKeel": (1.6, 0.6)}[name]
            for grow, tone in ((0.35, ink), (0, rgb(146, 78, 66)), (-0.5, rgb(206, 150, 104))):
                l, w = long + grow, max(wide + grow, 0.2)
                d.polygon([(cx + (cos(k * pi / 8) * l * cos(a) + sin(k * pi / 8) * w * sin(a)) * m, cy + (-cos(k * pi / 8) * l * sin(a) + sin(k * pi / 8) * w * cos(a)) * m) for k in range(16)], fill=tone)
        elif name == "Pier":
            d.polygon(quad(x, y, 1.3 * size[0], 2.2 * size[2], t), fill=rgb(190, 128, 84), outline=ink)
        elif name == "SeaArch":
            d.polygon(quad(x, y, 10.5, 4.3, t), fill=ink)
            d.polygon(quad(x, y, 10.0, 3.8, t), fill=rgb(120, 98, 122))
            d.polygon(quad(x, y, 9.0, 2.0, t, 0.4, 0.8), fill=rgb(152, 128, 144))
        elif name in ("DuneGrass", "PearlDaisies", "SunPoppies", "DuskBells") and r.random() < 0.55:
            tone = {"DuneGrass": (240, 226, 186), "PearlDaisies": (246, 240, 224), "SunPoppies": (226, 112, 76), "DuskBells": (142, 122, 190)}[name]
            d.ellipse((cx - 3, cy - 3, cx + 3, cy + 3), fill=rgb(*tone))
    small = (W, H)
    return np.asarray(im.resize(small, Image.LANCZOS), "f4"), np.asarray(shade.filter(ImageFilter.GaussianBlur(5)).resize(small, Image.LANCZOS), "f4") / 255


def main():
    layout, _ = scatter.growth(json.loads((build.HERE / "layout.json").read_text(encoding="utf-8")))
    a = land()
    over, shade = things(layout)
    a = a * (1 - 0.42 * shade[..., None]) + np.array([40, 26, 70], "f4") * 0.42 * shade[..., None]
    t = over[..., 3:] / 255
    a = a * (1 - t) + over[..., :3] * t
    a += r.normal(0, 2.2, (H, W, 1)) + 3.0 * noise(3, 9)[..., None]
    Image.fromarray(np.clip(a, 0, 255).astype("u1")).save(build.HERE.parents[2] / "assets/ui/map/dusk_coast.png", optimize=True)
    print("[chart] %d x %d" % (W, H))


if __name__ == "__main__":
    main()
