"""Paints the inventory's own textures: two outfits and the gold-seam weapon skin (placeholders over the
hero's and the weapons' own UVs), and the window's wood, cloth, slot and dusk scene.

    python tools/gear_art/make_textures.py

Pillow and numpy only; no credits. Run it again after changing a colour, then let Godot import.
"""
import io
import os

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

import glb

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GEAR = os.path.join(ROOT, "assets", "gear")
UI = os.path.join(ROOT, "assets", "ui", "inventory")
INK = (19, 15, 25)


def rgb(text):
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4))


def lum(a):
    return a[..., 0] * 0.3 + a[..., 1] * 0.59 + a[..., 2] * 0.11


# ---------------------------------------------------------------- outfits
def hero_texture():
    doc, blob = glb.load(os.path.join(ROOT, "assets", "characters", "hero", "hero.glb"))
    view = doc["bufferViews"][doc["images"][0]["bufferView"]]
    start = view.get("byteOffset", 0)
    return Image.open(io.BytesIO(blob[start:start + view["byteLength"]])).convert("RGB")


def outfit(name, cream, navy, leather, trim):
    """The starting clothes in other colours, only where the armor patches say there is clothing.
    The scarf, the hair and the skin stay."""
    base = np.asarray(hero_texture(), float)
    mask = Image.new("L", (1024, 1024), 0)
    for patch in ("t1_duelist_armor", "t1_duelist_boots", "t1_guardian_armor", "t1_guardian_boots"):
        mask = ImageChops.lighter(mask, Image.open(os.path.join(GEAR, patch + ".png")).convert("RGBA").getchannel("A"))
    r, g, b = base[..., 0], base[..., 1], base[..., 2]
    light = lum(base)
    is_navy = (b > r + 12)
    is_leather = (r > b + 45) & (light < 150)
    out = np.zeros_like(base)
    for where, color, mean in ((~is_navy & ~is_leather, cream, 226.0), (is_navy, navy, 58.0), (is_leather, leather, 92.0)):
        k = np.clip(light / mean, 0.45, 1.5)[..., None] ** 0.9
        out = np.where(where[..., None], np.clip(np.array(rgb(color), float) * k, 0, 255), out)
    # a stitched edge where the light cloth meets the dark
    edge = np.asarray(Image.fromarray((is_navy * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(7)).filter(ImageFilter.MaxFilter(9)), float) / 255
    hem = (edge > 0.5) & ~is_navy & ~is_leather
    out = np.where(hem[..., None], np.array(rgb(trim), float) * np.clip(light / 215.0, 0.6, 1.15)[..., None], out)
    im = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).convert("RGBA")
    im.putalpha(mask)
    im.save(os.path.join(GEAR, name + ".png"), optimize=True)


# ---------------------------------------------------------------- weapon skin
def seams(name, source, seed, cells):
    """Steel turned to dark shrine iron, mended with gold: the cracks are the borders of random cells."""
    a = np.asarray(Image.open(os.path.join(ROOT, "assets", "props", source)).convert("RGB"), float)
    h, w = a.shape[:2]
    light = lum(a)
    steel = (a.max(-1) - a.min(-1) < 34) & (light > 78)
    steel = np.asarray(Image.fromarray((steel * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(5)), float) > 127
    rng = np.random.default_rng(seed)
    pts = rng.random((cells, 2)) * (w, h)
    yy, xx = np.mgrid[0:h, 0:w]
    wob = np.sin(yy / 9.0) * 3 + np.sin(xx / 13.0 + yy / 23.0) * 4
    d = np.sqrt((xx[..., None] + wob[..., None] - pts[:, 0]) ** 2 + ((yy[..., None] - pts[:, 1]) * 0.55) ** 2)
    d.partition(1, axis=-1)
    gap = d[..., 1] - d[..., 0]
    k = (light / 150.0)[..., None]
    iron = np.array(rgb("4a4a60"), float) * k ** 1.3
    out = np.where(steel[..., None], iron, a * 0.92)
    glow = np.clip(1.0 - gap / 9.0, 0, 1)[..., None] * 0.45
    line = np.clip(1.6 - gap / 2.2, 0, 1)[..., None]
    gold = np.array(rgb("f7c65a"), float)
    out = np.where(steel[..., None], out * (1 - glow) + np.array(rgb("a8662c"), float) * glow, out)
    out = np.where(steel[..., None], out * (1 - line) + gold * line, out)
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(os.path.join(GEAR, name + ".png"), optimize=True)


# ---------------------------------------------------------------- the window
def smooth_noise(w, h, cw, ch, seed, tile=False):
    rng = np.random.default_rng(seed)
    n = rng.random((max(2, h // ch), max(2, w // cw)))
    if tile:
        n = np.tile(n, (3, 3))
        im = Image.fromarray((n * 255).astype(np.uint8)).resize((w * 3, h * 3), Image.BICUBIC).crop((w, h, w * 2, h * 2))
    else:
        im = Image.fromarray((n * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    return np.asarray(im, float) / 255.0


def wood():
    """Dark planks at dusk; repeats both ways."""
    w, h, rows = 512, 512, 4
    a = np.zeros((h, w, 3))
    tall = h // rows
    tones = ["3b2830", "35242d", "3f2b31", "33222c"]
    for r in range(rows):
        y0 = r * tall
        grain = smooth_noise(w, tall, 128, 5, 20 + r, True) * 0.6 + smooth_noise(w, tall, 64, 2, 40 + r, True) * 0.4
        ramp = np.linspace(1.10, 0.90, tall)[:, None]
        a[y0:y0 + tall] = np.array(rgb(tones[r]), float) * ((0.80 + 0.40 * grain) * ramp)[..., None]
        a[y0:y0 + 2] = np.array(rgb("5a3d3d"), float)
        a[y0 + tall - 4:y0 + tall] = np.array(rgb("150f18"), float)
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for r in range(rows):
        x = (r * 211 + 90) % w
        d.rectangle([x, r * tall + 2, x + 3, (r + 1) * tall - 4], fill=rgb("17111a"))
        d.line([x + 4, r * tall + 3, x + 4, (r + 1) * tall - 6], fill=rgb("523740"))
        for dx in (-16, 20):
            for dy in (22, tall - 26):
                cx, cy = (x + dx) % w, r * tall + dy
                d.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], fill=rgb("17111a"))
                d.ellipse([cx - 3, cy - 4, cx + 3, cy + 2], fill=rgb("8a6242"))
    im.save(os.path.join(UI, "wood.png"), optimize=True)


def cloth_fill(w, h, seed, folds):
    x = np.linspace(0, 1, w)[None, :]
    y = np.linspace(0, 1, h)[:, None]
    fold = 0.5 + 0.5 * np.sin(x * np.pi * 2 * folds + np.sin(x * 9 + seed) * 1.3 + y * 0.8)
    weave = smooth_noise(w, h, 3, 3, seed) * 0.08
    return (0.80 + 0.22 * fold) * (1.10 - 0.26 * y) + weave


def banner():
    """The red cloth over the window's top: swallow-tailed ends, gold stitching. Three-slice, 130 px ends."""
    s = 2
    w, h = 768 * s, 128 * s
    shape = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(shape)
    top, low = 8 * s, h - 12 * s
    d.polygon([(8 * s, top), (w - 8 * s, top), (w - 40 * s, (top + low) // 2), (w - 8 * s, low), (8 * s, low), (40 * s, (top + low) // 2)], fill=255)
    body = cloth_fill(w, h, 3, 7)[..., None] * np.array(rgb("b23a35"), float)
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ink = shape.filter(ImageFilter.MaxFilter(4 * s + 1))
    shadow = ImageChops.offset(ink, 0, 5 * s).filter(ImageFilter.GaussianBlur(4 * s)).point(lambda v: int(v * 0.5))
    im.paste((8, 6, 12, 255), (0, 0), shadow)
    im.paste(INK + (255,), (0, 0), ink)
    im.paste(Image.fromarray(np.clip(body, 0, 255).astype(np.uint8)), (0, 0), shape)
    d = ImageDraw.Draw(im)
    for y, tone in ((top + 9 * s, "f0c07a"), (low - 9 * s, "d9a05c")):
        x = 52 * s
        while x < w - 52 * s:
            d.line([x, y, x + 11 * s, y], fill=rgb(tone), width=2 * s)
            x += 20 * s
    im.resize((w // s, h // s), Image.LANCZOS).save(os.path.join(UI, "banner.png"), optimize=True)


def flap():
    """A shop curtain's flap, for the tabs, in pale grey so the game can dye it. Nine-slice, 22 px."""
    s = 4
    w, h = 128 * s, 64 * s
    shape = Image.new("L", (w, h), 0)
    ImageDraw.Draw(shape).polygon([(5 * s, h), (5 * s, 10 * s), (12 * s, 4 * s), (w - 12 * s, 4 * s), (w - 5 * s, 10 * s), (w - 5 * s, h)], fill=255)
    body = np.clip(cloth_fill(w, h, 5, 3) * 215, 0, 255)[..., None].repeat(3, -1)
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    im.paste((28, 22, 34, 255), (0, 0), shape.filter(ImageFilter.MaxFilter(3 * s + 1 - s % 2 if (3 * s + 1) % 2 else 3 * s + 2)))
    im.paste(Image.fromarray(body.astype(np.uint8)), (0, 0), shape)
    ImageDraw.Draw(im).line([(14 * s, 11 * s), (w - 14 * s, 11 * s)], fill=(255, 250, 240, 255), width=s)
    im.resize((w // s, h // s), Image.LANCZOS).save(os.path.join(UI, "flap.png"), optimize=True)


def slot():
    """A tray cut into the wood: dark, bronze-lipped, lit from below. Nine-slice, 20 px."""
    s = 4
    n = 128 * s
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cut = lambda m, c: [(m + c, m), (n - m - c, m), (n - m, m + c), (n - m, n - m - c), (n - m - c, n - m), (m + c, n - m), (m, n - m - c), (m, m + c)]
    d.polygon(cut(2 * s, 11 * s), fill=INK + (255,))
    d.polygon(cut(5 * s, 10 * s), fill=rgb("8f6440") + (255,))
    d.polygon(cut(7 * s, 9 * s), fill=rgb("4f3530") + (255,))
    d.polygon(cut(9 * s, 9 * s), fill=INK + (255,))
    inner = Image.new("L", (n, n), 0)
    ImageDraw.Draw(inner).polygon(cut(11 * s, 8 * s), fill=255)
    yy, xx = np.mgrid[0:n, 0:n] / n
    glow = np.clip(1.0 - np.hypot(xx - 0.5, yy - 0.62) * 1.75, 0, 1)[..., None]
    fill = np.array(rgb("241a24"), float) * (1 - glow) + np.array(rgb("5a3e3c"), float) * glow
    fill *= np.clip((yy - 0.06) * 6, 0.55, 1)[..., None]
    im.paste(Image.fromarray(fill.astype(np.uint8)), (0, 0), inner)
    d = ImageDraw.Draw(im)
    d.line([(17 * s, n - 8 * s), (n - 17 * s, n - 8 * s)], fill=rgb("d6a566") + (255,), width=s)
    im.resize((128, 128), Image.LANCZOS).save(os.path.join(UI, "slot.png"), optimize=True)


def pines(d, w, base, color, seed, low, high, s):
    rng = np.random.default_rng(seed)
    x = -20.0 * s
    while x < w + 20 * s:
        tall = rng.uniform(low, high) * s
        half = tall * rng.uniform(0.20, 0.27)
        for k in range(4):
            top = base - tall + tall * 0.20 * k
            wide = half * (0.42 + 0.2 * k)
            d.polygon([(x, top), (x + wide, top + tall * 0.34), (x + wide * 0.35, top + tall * 0.29), (x - wide * 0.35, top + tall * 0.29), (x - wide, top + tall * 0.34)], fill=color)
        d.rectangle([x - 2 * s, base - tall * 0.2, x + 2 * s, base], fill=color)
        x += half * rng.uniform(0.9, 1.9)


def stage():
    """Where the hero stands in the window: a shrine deck over the sea at dusk."""
    s = 2
    w, h = 400 * s, 560 * s
    sky = ["2b2347", "4a3158", "8a4a63", "cf7a5d", "efae74"]
    horizon = int(h * 0.60)
    a = np.zeros((h, w, 3))
    for y in range(horizon):
        t = (y / horizon) ** 1.15 * (len(sky) - 1)
        i = min(int(t), len(sky) - 2)
        a[y] = np.array(rgb(sky[i]), float) * (1 - (t - i)) + np.array(rgb(sky[i + 1]), float) * (t - i)
    im = Image.fromarray(a.astype(np.uint8)).convert("RGBA")
    cx, cy, r = int(w * 0.5), int(h * 0.30), int(w * 0.30)
    halo = Image.new("L", (w, h), 0)
    ImageDraw.Draw(halo).ellipse([cx - r * 1.35, cy - r * 1.35, cx + r * 1.35, cy + r * 1.35], fill=120)
    im.paste(rgb("ffd9a0") + (255,), (0, 0), halo.filter(ImageFilter.GaussianBlur(34 * s)))
    d = ImageDraw.Draw(im)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=rgb("fbe6bd"))
    d.ellipse([cx - r * 0.93, cy - r * 0.95, cx + r * 0.90, cy + r * 0.88], fill=rgb("fff1d2"))
    for y, x0, x1, tone in ((0.12, 0.02, 0.34, "6a4163"), (0.15, 0.10, 0.44, "7b4a68"), (0.24, 0.62, 1.0, "8f5268"), (0.265, 0.72, 0.94, "a7606b"), (0.41, 0.0, 0.27, "c8786a")):
        d.rounded_rectangle([x0 * w, y * h, x1 * w, y * h + 7 * s], 4 * s, fill=rgb(tone))
    # the sea, with the moon on it
    d.rectangle([0, horizon, w, h], fill=rgb("5b4668"))
    rng = np.random.default_rng(4)
    for i in range(46):
        y = horizon + 3 * s + int(rng.random() ** 1.6 * (h * 0.15))
        wide = rng.uniform(8, 46) * s
        x = cx + rng.normal(0, 46) * s
        d.line([x - wide / 2, y, x + wide / 2, y], fill=rgb("f3c391") if rng.random() < 0.7 else rgb("8a627c"), width=2 * s)
    # headlands and pines
    d.polygon([(0, horizon + 6 * s), (0, h * 0.50), (w * 0.10, h * 0.485), (w * 0.22, h * 0.54), (w * 0.33, horizon + 6 * s)], fill=rgb("493455"))
    d.polygon([(w, horizon + 6 * s), (w, h * 0.47), (w * 0.88, h * 0.49), (w * 0.76, h * 0.555), (w * 0.66, horizon + 6 * s)], fill=rgb("493455"))
    pines(d, w * 0.20, h * 0.545, rgb("3a2a49"), 8, 40, 74, s)
    side = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    pines(ImageDraw.Draw(side), w * 0.22, h * 0.545, rgb("3a2a49"), 9, 46, 84, s)
    im.alpha_composite(side.transpose(Image.FLIP_LEFT_RIGHT))
    d = ImageDraw.Draw(im)
    # a gate far out in the water
    gx, gy, k = w * 0.5, horizon + 8 * s, s * 1.15
    red = rgb("7d3340")
    for dx in (-44, 44):
        d.polygon([(gx + (dx - 5) * k, gy), (gx + (dx + 5) * k, gy), (gx + (dx * 0.94 + 4) * k, gy - 96 * k), (gx + (dx * 0.94 - 4) * k, gy - 96 * k)], fill=red)
    d.rectangle([gx - 52 * k, gy - 78 * k, gx + 52 * k, gy - 71 * k], fill=red)
    d.polygon([(gx - 68 * k, gy - 108 * k), (gx, gy - 101 * k), (gx + 68 * k, gy - 108 * k), (gx + 62 * k, gy - 94 * k), (gx, gy - 90 * k), (gx - 62 * k, gy - 94 * k)], fill=rgb("5d2636"))
    # the deck
    deck = int(h * 0.755)
    d.rectangle([0, deck, w, h], fill=rgb("4a3037"))
    van = (w * 0.5, h * 0.30)
    for i in range(-9, 10):
        x = w * 0.5 + i * w * 0.115
        xt = van[0] + (x - van[0]) * (deck - van[1]) / (h - van[1])
        x2 = x + w * 0.115
        xt2 = van[0] + (x2 - van[0]) * (deck - van[1]) / (h - van[1])
        d.polygon([(xt, deck), (xt2, deck), (x2, h), (x, h)], fill=rgb(["553840", "4b3139", "5a3c42"][i % 3]))
        d.line([xt, deck, x, h], fill=rgb("271a25"), width=2 * s)
    d.rectangle([0, deck - 7 * s, w, deck + 2 * s], fill=rgb("6d4746"))
    d.line([0, deck - 7 * s, w, deck - 7 * s], fill=rgb("d18f68"), width=2 * s)
    d.line([0, deck + 3 * s, w, deck + 3 * s], fill=rgb("1f1520"), width=2 * s)
    pool = Image.new("L", (w, h), 0)
    ImageDraw.Draw(pool).ellipse([w * 0.12, h * 0.79, w * 0.88, h * 0.98], fill=95)
    im.paste(rgb("f2a96b") + (255,), (0, 0), pool.filter(ImageFilter.GaussianBlur(22 * s)))
    # maple leaves, and darker edges
    d = ImageDraw.Draw(im)
    for i in range(16):
        x, y, z = rng.random() * w, rng.random() * h * 0.92, rng.uniform(4, 9) * s
        t = rng.random() * 6.28
        pts = [(x + np.cos(t + q) * z * m, y + np.sin(t + q) * z * m * 0.8) for q, m in ((0, 1), (1.2, 0.45), (2.4, 0.8), (3.6, 0.4), (4.9, 0.8))]
        d.polygon(pts, fill=rgb(["d9573f", "e8894a", "b8403d"][i % 3]))
    yy, xx = np.mgrid[0:h, 0:w]
    dark = np.clip(np.maximum(np.abs(xx / w - 0.5) * 2.0 - 0.55, np.abs(yy / h - 0.5) * 2 - 0.72) * 1.35, 0, 0.62)
    shade = Image.fromarray((dark * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(12 * s))
    im.paste(rgb("17121f") + (255,), (0, 0), shade)
    im.convert("RGB").resize((w // s, h // s), Image.LANCZOS).save(os.path.join(UI, "stage.png"), optimize=True)


if __name__ == "__main__":
    os.makedirs(UI, exist_ok=True)
    outfit("cos_dusk_outfit", "7a5487", "2f3558", "9a6a3c", "e0aa58")
    outfit("cos_shrine_keepers_coat", "f4efe4", "a5323a", "3a2f3d", "d9a24a")
    seams("seam_sword", "sword/sword_Image_0.png", 21, 60)
    seams("seam_pike", "pike/pike_pike.png", 22, 90)
    wood()
    banner()
    flap()
    slot()
    stage()
    for folder in (GEAR, UI):
        print({f: os.path.getsize(os.path.join(folder, f)) // 1024 for f in sorted(os.listdir(folder)) if f.endswith(".png")})
