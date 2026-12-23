"""Set up isolated stage/ copy of ChibiValley inside Deliverables/neon/40b-armor-t2/."""
from pathlib import Path
import shutil

BASE = Path(__file__).resolve().parents[1]
REPO = BASE.parents[2]
STAGE = BASE / "stage"
QA = BASE / "qa"
ITEMS = BASE / "items"
LOOKS = BASE / "looks"
PREVIEW = BASE / "preview"

for d in (STAGE, QA, ITEMS, LOOKS, PREVIEW):
    d.mkdir(parents=True, exist_ok=True)

# 1. Copy runtime folders from the live project (never touching live project!)
COPY_DIRS = ["assets", "config", "polish", "scenes", "scripts", "shaders", "tools"]
COPY_FILES = ["project.godot", "icon.svg", "icon.svg.import"]
SKIP_PARTS = {"_rejected", "_scratch", "__pycache__", ".godot"}

copied = 0
for fname in COPY_FILES:
    src = REPO / fname
    if src.is_file():
        dst = STAGE / fname
        shutil.copy2(src, dst)
        copied += 1

for dname in COPY_DIRS:
    src_dir = REPO / dname
    if not src_dir.is_dir():
        continue
    for p in src_dir.rglob("*"):
        if not p.is_file():
            continue
        rel = p.relative_to(REPO)
        if any(part in SKIP_PARTS for part in rel.parts):
            continue
        dst = STAGE / rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(p, dst)
        copied += 1

# Copy pre-existing .godot/imported cache if helpful? No - let isolated Godot import cleanly!
# 2. Copy Pack 39 weapons (T1, T2, Rare) into stage/kit/weapons/ for true tier-matched previews & stress tests
p39_models = REPO / "Deliverables/astra/39-weapon-set/models"
kit_wpn = STAGE / "kit/weapons"
kit_wpn.mkdir(parents=True, exist_ok=True)
for stem in [
    "p1_driftwood", "k1_driftwood", "s1_driftwood", "s1_driftwood_dual",
    "p2_dawnbell", "k2_dawnbell", "s2_first_light", "s2_first_light_dual",
    "p3_tidecrest", "s3_frostleaf", "s3_frostleaf_dual",
]:
    src = p39_models / f"{stem}.glb"
    if src.is_file():
        shutil.copy2(src, kit_wpn / src.name)
    else:
        print("WARN missing Pack 39 weapon:", src)

# 3. Copy Pack 40a T1 textures + pads into stage/kit/t1/ and stage/assets/props/ so unified swap tests T1+T2+Rare
p40a_items = REPO / "Deliverables/astra/40a-armor-t1/items"
kit_t1 = STAGE / "kit/t1"
kit_t1.mkdir(parents=True, exist_ok=True)
for fname in ["guardian_armor.png", "guardian_boots.png", "duelist_armor.png", "duelist_boots.png"]:
    shutil.copy2(p40a_items / fname, kit_t1 / fname)
for stem in ["guard_pad_l", "guard_pad_r"]:
    dst_dir = STAGE / "assets/props" / stem
    dst_dir.mkdir(parents=True, exist_ok=True)
    shutil.copy2(p40a_items / f"{stem}.glb", dst_dir / f"{stem}.glb")

# 4. Copy precomputed UV map & pose cloud from 40a/qa (verified byte-identical hero.glb)
p40a_qa = REPO / "Deliverables/astra/40a-armor-t1/qa"
for fname in ["map.npy", "ortho.npy", "poses.bin", "poses.json", "cloud1.npz", "cloud-1.npz", "base.png"]:
    src = p40a_qa / fname
    if src.is_file():
        shutil.copy2(src, QA / fname)

print(f"Stage ready: {copied} live files copied + Pack 39 weapons + Pack 40a T1 baseline + UV/pose maps.")
