# Repaints the hero's outfit (Phase 1 task 8, Path A of the playtest-fixes spec, item 6):
# ivory surcoat with indigo collar / cuffs / hem, indigo trousers, tan boots, a tan belt and a
# cross-strap from the left shoulder to the right hip with a brass clasp and buckle, and a
# brighter crimson scarf. Hair, face and skin stay as they are. The regions come from the
# per-texel rest-pose position / bone maps that bake_maps.py writes; the original painted
# shading (luminance) is kept and re-tinted.
#
#   python repaint.py <maps_dir> <original.png> <out.png> [regions_preview.png]
#
# <original.png> is the Meshy texture from before the repaint:
#   git show b455a87:assets/characters/hero/hero_Material_0_baseColor.png > original.png
# install.py then puts <out.png> into the hero. Needs numpy and Pillow.
import numpy as np, json, sys
from PIL import Image

maps, src, dst = sys.argv[1], sys.argv[2], sys.argv[3]
regions_out = sys.argv[4] if len(sys.argv) > 4 else None

img = np.asarray(Image.open(src).convert("RGB")).astype(np.float32) / 255
pos = np.load(maps + "/pos.npy"); bone = np.load(maps + "/bone.npy")
info = json.load(open(maps + "/info.json"))
names = info["bones"]
heads = info["bone_heads"]
valid = ~np.isnan(pos[..., 0])
P = np.nan_to_num(pos)
x, y, z = P[..., 0], P[..., 1], P[..., 2]


def hexc(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255


def srgb2lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def lin2srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def smooth(e0, e1, v):
    t = np.clip((v - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


IVORY = hexc("#DDD4C4")
INDIGO = hexc("#2E3D59")
TAN = hexc("#7C5436")
SOLE = hexc("#3A271A")
BRASS = hexc("#C89F46")
CRIMSON = hexc("#C8322A")

mx = img.max(-1); mn = img.min(-1)
sat = (mx - mn) / np.maximum(mx, 1e-4)
r, g, b = img[..., 0], img[..., 1], img[..., 2]
lin = srgb2lin(img)
L = lin @ np.array([0.2126, 0.7152, 0.0722], np.float32)

bid = lambda *ns: np.isin(bone, [names.index(n) for n in ns])
head = bid("neck", "Head", "head_end", "headfront")
arm = bid("LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand")
red = (z < 0.82) & valid & (r > 0.2) & (r > g * 1.5) & (r > b * 1.4) & (sat > 0.4) & ~((mx < 0.2) & (z < 0.06))
sole_px = valid & (z < 0.06) & (mx < 0.2) & (sat > 0.45)  # very dark brown soles
skin = (mx > 0.55) & (sat > 0.12) & (r >= g) & (g >= b)
cloth = valid & ~head & ~red & ~skin
cloth &= z < 0.72

# ---------------------------------------------------------------- regions (soft weights)
# metres, rest pose, Blender axes: z up, front = -y, the hero's left = +x
legs = z < 0.298  # below the tunic's hem
boots = z < 0.113
trousers = legs & ~boots
tunic = cloth & ~legs

# sleeve cuff: the open end of each flared sleeve, measured along the arm
def along_arm(side):
    a = np.array(heads[side + "Arm"]); h = np.array(heads[side + "Hand"])
    d = (h - a) / np.linalg.norm(h - a)
    return (P - a) @ d
t_l = along_arm("Left"); t_r = along_arm("Right")
t_arm = np.where(x >= 0, t_l, t_r)
tmax = {s: np.percentile(t_arm[tunic & arm & (np.sign(x) == s)], 99.5) for s in (1, -1)}
tm = np.where(x >= 0, tmax[1], tmax[-1])
cuff = smooth(tm - 0.036, tm - 0.030, t_arm) * arm

# collar: the tunic's top edge (the wide neckline under the scarf)
ang = np.arctan2(y, x)
abin = np.clip(((ang + np.pi) / (2 * np.pi) * 72).astype(int), 0, 71)
topz = np.zeros(72)
tor = tunic & ~arm
for k in range(72):
    m = tor & (abin == k)
    topz[k] = np.percentile(z[m], 99.5) if m.sum() > 20 else 0.7
topz = (np.roll(topz, 1) + topz + np.roll(topz, -1)) / 3
collar = smooth(topz[abin] - 0.022, topz[abin] - 0.017, z) * (~arm)

# hem trim along the tunic's bottom edge
az = np.arctan2(y + 0.005, x)
hbin = np.clip(((az + np.pi) / (2 * np.pi) * 90).astype(int), 0, 89)
botz = np.zeros(90)
for k in range(90):
    m = tor & (hbin == k) & (z < 0.45)
    botz[k] = np.percentile(z[m], 0.5) if m.sum() > 20 else 0.30
hem = (1 - smooth(botz[hbin] + 0.018, botz[hbin] + 0.024, z)) * (~arm)

# belt: band round the waist, torso only (not the sleeves)
belt = smooth(0.418, 0.423, z) * (1 - smooth(0.451, 0.456, z)) * (~arm) * (1 - smooth(0.158, 0.166, np.abs(x)))
# brass clasp at the front of the belt
clasp = (1 - smooth(0.019, 0.023, np.abs(x))) * smooth(0.421, 0.425, z) * (1 - smooth(0.448, 0.452, z)) \
    * (y < -0.05) * (~arm)

# cross-strap: hero's left shoulder (+x) to right hip (-x), same line front and back
p0 = np.array([0.115, 0.70]); p1 = np.array([-0.135, 0.43])
dvec = (p1 - p0) / np.linalg.norm(p1 - p0)
nvec = np.array([-dvec[1], dvec[0]])
sd = (x - p0[0]) * nvec[0] + (z - p0[1]) * nvec[1]
strap = (1 - smooth(0.0155, 0.0195, np.abs(sd))) * (z > 0.43) * (~arm) * (1 - smooth(0.118, 0.126, np.abs(x)))
# strap buckle (brass) on the front, over the chest
bk = np.array([0.03, 0.585])
bpos = (x - bk[0]) * dvec[0] + (z - bk[1]) * dvec[1]
buckle = (1 - smooth(0.012, 0.016, np.abs(bpos))) * (1 - smooth(0.0135, 0.0175, np.abs(sd))) * (y < -0.04) * (~arm)

# ---------------------------------------------------------------- re-tint keeping shading
def tint(mask, color, spread=0.55, lo=0.72, hi=1.22):
    ref = np.median(L[mask & valid & (L > 0.01)]) if (mask & valid).sum() else 0.05
    ratio = L / max(ref, 1e-4)
    ratio = 1 + (ratio - 1) * spread
    ratio = np.clip(ratio, lo, hi)
    return lin2srgb(srgb2lin(color)[None, None, :] * ratio[..., None])

out = img.copy()

def put(mask_w, layer):
    global out
    w = np.clip(mask_w, 0, 1)[..., None].astype(np.float32)
    out = out * (1 - w) + layer * w

base_cloth = tunic | trousers | (cloth & boots)
put(tunic, tint(tunic, IVORY))
put(trousers & cloth, tint(trousers & cloth, INDIGO))
put(cloth & boots & ~sole_px, tint(cloth & boots & ~sole_px, TAN))
put(cloth & boots & sole_px, tint(cloth & boots & sole_px, SOLE))
tun = tunic.astype(np.float32)
put(tun * np.maximum(np.maximum(collar, hem), cuff), tint(tunic, INDIGO))
leather = tint(tunic, TAN, spread=0.35)
put(tun * np.maximum(belt, strap), leather)
brass = tint(tunic, BRASS, spread=0.3)
put(tun * np.maximum(clasp, buckle), brass)
# scarf: richer vermilion-crimson
put(red, tint(red, CRIMSON, spread=0.8, lo=0.6, hi=1.35))

# ---------------------------------------------------------------- pad repainted islands into the gutter
changed = (np.abs(out - img).sum(-1) > 1e-3) | base_cloth | red
fill = out.copy(); have = valid.copy(); src_changed = changed & valid
for _ in range(10):
    acc = np.zeros_like(fill); cnt = np.zeros(fill.shape[:2], np.float32); ch = np.zeros(fill.shape[:2], np.float32)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
        hv = np.roll(np.roll(have, dy, 0), dx, 1)
        acc += np.roll(np.roll(fill, dy, 0), dx, 1) * hv[..., None]
        cnt += hv
        ch += np.roll(np.roll(src_changed, dy, 0), dx, 1) & hv
    new = ~have & (cnt > 0)
    fill[new] = acc[new] / cnt[new][:, None]
    src_changed = src_changed | (new & (ch > cnt / 2))
    have = have | new
gutter = ~valid & src_changed
out[gutter] = fill[gutter]

Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)).save(dst)
# region preview
prev = img * 0.3
for m, c in ((tunic, IVORY), (trousers & cloth, INDIGO), (cloth & boots, TAN)):
    prev[m] = c
for w, c in ((collar * tun, [0, 0, 1]), (hem * tun, [0, 1, 1]), (cuff * tun, [1, 0, 1]), (belt * tun, [1, 0.5, 0]),
             (strap * tun, [0, 1, 0]), (clasp * tun, [1, 1, 0]), (buckle * tun, [1, 1, 0])):
    prev = prev * (1 - w[..., None]) + np.array(c) * w[..., None]
if regions_out:
    Image.fromarray((np.clip(prev, 0, 1) * 255).astype(np.uint8)).save(regions_out)
print("cloth", cloth.sum(), "tunic", tunic.sum(), "trousers", (trousers & cloth).sum(), "boots", (cloth & boots).sum(),
      "red", red.sum(), "gutter filled", gutter.sum(), "tmax", tmax)
