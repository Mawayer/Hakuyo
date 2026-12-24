"""Makes Tier 3's cloth and boots from Tier 2's paint (pack 40b): the same drawing in Shrine-Iron's colours.

    python tools/gear_art/tier3_paint.py        then reimport in Godot

The Guardian turns navy with gold edges and keeps his red, the Duelist dark teal and gold, as on their icons in the
bag. Every pixel keeps its own light, so the brushwork stays. Needs numpy and Pillow.
"""
import os

import numpy as np
from PIL import Image

GEAR = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "gear")
NAVY, GOLD, TEAL = (58, 72, 112), (236, 178, 78), (30, 118, 126)


def run(pair):
    old, new, rules = pair
    im = np.asarray(Image.open(os.path.join(GEAR, old + ".png")).convert("RGBA")).astype(float)
    rgb, alpha = im[..., :3], im[..., 3:]
    high, low = rgb.max(2), rgb.min(2)
    span = np.maximum(high - low, 1e-6)
    r, g, b = np.moveaxis(rgb, 2, 0)
    hue = np.where(high == r, ((g - b) / span) % 6, np.where(high == g, (b - r) / span + 2, (r - g) / span + 4)) * 60
    rich, light = (high - low) / np.maximum(high, 1), high / 255
    out = rgb.copy()
    for pick, color, base in rules:
        share = pick(hue, rich, light)[..., None]
        want = np.clip(np.array(color, float) * (light / base)[..., None], 0, 255)
        out = out * (1 - share) + want * share
    Image.fromarray(np.concatenate([out, alpha], 2).round().astype("u1"), "RGBA").save(os.path.join(GEAR, new + ".png"), optimize=True)
    print(new)


def soft(x, a, b):
    return np.clip((x - a) / (b - a), 0, 1)


def between(a, b, least):
    """Hues from a to b degrees that are rich enough to be a colour."""
    return lambda h, s, v: soft(h, a - 4, a) * (1 - soft(h, b, b + 4)) * soft(s, least - 0.08, least)


PALE = lambda h, s, v: np.maximum(1 - soft(s, 0.38, 0.46), between(24, 60, 0.38)(h, s, v) * (1 - soft(s, 0.60, 0.66))) * soft(v, 0.30, 0.42)  # iron, silver, cream and tan edges
ORANGE, BLUE, RED = between(9, 33, 0.60), between(180, 235, 0.46), lambda h, s, v: np.maximum(soft(h, 338, 342), 1 - soft(h, 5, 9)) * soft(s, 0.5, 0.6)
GUARDIAN = [(PALE, GOLD, 0.80), (ORANGE, NAVY, 0.72)]
DUELIST = [(PALE, GOLD, 0.85), (RED, GOLD, 0.70), (BLUE, TEAL, 0.62)]

if __name__ == "__main__":
    for role, rules in (("guardian", GUARDIAN), ("duelist", DUELIST)):
        for part in ("armor", "boots"):
            run(("t2_%s_%s" % (role, part), "t3_%s_%s" % (role, part), rules))
