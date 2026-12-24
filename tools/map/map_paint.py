"""Paints the sheet of marks drawn on the island's map. The map itself is painted by tools/coast/island/chart.py.

    python tools/map/map_paint.py "<main folder>/Deliverables/astra"

Writes assets/ui/map/marks.png (the compass frame of pack 38 on the left, the marks in 128 px cells on the right, in IslandMap.MARKS' order). Needs numpy, Pillow.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ASTRA = Path(sys.argv[1])
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/map"
DARK, PAPER, GOLD, AMBER, ROSE, MUTED = "#17141d", "#fff2d5", "#edc083", "#ffb03a", "#ff7f66", "#d0bfad"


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
    marks().save(OUT / "marks.png", optimize=True)
