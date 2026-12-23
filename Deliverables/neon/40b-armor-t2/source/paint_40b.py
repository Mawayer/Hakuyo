"""Author Layer-A 1024x1024 RGBA body & boot textures for Pack 40b (T2 Cedar + Boss 1 Rare).

Uses the exact same UV-to-3D mask boundaries (armor / boots / scarf / skin) as Pack 40a
so T1, T2, and Rare pieces mix-and-match pixel-cleanly with zero overlap or gap.
"""
from hero_ref import BASE, BASE_IMG
import numpy as np
from PIL import Image, ImageColor

M = np.load(BASE / "qa/map.npy")
OK = M[:, :, 0] > 0
V = M[OK]
X, Y, Z = V[:, 1:4].T * 1000.0
R, G, B = BASE_IMG[OK].T.astype("f")
AX = np.abs(X)
FRONT = Z > 0
WT = V[:, 4:]
ARM = WT[:, [13, 14, 15, 21, 22, 23]].sum(1) > 0.49

# Exact 40a boot boundary (guaranteed 100% mix-and-match with 40a), refined scarf mask
# so only true crimson scarf pixels are excluded and no stray brown strap/ivory collar peeks out
SCARF = (
    ((R > G * 1.65) & (G < 108) & (R > B * 1.60) & (Y > 460) & (AX < 153) & (R > 115))
    | ((R > G * 1.55) & (G < 115) & (R > B * 1.55) & (Y > 650))
)
SKIN = (R > B * 1.18) & (R > 174) & (G > 111) & (B > 94) & (AX > 188) & (Y < 485)
BOOTS = (Y < 112) | ((Y < 122) & (R > B))
ARMOR = (
    ~BOOTS
    & (Y < 708)
    & ~SCARF
    & ~SKIN
    & ~((AX > 182) & (Y < 428) & (R > B))
    & ~((Y < 455) & (AX > 227) & (R > G * 1.11) & (B > 68))
)
BODY = ARMOR & ~ARM & (Y > 321)
LEG = ARMOR & (Y <= 321)
SLEEVE = ARM & ARMOR

# Original sculpted fold shading preserved from hero_Material_0_baseColor.png
SHADE = np.where(B > R, B / 84.0, np.where(B < 123, R / 128.0, G / 230.0)).clip(0.71, 1.09)
SHADE = np.where((G > 80) & (B < 146) & (R > G * 1.21), 1.0, SHADE)

# Sleeve axis parameter t (0 at shoulder -> ~265 at wrist), cylindrical angles
TSL = (685.0 - Y) * 0.88 + (AX - 120.0) * 0.475
PHI = np.arctan2(AX, np.abs(Z))
USIGN = X * np.sign(np.where(Z == 0, 1.0, Z))
THETA = np.arctan2(X, Z)


def C(hex_str: str) -> np.ndarray:
    return np.array(ImageColor.getrgb("#" + hex_str), dtype=np.float64)


def make_canvas() -> np.ndarray:
    return np.zeros((len(AX), 3), dtype=np.float64)


def fill(out: np.ndarray, sel: np.ndarray, hex_str: str) -> None:
    out[sel] = C(hex_str)


def mix_fill(out: np.ndarray, sel: np.ndarray, c0: str, c1: str, t: np.ndarray) -> None:
    tt = np.clip(t[sel], 0.0, 1.0)[:, None]
    out[sel] = C(c0) * (1.0 - tt) + C(c1) * tt


def line(out: np.ndarray, sel: np.ndarray, dist: np.ndarray, rows: list[tuple[float, str]]) -> None:
    for rad, col in rows:
        out[sel & (np.abs(dist) < rad)] = C(col)


def stud(out: np.ndarray, sel: np.ndarray, u: np.ndarray, v: np.ndarray, r: float = 5.0,
         ink: str = "2c1b1a", base_c: str = "9a6e3b", hi_c: str = "f2d28c") -> None:
    d = np.hypot(u, v)
    out[sel & (d < r + 1.8)] = C(ink)
    out[sel & (d < r)] = C(base_c)
    out[sel & (d < r - 0.9) & (v > -0.6)] = C(hi_c)


def diamond_medallion(out: np.ndarray, sel: np.ndarray, u: np.ndarray, v: np.ndarray,
                      sx: float, sy: float, ink: str, rim: str, rim_hi: str, core: str, core_hi: str) -> None:
    d = np.abs(u) / sx + np.abs(v) / sy
    out[sel & (d < 1.18)] = C(ink)
    out[sel & (d < 1.00)] = C(rim)
    out[sel & (d < 0.92) & (v > -0.1 * sy)] = C(rim_hi)
    out[sel & (d < 0.66)] = C(ink)
    out[sel & (d < 0.56)] = C(core)
    out[sel & (d < 0.44) & ((u < 0.08 * sx) & (v > -0.05 * sy))] = C(core_hi)


def wave_scallop(u: np.ndarray, v: np.ndarray, period: float, amp: float) -> np.ndarray:
    """Seigaiha-like smooth scalloped wave boundary along u."""
    phase = ((u + period * 0.5) % period) - period * 0.5
    arch = np.sqrt(np.maximum(0.0, (period * 0.52) ** 2 - phase ** 2))
    return v - (arch / (period * 0.52)) * amp


def save_layer(rgb: np.ndarray, mask: np.ndarray, out_name: str, items_dir) -> np.ndarray:
    data = np.zeros((1024, 1024, 4), dtype=np.uint8)
    data[OK] = np.c_[rgb, mask.astype(np.uint8) * 255]
    data[data[:, :, 3] == 0] = 0
    # 5 px bleed outward into unused UV atlas margin only
    for _ in range(5):
        free = (~OK) & (data[:, :, 3] == 0)
        for axis, dr in ((1, 1), (1, -1), (0, -1), (0, 1)):
            src = np.roll(data, dr, axis)
            take = free & (src[:, :, 3] > 0)
            data[take] = src[take]
            free[take] = False
    Image.fromarray(data).save(items_dir / f"{out_name}.png")
    return data


def render_ortho(armor_patch: np.ndarray, boots_patch: np.ndarray | None, tag: str) -> None:
    tex = BASE_IMG.copy()
    for patch in (armor_patch, boots_patch):
        if patch is None:
            continue
        sel = patch[:, :, 3] > 0
        tex[sel] = patch[:, :, :3][sel]
    ortho = np.load(BASE / "qa/ortho.npy")
    o = tex[tuple((ortho[:, :, [2, 1]] * 1024).astype(int).clip(0, 1023).transpose(2, 0, 1))]
    o[ortho[:, :, 0] == 0] = [34, 42, 54]
    Image.fromarray(o).save(BASE / "qa" / f"{tag}_ortho.png")
    Image.fromarray(tex).save(BASE / "qa" / f"{tag}_full.png")


# =====================================================================
# 1. GUARDIAN T2 — CEDAR BASTION (Armor + Boots)
# =====================================================================
def paint_t2_guardian() -> tuple[np.ndarray, np.ndarray]:
    out = make_canvas()
    ink = "2b1919"
    ox_dk = "4b191f"
    ox = "74272d"
    ox_hi = "93353b"
    cedar_dk = "73341b"
    cedar = "a44c26"
    cedar_hi = "cf6d3a"
    bronze_dk = "8d6232"
    bronze = "c5934c"
    bronze_hi = "efd08a"
    steel_dk = "62707e"
    steel = "95a4b2"
    steel_hi = "cfdbe5"
    slate = "252c3b"
    cream = "ead8b4"

    # Base cloth & breeches
    fill(out, ARMOR, ox)
    fill(out, LEG, slate)

    # Breeches: oxblood side stripes + reinforced bronze-rimmed steel knee cops
    ln = AX - 98.0
    line(out, LEG & (np.abs(Z) < 28), AX - 134, [(12, ink), (8, ox), (4, bronze)])
    line(out, LEG, Y - 220, [(17, ink), (13, cedar_dk), (9, cedar), (4, bronze)])
    knee = np.maximum.reduce([np.abs(ln) * 0.84 - 40, np.abs(Y - 222) - 40, (np.abs(ln) + np.abs(Y - 218) - 60) * 0.72])
    knee = np.maximum(knee, 0.76 * np.abs(ln) - 0.58 * (Y - 183) - 10)
    for k, col in [(5, ink), (1, bronze), (-3, bronze_hi), (-6, ink), (-9, steel_dk), (-14, steel)]:
        fill(out, LEG & FRONT & (knee < k), col)
    fill(out, LEG & FRONT & (knee < -14) & (np.abs(ln) < 5), steel_hi)
    stud(out, LEG & FRONT, np.abs(ln) - 24, Y - 236, 4.2, ink, bronze_dk, bronze_hi)

    # T2 Guardian Boots — Cedar & Brushed Steel Greaves
    fill(out, BOOTS, cedar_dk)
    foot = AX - 113.0 + 0.19 * (Y - 60.0)
    # Oxblood collar cuff at top of boot
    line(out, BOOTS, Y - 104, [(16, ink), (12, ox_dk), (8, ox_hi), (3, bronze)])
    # Layered front steel-and-bronze shin plate
    fill(out, BOOTS & (Z > 6) & (np.abs(foot) < 38) & (Y > 28), ink)
    fill(out, BOOTS & (Z > 8) & (np.abs(foot) < 33) & (Y > 30), bronze)
    fill(out, BOOTS & (Z > 9) & (np.abs(foot) < 27) & (Y > 32), cedar)
    fill(out, BOOTS & (Z > 11) & (np.abs(foot) < 19) & (Y > 34), steel_dk)
    fill(out, BOOTS & (Z > 12) & (np.abs(foot) < 13) & (Y > 35), steel)
    fill(out, BOOTS & (Z > 15) & (np.abs(foot) < 5) & (Y > 36), steel_hi)
    # Bronze ankle buckle strap
    line(out, BOOTS, Y - 52 + 0.10 * foot, [(10, ink), (6, cedar_hi), (2.5, bronze_hi)])
    stud(out, BOOTS & (Z > 16), foot - 14, Y - 52, 4.5, ink, bronze_dk, bronze_hi)
    # Reinforced steel toe cap (front) + brushed-steel heel counter (back, reads in OTS!)
    fill(out, BOOTS & (Z > 56), ink)
    fill(out, BOOTS & (Z > 61), bronze)
    fill(out, BOOTS & (Z > 67), steel_dk)
    fill(out, BOOTS & (Z > 73) & (Y > 24), steel)
    fill(out, BOOTS & (Z > 79) & (Y > 30), steel_hi)
    fill(out, BOOTS & (Z < -12) & (Y < 48), ink)
    fill(out, BOOTS & (Z < -16) & (Y < 44), steel_dk)
    fill(out, BOOTS & (Z < -22) & (Y < 40) & (Y > 18), steel)
    line(out, BOOTS & (Z < -10), Y - 46, [(5.5, ink), (2.5, bronze_hi)])
    fill(out, BOOTS & (Y < 16), ink)
    fill(out, BOOTS & (Y < 8), "1c1619")

    # Sleeves: deep oxblood cloth + 2 clean broad lacquered-cedar upper plates + brushed steel/bronze vambrace
    fill(out, SLEEVE, ox)
    fill(out, SLEEVE & (TSL > 60) & (TSL < 120), ink)
    mix_fill(out, SLEEVE & (TSL > 66) & (TSL < 114), cedar_dk, cedar_hi, (114.0 - TSL) / 48.0)
    line(out, SLEEVE, TSL - 90, [(5, ink), (2.2, bronze)])
    line(out, SLEEVE, TSL - 116, [(5.5, ink), (2.5, bronze_hi)])
    # Steel & bronze forearm vambrace
    fill(out, SLEEVE & (TSL > 148), ink)
    fill(out, SLEEVE & (TSL > 155), steel_dk)
    fill(out, SLEEVE & (TSL > 160) & (np.abs(Z) > 18), steel)
    fill(out, SLEEVE & (TSL > 164) & (np.abs(Z) > 34), steel_hi)
    line(out, SLEEVE, TSL - 155, [(6, ink), (3, bronze_hi)])
    line(out, SLEEVE, TSL - 200, [(10, ink), (6, cedar), (2.5, bronze)])
    stud(out, SLEEVE & (np.abs(Z) > 26), AX - 220, TSL - 200, 4.5, ink, bronze_dk, bronze_hi)
    line(out, SLEEVE, TSL - 242, [(15, ink), (11, ox_dk), (7, bronze), (3, bronze_hi)])
    fill(out, SLEEVE & (TSL > 256), ink)

    # Torso: Lacquered Cedar Bastion Cuirass (Front + Back)
    fill(out, BODY, ox_dk)
    # Sculpted overlapping cedar lamellar lames with lacquer sheen
    level = Y - 0.34 * np.minimum(AX, 108.0)
    bands = [(422, cedar_dk, cedar), (464, cedar, cedar_hi), (508, cedar, cedar_hi), (552, cedar_dk, cedar), (596, ox_dk, ox)]
    for by, c_lo, c_hi in bands:
        band_sel = BODY & (level > by) & (level <= by + 46)
        mix_fill(out, band_sel, c_lo, c_hi, (level - by) / 46.0)
        line(out, BODY, level - by, [(5.5, ink), (2.4, bronze), (1.0, bronze_hi)])
        stud(out, BODY, AX - 84, level - by - 16, 4.5, ink, bronze_dk, bronze_hi)

    # Center-front brushed-steel & cedar breastplate V-plastron with curved collar arch
    collar_top = 626.0 - 0.0022 * (X ** 2)
    v_chest = BODY & FRONT & (Y > 454) & (Y < collar_top + 6) & (AX < 68 + (Y - 454) * 0.22)
    fill(out, v_chest, ink)
    v_in = BODY & FRONT & (Y > 460) & (Y < collar_top) & (AX < 61 + (Y - 460) * 0.20)
    mix_fill(out, v_in, cedar_dk, cedar_hi, (Y - 460.0) / 160.0)
    # Curved bronze collar trim + bronze V-chevron rim
    line(out, BODY & FRONT & (AX < 92), Y - collar_top, [(6, ink), (3.5, bronze), (1.5, bronze_hi)])
    line(out, BODY & FRONT & (Y > 455) & (Y < collar_top), AX - (60 + (Y - 455) * 0.20), [(6, ink), (3.5, bronze), (1.5, bronze_hi)])
    # Center vertical silver-steel ridge + Dawnbell compass diamond
    line(out, v_in, X, [(9, ink), (6, steel_dk), (3, steel_hi)])
    diamond_medallion(out, BODY & FRONT, X, Y - 538, 22, 30, ink, bronze, bronze_hi, ox_hi, cream)

    # Back armor: layered cedar backplate + crossed bronze-studded baldric + back steel spine
    line(out, BODY & ~FRONT & (Y > 445), X, [(10, ink), (6, bronze), (2.5, bronze_hi)])
    d_back = (Y - 542) - USIGN * 0.88
    line(out, BODY & ~FRONT & (Y > 440), d_back, [(24, ink), (18, bronze), (14, ox_dk), (9, ox)])
    stud(out, BODY & ~FRONT & (np.abs(d_back) < 16), (X % 38) - 19, d_back, 3.8, ink, bronze_dk, bronze_hi)
    # Side lacing seam
    line(out, BODY, np.abs(AX - 106), [(13, ink), (8, ox_dk), (4, bronze)])

    # 5-panel scalloped lacquered-cedar fauld / tasset skirt over oxblood under-skirt
    skirt = BODY & (Y < 436)
    panel = (PHI + 0.22) % 0.44 - 0.22
    fill(out, skirt, ox_dk)
    fill(out, skirt & (np.abs(panel) < 0.175), ink)
    p_in = skirt & (np.abs(panel) < 0.155)
    mix_fill(out, p_in, cedar_dk, cedar_hi, (Y - 335.0) / 100.0)
    # Scalloped bronze & steel bottom edge on every tasset
    line(out, skirt, Y - 344 - 0.06 * AX, [(12, ink), (8, bronze), (4.5, steel), (2, bronze_hi)])
    line(out, skirt, Y - 364 - 0.06 * AX, [(5, ink), (2, ox_hi)])
    stud(out, skirt, panel * 145, Y - 382 - 0.06 * AX, 4.6, ink, bronze_dk, bronze_hi)

    # Heavy bronze-rimmed war belt + crowned Dawnbell buckle
    line(out, BODY, Y - 438, [(29, ink), (23, bronze), (19, ox_dk), (13, ox), (5, bronze_dk)])
    stud(out, BODY, AX - 64, Y - 438, 4.6, ink, bronze_dk, bronze_hi)
    diamond_medallion(out, BODY & FRONT, X, Y - 438, 30, 22, ink, bronze, bronze_hi, steel, steel_hi)

    rng = np.random.default_rng(4021)
    grain = rng.normal(0, 2.3, len(AX)) + 1.5 * np.sin(Y * 1.1 + Z * 0.28)
    rgb = (out * SHADE[:, None] + grain[:, None]).clip(0, 255).astype(np.uint8)
    items_dir = BASE / "items"
    layer = save_layer(rgb, ARMOR, "t2_guardian_armor", items_dir)
    shoe = save_layer(rgb, BOOTS, "t2_guardian_boots", items_dir)
    shoe[layer[:, :, 3] > 0] = 0
    Image.fromarray(shoe).save(items_dir / "t2_guardian_boots.png")
    assert not ((layer[:, :, 3] > 0) & (shoe[:, :, 3] > 0) & OK).any()
    render_ortho(layer, shoe, "t2_guardian")
    return layer, shoe


# =====================================================================
# 2. DUELIST T2 — CEDAR GALE (Armor + Boots)
# =====================================================================
def paint_t2_duelist() -> tuple[np.ndarray, np.ndarray]:
    out = make_canvas()
    ink = "192533"
    navy = "1d344a"
    coast_dk = "265173"
    coast = "36729a"
    coast_hi = "5598be"
    ivory = "f0e6d2"
    ivory_sh = "c9baa0"
    cedar = "a6522a"
    cedar_hi = "cf7442"
    bronze = "d2a357"
    bronze_hi = "f4dc9c"
    steel = "9cb0c2"
    steel_hi = "dce8f2"
    crim = "a62d36"
    crim_hi = "d4464f"

    fill(out, ARMOR, coast)
    fill(out, LEG, navy)

    # Sleek Duelist breeches: coastal side seam + criss-crossed cedar & silver shin ribbons
    ln = AX - 98.0
    line(out, LEG & (np.abs(Z) < 26), AX - 134, [(10, ink), (6, coast_hi), (2.5, ivory)])
    line(out, LEG, Y - 156 + 0.36 * ln, [(11, ink), (7.5, cedar), (4, bronze)])
    line(out, LEG, Y - 186 - 0.38 * ln, [(11, ink), (7.5, ivory_sh), (4, ivory)])
    stud(out, LEG & FRONT, AX - 115, Y - 172, 4.0, ink, steel, steel_hi)

    # T2 Duelist Boots — Cedar & Brushed-Steel Shin-Wraps
    fill(out, BOOTS, navy)
    foot = AX - 113.0 + 0.19 * (Y - 60.0)
    fill(out, BOOTS & (Y < 50), cedar)
    # Crossed ivory-and-cedar bindings up the ankle
    for yy, sg in ((78, 1), (78, -1)):
        line(out, BOOTS & (Y > 42), Y - yy + sg * foot * 0.48, [(10, ink), (7, ivory_sh), (3.8, ivory)])
    # Structured coastal-blue & steel shin collar + clasp
    line(out, BOOTS, Y - 104, [(13, ink), (9, coast), (5, steel), (2, steel_hi)])
    stud(out, BOOTS & FRONT, foot - 16, Y - 101, 4.6, ink, bronze, bronze_hi)
    # Sleek angled brushed-steel toe guard + steel heel plate (reads in OTS!)
    fill(out, BOOTS & (Z > 54) & (Y < 48), ink)
    fill(out, BOOTS & (Z > 59) & (Y < 46), steel)
    fill(out, BOOTS & (Z > 68) & (Y > 22) & (Y < 44), steel_hi)
    line(out, BOOTS & (Y < 46), Z - 54, [(6, ink), (2.8, bronze)])
    fill(out, BOOTS & (Z < -12) & (Y < 44), ink)
    fill(out, BOOTS & (Z < -16) & (Y < 40), coast_dk)
    line(out, BOOTS & (Z < -10), Y - 42, [(5.5, ink), (2.5, steel_hi)])
    fill(out, BOOTS & (Y < 14), ink)
    fill(out, BOOTS & (Y < 7), "141922")

    # Sleeves: coastal blue upper + ivory/bronze shoulder band + sleek fitted cedar/steel bracers
    fill(out, SLEEVE, coast)
    line(out, SLEEVE, TSL - 68, [(13, ink), (9, ivory), (5, cedar), (2.2, bronze)])
    # Fitted lacquered cedar & brushed-steel forearm guard (clean 2-band martial read)
    fill(out, SLEEVE & (TSL > 152), ink)
    mix_fill(out, SLEEVE & (TSL > 158) & (TSL < 244), cedar, cedar_hi, (244.0 - TSL) / 86.0)
    line(out, SLEEVE, TSL - 160, [(6, ink), (3.2, steel), (1.4, steel_hi)])
    line(out, SLEEVE, TSL - 202 + Z * 0.25, [(10, ink), (6.5, steel), (3.0, steel_hi)])
    line(out, SLEEVE, TSL - 246, [(13, ink), (9, ivory), (4.0, bronze_hi)])
    fill(out, SLEEVE & (TSL > 260), ink)

    # Torso: Layered Coastal-Blue & Crisp Ivory Lamellar Haori
    mix_fill(out, BODY, coast_dk, coast_hi, (Y - 330.0) / 360.0)
    # Overlapping dark navy under-wrap on upper right chest
    fill(out, BODY & FRONT & (Y - 492 > 1.12 * X), navy)
    # Crisp ivory double lapel edged with warm cedar & fine gilt/bronze line
    d_lap1 = Y - 526 - np.abs(X) * 1.04
    line(out, BODY & FRONT & (Y > 522), d_lap1, [(24, ink), (18, ivory), (10, cedar), (4, bronze_hi)])
    d_lap2 = Y - 506 - 1.06 * X
    line(out, BODY & FRONT & (Y > 432), d_lap2, [(24, ink), (18, ivory), (11, ivory_sh), (5, bronze)])
    # Diagonal brushed-steel chest buckle strap
    d_strap = (Y - 538) + X * 0.72
    line(out, BODY & FRONT & (Y > 445) & (X < 70), d_strap, [(11, ink), (7, cedar), (3, bronze_hi)])
    stud(out, BODY & FRONT, X + 22, Y - 522, 5.2, ink, steel, steel_hi)

    # Back of haori: crisp V-yoke + bronze diamond gale-emblem + subtle center pleat
    line(out, BODY & ~FRONT, Y - 562 - AX * 0.48, [(15, ink), (10, ivory), (5, cedar), (2, bronze_hi)])
    line(out, BODY & ~FRONT, Y - 586 - AX * 0.48, [(7, ink), (3.5, coast_hi)])
    diamond_medallion(out, BODY & ~FRONT, X, Y - 530, 18, 26, ink, bronze, bronze_hi, ivory, steel_hi)

    # Split agile coat hem with crisp ivory & bronze trim + side vents
    line(out, BODY, Y - 339 - AX * 0.05, [(14, ink), (10, ivory), (5, cedar), (2, bronze_hi)])
    line(out, BODY & (Y < 434), np.abs(Z), [(22, ink), (16, navy), (10, ivory), (4, bronze)])

    # Structured Cedar & Steel Obi Corselet + Asymmetric Crimson Silk Knot & Ribbons
    line(out, BODY, Y - 442 - 0.05 * X, [(30, ink), (24, cedar), (18, steel), (12, steel_hi), (4, bronze)])
    line(out, BODY, Y - 438 + 0.07 * X, [(13, ink), (9, crim), (4.5, crim_hi)])
    # Flowing crimson & gold-tipped hip sash ribbons (front & back knot)
    for side in (1, -1):
        line(out, BODY & FRONT & (Y < 440) & (Y > 362 + side * 14),
             X - 52 + side * (436 - Y) * 0.34, [(11, ink), (7.5, crim), (3.5, crim_hi)])
    diamond_medallion(out, BODY & FRONT, X - 52, Y - 436, 15, 15, ink, bronze, bronze_hi, crim, crim_hi)
    diamond_medallion(out, BODY & ~FRONT, X, Y - 442, 22, 16, ink, bronze, bronze_hi, crim, crim_hi)

    rng = np.random.default_rng(4022)
    grain = rng.normal(0, 2.2, len(AX)) + 1.4 * np.sin(Y * 1.15 + Z * 0.3)
    rgb = (out * SHADE[:, None] + grain[:, None]).clip(0, 255).astype(np.uint8)
    items_dir = BASE / "items"
    layer = save_layer(rgb, ARMOR, "t2_duelist_armor", items_dir)
    shoe = save_layer(rgb, BOOTS, "t2_duelist_boots", items_dir)
    shoe[layer[:, :, 3] > 0] = 0
    Image.fromarray(shoe).save(items_dir / "t2_duelist_boots.png")
    assert not ((layer[:, :, 3] > 0) & (shoe[:, :, 3] > 0) & OK).any()
    render_ortho(layer, shoe, "t2_duelist")
    return layer, shoe


# =====================================================================
# 3. GUARDIAN RARE (BOSS 1) — SEA-GATE BULWARK (Armor slot only)
# =====================================================================
def paint_rare_guardian(t2_boots: np.ndarray) -> np.ndarray:
    out = make_canvas()
    ink = "14202c"
    abyss = "1c3144"
    slate_dk = "26445c"
    slate = "386280"
    slate_hi = "5688a8"
    silver_dk = "7d9ab0"
    silver = "bad4e6"
    silver_hi = "eef8ff"
    azure = "3aa9d6"
    cyan = "82e4fb"
    gold_dk = "a9823c"
    gold = "dfc06d"
    gold_hi = "fff0b5"

    fill(out, ARMOR, slate_dk)
    fill(out, LEG, abyss)

    # Breeches: deep sea-slate with sculpted silver wave-crest knee guards & azure rivet core
    ln = AX - 98.0
    line(out, LEG & (np.abs(Z) < 28), AX - 134, [(12, ink), (8, silver_dk), (3.5, azure)])
    line(out, LEG, Y - 220, [(16, ink), (11, slate), (5, silver)])
    knee = np.maximum.reduce([np.abs(ln) * 0.82 - 42, np.abs(Y - 222) - 42, (np.abs(ln) + np.abs(Y - 216) - 62) * 0.70])
    knee = np.maximum(knee, 0.74 * np.abs(ln) - 0.62 * (Y - 180) - 10)
    for k, col in [(5, ink), (1, silver), (-3, silver_hi), (-6, ink), (-9, slate), (-15, silver_dk)]:
        fill(out, LEG & FRONT & (knee < k), col)
    diamond_medallion(out, LEG & FRONT, ln, Y - 222, 11, 16, ink, gold, gold_hi, azure, cyan)

    # Sleeves: deep abyssal slate upper + single sculpted silver wave-band + glacier-silver/azure vambrace
    fill(out, SLEEVE, abyss)
    sc = wave_scallop(Z, TSL - 86, 62.0, 11.0)
    fill(out, SLEEVE & (sc > 0) & (TSL < 148), slate)
    line(out, SLEEVE, sc, [(10, ink), (6.5, silver), (2.8, silver_hi)])
    fill(out, SLEEVE & (TSL > 148), ink)
    fill(out, SLEEVE & (TSL > 155), slate)
    fill(out, SLEEVE & (TSL > 160) & (np.abs(Z) > 16), silver_dk)
    fill(out, SLEEVE & (TSL > 164) & (np.abs(Z) > 30), silver)
    fill(out, SLEEVE & (TSL > 168) & (np.abs(Z) > 42), silver_hi)
    line(out, SLEEVE, TSL - 156, [(6.5, ink), (3.2, gold_hi)])
    line(out, SLEEVE & (TSL > 162) & (TSL < 236), np.abs(Z) - 36, [(6.5, ink), (3.2, azure), (1.4, cyan)])
    line(out, SLEEVE, TSL - 242, [(15, ink), (10, silver), (5, gold), (2, gold_hi)])
    fill(out, SLEEVE & (TSL > 256), ink)

    # Torso: Sea-Gate Bulwark Heavy Sea-Steel Cuirass
    mix_fill(out, BODY, abyss, slate, (Y - 330.0) / 360.0)
    # Wave-scalloped sea-steel armored lames
    level = Y - 0.30 * np.minimum(AX, 108.0)
    for by, c_lo, c_hi in [(424, slate_dk, slate), (468, slate, slate_hi), (512, slate_dk, slate), (558, abyss, slate)]:
        sc = wave_scallop(X, level - by, 68.0, 10.0)
        band = BODY & (sc > 0) & (sc <= 48)
        mix_fill(out, band, c_lo, c_hi, sc / 48.0)
        line(out, BODY, sc, [(5.5, ink), (2.6, silver), (1.1, silver_hi)])

    # Front sculptured Sea-Gate Breastplate: curved silver collar + azure wave channel + gold crest
    collar_top = 630.0 - 0.0020 * (X ** 2)
    v_chest = BODY & FRONT & (Y > 452) & (Y < collar_top + 6) & (AX < 74 + (Y - 452) * 0.24)
    fill(out, v_chest, ink)
    v_in = BODY & FRONT & (Y > 459) & (Y < collar_top) & (AX < 67 + (Y - 459) * 0.22)
    mix_fill(out, v_in, slate_dk, silver_dk, (Y - 459.0) / 165.0)
    # Twin curling wave-tine relief lines echoing Tidecrest Pike
    for sx in (1, -1):
        tine = (X - sx * (28 + (Y - 475) * 0.22)) - sx * 10.0 * np.sin((Y - 475) * 0.032)
        line(out, v_in & (Y > 474) & (Y < collar_top - 12), tine, [(7.5, ink), (4.5, silver), (2.0, silver_hi)])
    # Central luminous tide-azure spear spine + golden Sea-Gate diamond crest
    line(out, v_in, X, [(10, ink), (6.5, azure), (3.0, cyan)])
    line(out, BODY & FRONT & (AX < 98), Y - collar_top, [(6.5, ink), (3.8, silver), (1.6, gold_hi)])
    line(out, BODY & FRONT & (Y > 454) & (Y < collar_top), AX - (66 + (Y - 454) * 0.22), [(6.5, ink), (3.8, silver), (1.6, gold_hi)])
    diamond_medallion(out, BODY & FRONT, X, Y - 544, 24, 34, ink, gold, gold_hi, azure, cyan)

    # Back: Iconic Sea-Gate Arch & Rising Wave Crest (reads vividly in OTS camera!)
    b_plate = BODY & ~FRONT & (Y > 456) & (Y < 626) & (AX < 74)
    mix_fill(out, b_plate, abyss, slate_hi, (Y - 456.0) / 170.0)
    line(out, BODY & ~FRONT & (Y > 456) & (Y < 626), AX - 70, [(6.5, ink), (3.8, silver), (1.6, gold)])
    # Torii / Sea-Gate lintel bars + central azure crest on the back
    line(out, b_plate & (AX < 64), Y - 592, [(10, ink), (6.5, silver), (2.8, gold_hi)])
    line(out, b_plate & (AX < 54), Y - 562, [(7, ink), (4, silver_dk), (1.8, silver_hi)])
    line(out, b_plate & (Y > 476) & (Y < 592), AX - 36, [(7.5, ink), (4.2, silver), (1.8, silver_hi)])
    line(out, b_plate & (Y > 472) & (Y < 594), X, [(7, ink), (4, azure), (1.8, cyan)])
    diamond_medallion(out, BODY & ~FRONT, X, Y - 524, 20, 28, ink, gold, gold_hi, azure, cyan)

    # Scalloped sea-steel tassets with azure inlay & gold rivets
    skirt = BODY & (Y < 436)
    panel = (PHI + 0.22) % 0.44 - 0.22
    fill(out, skirt, abyss)
    fill(out, skirt & (np.abs(panel) < 0.178), ink)
    p_in = skirt & (np.abs(panel) < 0.158)
    mix_fill(out, p_in, slate_dk, slate_hi, (Y - 335.0) / 100.0)
    line(out, skirt, Y - 344 - 0.06 * AX, [(13, ink), (9, silver), (5, azure), (2, cyan)])
    line(out, skirt, Y - 364 - 0.06 * AX, [(5, ink), (2.2, gold_hi)])
    stud(out, skirt, panel * 145, Y - 384 - 0.06 * AX, 4.8, ink, gold_dk, gold_hi)

    # Sea-Gate War Belt with gilded wave buckle
    line(out, BODY, Y - 438, [(29, ink), (23, silver), (18, abyss), (11, azure), (5, gold)])
    stud(out, BODY, AX - 64, Y - 438, 4.8, ink, gold_dk, gold_hi)
    diamond_medallion(out, BODY & FRONT, X, Y - 438, 32, 24, ink, gold, gold_hi, azure, cyan)

    rng = np.random.default_rng(4023)
    grain = rng.normal(0, 2.0, len(AX)) + 1.3 * np.sin(Y * 1.15 + Z * 0.25)
    rgb = (out * SHADE[:, None] + grain[:, None]).clip(0, 255).astype(np.uint8)
    items_dir = BASE / "items"
    layer = save_layer(rgb, ARMOR, "rare_guardian_armor", items_dir)
    assert not ((layer[:, :, 3] > 0) & (t2_boots[:, :, 3] > 0) & OK).any()
    render_ortho(layer, t2_boots, "rare_guardian")
    return layer


# =====================================================================
# 4. DUELIST RARE (BOSS 1) — TIDEWALKER HAORI (Armor slot only)
# =====================================================================
def paint_rare_duelist(t2_boots: np.ndarray) -> np.ndarray:
    out = make_canvas()
    ink = "152434"
    mid_ind = "1b324b"
    deep_blue = "244c72"
    glacier = "3c94c4"
    ice = "7adcf7"
    ice_hi = "d6f8ff"
    snow = "eff6fa"
    pearl = "c4d8e6"
    pearl_sh = "89a5ba"
    gold_dk = "ae8a42"
    gold = "e2c472"
    gold_hi = "fff3be"

    fill(out, ARMOR, snow)
    fill(out, LEG, mid_ind)

    # Midnight-indigo trousers with frost-silver shin ribbons & cyan chevron wraps
    ln = AX - 98.0
    line(out, LEG & (np.abs(Z) < 26), AX - 134, [(10, ink), (6.5, glacier), (2.8, ice_hi)])
    line(out, LEG, Y - 156 + 0.36 * ln, [(11, ink), (7.5, pearl), (4, snow)])
    line(out, LEG, Y - 186 - 0.38 * ln, [(11, ink), (7.5, glacier), (4, ice)])
    stud(out, LEG & FRONT, AX - 115, Y - 172, 4.2, ink, gold_dk, gold_hi)

    # Flowing Frost-Pearl Sleeves with clean glacier-cyan band & crisp frostleaf bracer cuffs
    mix_fill(out, SLEEVE, pearl, snow, (260.0 - TSL) / 260.0)
    line(out, SLEEVE, TSL - 64, [(13, ink), (9, glacier), (5.0, ice), (2.0, gold_hi)])
    fill(out, SLEEVE & (TSL > 152), ink)
    mix_fill(out, SLEEVE & (TSL > 158) & (TSL < 246), mid_ind, deep_blue, (246.0 - TSL) / 88.0)
    line(out, SLEEVE, TSL - 160, [(6.5, ink), (3.5, ice), (1.5, snow)])
    line(out, SLEEVE, TSL - 204 + Z * 0.26, [(9.5, ink), (6, glacier), (2.8, ice_hi)])
    line(out, SLEEVE, TSL - 248, [(13, ink), (9, snow), (4, gold_hi)])
    fill(out, SLEEVE & (TSL > 260), ink)

    # Torso: Snow-Ivory & Glacier-Blue Tidewalker Haori
    mix_fill(out, BODY, pearl_sh, snow, (Y - 340.0) / 340.0)
    # Deep tide-indigo under-tunic revealed at right chest & side slits
    fill(out, BODY & FRONT & (Y - 492 > 1.12 * X), mid_ind)
    # Cascading glacier-blue wave gradient rising from the lower haori skirt!
    w_hem = wave_scallop(X * 1.1 + Z * 0.4, Y - 376, 56.0, 14.0)
    fill(out, BODY & (w_hem < 0), deep_blue)
    line(out, BODY, w_hem, [(10, ink), (6.5, glacier), (3.0, ice), (1.3, ice_hi)])
    w_hem2 = wave_scallop(X * 1.1 + Z * 0.4 + 28.0, Y - 352, 56.0, 12.0)
    fill(out, BODY & (w_hem2 < 0), mid_ind)
    line(out, BODY, w_hem2, [(8, ink), (4.5, glacier), (2.0, gold_hi)])

    # Front white-veined Frostleaf lapels (direct match to Frostleaf Twin Blades!)
    d_lap1 = Y - 526 - np.abs(X) * 1.04
    line(out, BODY & FRONT & (Y > 522), d_lap1, [(26, ink), (20, deep_blue), (14, glacier), (8, ice), (3, snow)])
    d_lap2 = Y - 506 - 1.06 * X
    line(out, BODY & FRONT & (Y > 432), d_lap2, [(26, ink), (20, deep_blue), (13, glacier), (6, ice_hi), (2, gold_hi)])
    # Subtle golden collar clasp
    diamond_medallion(out, BODY & FRONT, X + 14, Y - 516, 14, 18, ink, gold, gold_hi, ice, snow)

    # Back: Iconic White-Veined Frostleaf Emblem on Glacier-Blue Diamond Banner (reads crisply in OTS!)
    line(out, BODY & ~FRONT, Y - 566 - AX * 0.48, [(15, ink), (10, glacier), (5, ice), (2, gold_hi)])
    # Large frostleaf silhouette centered on back (Y = 480..595)
    ly = Y - 538.0
    leaf_w = np.clip(42.0 * (1.0 - (ly / 62.0) ** 2), 0.0, 42.0)
    in_leaf = BODY & ~FRONT & (np.abs(ly) < 58.0) & (AX < leaf_w)
    fill(out, BODY & ~FRONT & (np.abs(ly) < 62.0) & (AX < leaf_w + 5.0), ink)
    mix_fill(out, in_leaf, deep_blue, ice, (ly + 58.0) / 116.0)
    # Crisp white central midrib + angled Frostleaf side veins
    line(out, in_leaf, X, [(4.2, snow)])
    for vy in (-26.0, -4.0, 18.0):
        line(out, in_leaf & (ly > vy - 4) & (ly < vy + 30), (ly - vy) - AX * 0.92, [(3.2, snow)])
    line(out, BODY & ~FRONT & (np.abs(ly) < 60.0), AX - leaf_w, [(4.0, ink), (1.8, gold_hi)])

    # Side vents & bottom wave-gold trim
    line(out, BODY, Y - 338 - AX * 0.05, [(11, ink), (6.5, glacier), (3.0, gold_hi)])
    line(out, BODY & (Y < 434), np.abs(Z), [(22, ink), (16, mid_ind), (10, glacier), (4, ice_hi)])

    # Glacier-Blue & Gold Obi Sash with Frostleaf Brooch + Flowing Twin Ice Ribbons
    line(out, BODY, Y - 442 - 0.05 * X, [(30, ink), (24, deep_blue), (17, glacier), (9, ice), (3, gold_hi)])
    line(out, BODY, Y - 438 + 0.07 * X, [(10, ink), (6.5, snow), (3, gold_hi)])
    for side in (1, -1):
        line(out, BODY & FRONT & (Y < 440) & (Y > 356 + side * 14),
             X - 52 + side * (436 - Y) * 0.34, [(12, ink), (8, glacier), (4, ice_hi)])
    diamond_medallion(out, BODY & FRONT, X - 52, Y - 436, 17, 17, ink, gold, gold_hi, ice, snow)
    diamond_medallion(out, BODY & ~FRONT, X, Y - 442, 24, 17, ink, gold, gold_hi, ice, snow)

    rng = np.random.default_rng(4024)
    grain = rng.normal(0, 1.9, len(AX)) + 1.2 * np.sin(Y * 1.15 + Z * 0.25)
    rgb = (out * SHADE[:, None] + grain[:, None]).clip(0, 255).astype(np.uint8)
    items_dir = BASE / "items"
    layer = save_layer(rgb, ARMOR, "rare_duelist_armor", items_dir)
    assert not ((layer[:, :, 3] > 0) & (t2_boots[:, :, 3] > 0) & OK).any()
    render_ortho(layer, t2_boots, "rare_duelist")
    return layer


if __name__ == "__main__":
    _, g_boots = paint_t2_guardian()
    _, d_boots = paint_t2_duelist()
    paint_rare_guardian(g_boots)
    paint_rare_duelist(d_boots)
    print("Painted all 6 Layer-A 1024x1024 RGBA textures cleanly (disjoint masks verified).")
