"""Rebuilds the hero (pack 45, Direction A) from the approved sculpt: mesh, weights, texture, armor paint.

    python tools/hero_rebuild/build.py <work folder> --old-head          everything, 5 to 10 minutes
    python tools/hero_rebuild/build.py <work folder> paint --old-head    only the texture and the armor, after changing a colour

IT WRITES THE OLD HEAD INTO THE GAME. The hero in the game is this script's output, then tails.py (D211), then
new_head/ (D212, with the steps its build.py lists after it). Run them all in that order, or he goes back to the head
before D212, his scarf sinks into his back, and the armor sheets paint over his head again. Without --old-head it stops.

Needs numpy, scipy, Pillow and numba; no Godot, no Blender, no credits. Let Godot import afterwards.
Steps: skel, labels (what each sculpt face is) -> body (new ring topology for clothes and limbs), head (the sculpt's
own head, cleaned and relaxed) -> asm (UVs, normals, weights from the old hero) -> maps, ao, prep (per-texel body
position) -> paint (four parts), join -> glbout (into hero.glb, every node and clip byte for byte) -> mark (which
vertices are skin and hair, for the shader) -> gear (packs 40a and 40b painted again in body millimetres). Looks
that are recolours come from tools/gear_art/make_textures.py.
"""
import os
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
SCULPT = os.path.join(ROOT, "Deliverables", "neon", "45-hero-reimagine", "model", "hero_reimagine_test.glb")
OLD = "2123b6c:assets/characters/hero/hero.glb"  # the hero before the rebuild: skeleton, clips and weights
ARMOR_T1 = "Deliverables/astra/40a-armor-t1/source/paint.py"
ARMOR_T2 = "Deliverables/neon/40b-armor-t2/source/paint_40b.py"


def run(work, *steps):
    """Runs the steps side by side and stops if one fails."""
    jobs = [subprocess.Popen([sys.executable, "-B", os.path.join(HERE, s[0] + ".py"), *s[1:]], cwd=work) for s in steps]
    if any([j.wait() for j in jobs]):
        sys.exit("failed: %s" % (steps,))


def main():
    if "--old-head" not in sys.argv:
        sys.exit("Stopped, nothing written. This puts the head from before D212 into the game. To rebuild the body, add "
                 "--old-head, then run tails.py and new_head/build.py with the steps listed in it.")
    work = os.path.abspath(sys.argv[1])
    os.makedirs(os.path.join(work, "r"), exist_ok=True)
    if "paint" not in sys.argv[2:]:
        shutil.copyfile(SCULPT, os.path.join(work, "guide.glb"))
        with open(os.path.join(work, "old.glb"), "wb") as f:
            f.write(subprocess.check_output(["git", "-C", ROOT, "show", OLD]))
        run(work, ("skel",), ("labels",))
        run(work, ("body",), ("head",))
        run(work, ("asm",))
        shadow = os.path.join(work, "hs.npy")
        if os.path.exists(shadow):
            os.remove(shadow)
        run(work, ("maps",), ("ao",))
        run(work, ("prep",))
    for pair in ("ab", "cd"):  # two at a time: each needs about 0.7 GB
        run(work, *[("paint", part) for part in pair])
    run(work, ("join",))
    paths = []
    for p in (ARMOR_T1, ARMOR_T2):  # retired from the tree once applied; git keeps them
        q = os.path.join(work, os.path.basename(p))
        with open(q, "wb") as f:
            f.write(subprocess.check_output(["git", "-C", ROOT, "show", "d3d3cd2:" + p]))
        paths.append(q)
    gear = os.path.join(ROOT, "assets", "gear")
    run(work, ("glbout", os.path.join(work, "old.glb"), ROOT))
    run(work, ("mark",))
    run(work, ("gear", *paths, gear, "a"), ("gear", *paths, gear, "b"))


if __name__ == "__main__":
    main()
