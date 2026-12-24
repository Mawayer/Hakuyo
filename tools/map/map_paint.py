"""Paints the island's map from Astra's photo of the island from above (pack 42), and the sheet of marks drawn on it.

    python tools/map/map_paint.py "<main folder>/Deliverables/astra"

Writes assets/ui/map/dusk_coast.png (north up; IslandMap has its scale) and assets/ui/map/marks.png (the compass
frame of pack 38 on the left, the marks in 128 px cells on the right, in IslandMap.MARKS' order). Needs numpy, Pillow.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ASTRA = Path(sys.argv[1])
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/map"
WIDE = 2048
DEEP, SHALLOW = np.array([26, 74, 92], np.float32), np.array([98, 172, 162], np.float32)
DARK, PAPER, GOLD, AMBER, ROSE, MUTED = "#17141d", "#fff2d5", "#edc083", "#ffb03a", "#ff7f66", "#d0bfad"


def load():
    return np.asarray(Image.open(ASTRA / "42-region1-map/qa/overhead.png").convert("RGB")).astype(np.float32)


def without_seams(a):
    """The photo shows a dark hairline where two tiles of ground meet: take it from its neighbours."""
    for _ in range(2):
        l = a.mean(2)
        d = np.zeros(l.shape[1])
        d[3:-3] = np.median(l[:, 3:-3] - (l[:, :-6] + l[:, 6:]) / 2, axis=0)
        bad = set(np.where(d < -1.2)[0].tolist())
        b = a.copy()
        for c in bad:
            lo, hi = c - 1, c + 1
            while lo in bad:
                lo -= 1
            while hi in bad:
                hi += 1
            if lo >= 1 and hi < a.shape[1] - 1:
                t = (c - lo) / (hi - lo)
                b[:, c] = a[:, lo] * (1 - t) + a[:, hi] * t
        a = b.transpose(1, 0, 2)
    return a


def box(a, r):
    """Mean over a square of 2r+1, by running sums."""
    p = np.pad(a, [(r + 1, r), (r + 1, r)] + [(0, 0)] * (a.ndim - 2), mode="edge").cumsum(0, dtype=np.float64).cumsum(1)
    n = 2 * r + 1
    return ((p[n:, n:] - p[:-n, n:] - p[n:, :-n] + p[:-n, :-n]) / (n * n)).astype(np.float32)


def brushed(a, r):
    """Kuwahara: each point takes the mean of the calmest of the four squares around it, which reads as brush strokes."""
    l = a.mean(2)
    mean, lum, sq = box(a, r), box(l, r), box(l * l, r)
    var = sq - lum * lum
    best, out = None, None
    for dy, dx in ((-r, -r), (-r, r), (r, -r), (r, r)):
        v, m = np.roll(var, (dy, dx), (0, 1)), np.roll(mean, (dy, dx), (0, 1))
        if best is None:
            best, out = v, m
        else:
            near = v < best
            best, out = np.where(near, v, best), np.where(near[..., None], m, out)
    return out


def painted(a):
    sea = (a[..., 2] > a[..., 0] + 26) & (a[..., 2] > 70)  # all water is bluer than it is red
    land = Image.fromarray(((~sea) * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(9)).filter(ImageFilter.MaxFilter(9))
    land = land.filter(ImageFilter.MedianFilter(7))  # without the foam's thin lines
    sea = np.asarray(land) < 128
    soft = np.asarray(land.filter(ImageFilter.GaussianBlur(1.6))).astype(np.float32) / 255
    near = sum(np.asarray(land.filter(ImageFilter.GaussianBlur(r))).astype(np.float32) / 255 * k for r, k in ((14, 0.5), (44, 0.9)))
    near = (np.clip(near * 1.5, 0, 1) ** 0.8)[..., None]
    a = np.where(sea[..., None], DEEP * (1 - near) + SHALLOW * near, a)  # the photo's shallows end in a straight line
    ink = np.clip(1 - np.abs(soft - 0.5) * 2.6, 0, 1)[..., None]  # a pen line along the shore
    out = brushed(brushed(a, 3), 2)
    grey = out.mean(2, keepdims=True)
    out = grey + (out - grey) * np.where(sea[..., None], 0.9, 1.06)
    out = out * (1 - 0.72 * ink) + np.array([34, 27, 40]) * 0.72 * ink
    rng = np.random.default_rng(42)
    h, w = a.shape[:2]
    grain = Image.fromarray(rng.normal(128, 40, (h // 2, w // 2)).clip(0, 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    wash = Image.fromarray(rng.normal(128, 60, (h // 90, w // 90)).clip(0, 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    paper = (np.asarray(grain).astype(np.float32) - 128) / 128 * 5 + (np.asarray(wash).astype(np.float32) - 128) / 128 * 7
    return (out + paper[..., None]).clip(0, 255).astype(np.uint8)


# ---------------------------------------------------------------- the marks
S = 4  # drawn four times as large, then made small
C = 128


def cell(draw_it, edge=7):
    """One mark: its shapes, with a dark edge around all of them."""
    big = Image.new("RGBA", (C * S, C * S))
    draw_it(ImageDraw.Draw(big))
    rim = big.getchannel("A").filter(ImageFilter.GaussianBlur(edge * S * 0.5)).point(lambda v: min(255, v * 9) if v > 14 else 0)
    under = Image.new("RGBA", big.size, DARK)
    under.putalpha(rim)
    return Image.alpha_composite(under, big).resize((C, C), Image.LANCZOS)


def pts(*p):
    return [(x * S, y * S) for x, y in p]


def oval(d, x, y, r, **k):
    d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], **k)


def arrow(d):
    d.polygon(pts((64, 16), (100, 104), (64, 84), (28, 104)), fill=PAPER)
    d.polygon(pts((64, 16), (64, 84), (28, 104)), fill="#e2cfae")


def dot(d):
    oval(d, 64, 64, 30, fill=ROSE)
    oval(d, 56, 55, 9, fill="#ffd0c0")


def lantern(paper, glow):
    def f(d):
        if glow:
            oval(d, 64, 62, 46, fill="#ffb03a70")
        d.polygon(pts((64, 12), (102, 44), (26, 44)), fill="#3f7568" if glow else "#5d6470")
        d.rectangle([42 * S, 44 * S, 86 * S, 78 * S], fill=paper)
        for x in (56, 72):
            d.rectangle([(x - 1.5) * S, 44 * S, (x + 1.5) * S, 78 * S], fill=DARK)
        d.rectangle([34 * S, 78 * S, 94 * S, 87 * S], fill="#9c8a8e" if glow else "#6c6874")
        d.polygon(pts((54, 87), (74, 87), (82, 114), (46, 114)), fill="#9c8a8e" if glow else "#6c6874")
    return f


def letter(ch, ink):
    def f(d):
        font = ImageFont.truetype(str(ROOT / "assets/ui/hud38/Bitter.ttf"), 116 * S)
        font.set_variation_by_axes([800])
        d.text((64 * S, 64 * S), ch, font=font, fill=ink, anchor="mm")
    return f


def goal(fill, side):
    def f(d):
        d.polygon(pts((64, 14), (106, 64), (64, 114), (22, 64)), fill=fill)
        d.polygon(pts((64, 14), (64, 114), (22, 64)), fill=side)
        d.polygon(pts((64, 46), (79, 64), (64, 82), (49, 64)), fill=DARK)
    return f


def ring(d):
    oval(d, 64, 64, 52, outline=GOLD, width=7 * S)


def pointer(d):
    d.polygon(pts((64, 24), (102, 92), (64, 78), (26, 92)), fill=GOLD)


def ripple(d):
    for r, w in ((16, 0), (34, 6), (52, 5)):
        oval(d, 64, 64, r, fill=GOLD) if w == 0 else oval(d, 64, 64, r, outline=GOLD, width=w * S)


def plain(d):
    d.rectangle([0, 0, C * S, C * S], fill="white")


MARKS = [arrow, dot, lantern("#ffc04d", True), lantern("#8f8a92", False), letter("!", AMBER), letter("?", GOLD),
         goal(GOLD, "#c98f4a"), goal(MUTED, "#9b8c80"), ring, pointer, ripple, plain]


def marks():
    sheet = Image.new("RGBA", (1024, 512))
    frame = Image.open(ASTRA / "38-hud/stage/hud38/art/compass.png").convert("RGBA")
    f = np.asarray(frame).astype(np.float32).copy()  # its glass comes out: the map lies under it
    y, x = np.mgrid[0:512, 0:512]
    glass = np.clip((f[..., 1] - f[..., 0] - 3) / 9, 0, 1) * np.clip(204 - np.hypot(x - 255.5, y - 255.5), 0, 1)
    f[..., 3] *= 1 - glass
    frame = Image.fromarray(f.astype(np.uint8))
    d = ImageDraw.Draw(frame)
    font = ImageFont.truetype(str(ROOT / "assets/ui/hud38/Bitter.ttf"), 48)
    font.set_variation_by_axes([790])
    d.text((256, 22), "N", font=font, fill=PAPER, anchor="mm", stroke_width=9, stroke_fill=DARK)
    sheet.paste(frame, (0, 0))
    for i, m in enumerate(MARKS):
        sheet.paste(cell(m, 0.01 if m is plain else 7), (512 + i % 4 * C, i // 4 * C))
    return sheet


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    art = Image.fromarray(painted(without_seams(load())))
    high = round(art.height * WIDE / art.width)
    art.resize((WIDE, high), Image.LANCZOS).save(OUT / "dusk_coast.png", optimize=True)
    marks().save(OUT / "marks.png", optimize=True)
    print(WIDE, high)
