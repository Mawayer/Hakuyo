"""Takes the armor paint off the hero's head (D212).

    python tools/hero_rebuild/new_head/clear_paint.py

The armor sheets (assets/gear) run a few pixels past the edge of the body, and the new head uses some of those pixels.
Clears every pixel that the head uses, plus two around it, and never one that the body uses. Safe to run again."""
import glob
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "gear_art"))
import glb

SIDE = 1024


def used(uv, faces):
    sheet = Image.new("L", (SIDE * 4, SIDE * 4))
    pen = ImageDraw.Draw(sheet)
    for t in uv[faces] * SIDE * 4:
        pen.polygon([tuple(p) for p in t], fill=255, outline=255)
    return np.asarray(sheet).reshape(SIDE, 4, SIDE, 4).max((1, 3)) > 0


def main():
    doc, blob = glb.load(os.path.join(ROOT, "assets", "characters", "hero", "hero.glb"))
    prim = doc["meshes"][0]["primitives"][0]
    get = lambda k: glb.accessor(doc, blob, prim["attributes"][k]).astype(float)
    v, uv, marks = get("POSITION"), get("TEXCOORD_0"), get("TEXCOORD_1")
    t = glb.accessor(doc, blob, prim["indices"]).reshape(-1, 3).astype(int)
    head = (marks[t].max((1, 2)) > 0.5) & (v[t][:, :, 1].mean(1) > 0.76)
    mine, body = used(uv, t[head]), used(uv, t[~head])
    print("pixels: head %d, body %d, both %d" % (mine.sum(), body.sum(), (mine & body).sum()))
    wide = np.asarray(Image.fromarray(mine.astype("u1") * 255).filter(ImageFilter.MaxFilter(5))) > 0
    clear = wide & ~body
    for path in sorted(glob.glob(os.path.join(ROOT, "assets", "gear", "*.png"))):
        sheet = np.asarray(Image.open(path).convert("RGBA")).copy()
        if sheet.shape[:2] != (SIDE, SIDE):
            continue
        gone = clear & (sheet[..., 3] > 0)
        if gone.any():
            sheet[gone] = 0
            Image.fromarray(sheet).save(path, optimize=True)
        left = (mine & (sheet[..., 3] > 0)).sum()
        print("%-28s cleared %4d, still on the head %d" % (os.path.basename(path), gone.sum(), left))


if __name__ == "__main__":
    main()
