"""Compares the shapes tools/perf/silhouettes.gd drew, and lays them out: python tools/perf/silhouettes.py <folder> [<sheet.jpg>]

For each pair of kinds, same camera, side and pose: how much of the two shapes together only one of them fills
(0 % = the same outline). Whether somebody new can name them is for a person to say: quiz.jpg is shuffled and
numbered, quiz_key.txt has the answers.
"""
import glob
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

KINDS = ["cultist", "caster", "summoner"]
folder = sys.argv[1]
shots = {}
for f in glob.glob(os.path.join(folder, "*_*_*_*.png")):
    kind, cam, turn, pose = os.path.basename(f)[:-4].split("_")
    shots[kind, cam, int(turn), pose] = np.asarray(Image.open(f).convert("L").resize((200, 230), Image.LANCZOS)) < 128


def apart(a, b):
    """The least difference with one shape slid a little sideways over the other: %."""
    return min(100.0 * (np.roll(a, s, 1) ^ b).sum() / max((np.roll(a, s, 1) | b).sum(), 1) for s in range(-12, 13, 3))


for cam in ("iso", "tera"):
    for a, b in (("cultist", "caster"), ("cultist", "summoner"), ("caster", "summoner")):
        d = [apart(shots[k], shots[(b,) + k[1:]]) for k in shots if k[0] == a and k[1] == cam]
        print("%-4s %-8s %-8s differ by %.0f %% of their shape on average, %.0f %% at the least" % (cam, a, b, np.mean(d), min(d)))


def tile(k, size=(150, 172)):
    return Image.fromarray(np.where(shots[k], 0, 255).astype(np.uint8)).resize(size, Image.LANCZOS)


order = sorted(shots, key=lambda k: (k[1], k[3], KINDS.index(k[0]), k[2]))
turns = sorted({k[2] for k in order})
sheet = Image.new("L", (150 * len(turns) * 2, 190 * 6), 255)
draw = ImageDraw.Draw(sheet)
for k in order:
    x = 150 * (turns.index(k[2]) + len(turns) * (k[3] == "windup"))
    y = 190 * (KINDS.index(k[0]) + 3 * (k[1] == "tera"))
    sheet.paste(tile(k), (x, y))
    draw.text((x + 6, y + 174), "%s, %s, %s" % (k[0], k[1], k[3]), fill=90)
sheet.save(sys.argv[2] if len(sys.argv) > 2 else os.path.join(folder, "sheet.jpg"), quality=88)

pick = random.Random(5).sample(order, 20)
quiz = Image.new("L", (150 * 5, 190 * 4), 255)
draw = ImageDraw.Draw(quiz)
for i, k in enumerate(pick):
    at = (150 * (i % 5), 190 * (i // 5))
    quiz.paste(tile(k), at)
    draw.text((at[0] + 6, at[1] + 4), str(i + 1), fill=0)
quiz.save(os.path.join(folder, "quiz.jpg"), quality=88)
open(os.path.join(folder, "quiz_key.txt"), "w").write("\n".join("%d %s (%s)" % (i + 1, k[0], k[1]) for i, k in enumerate(pick)) + "\n")
