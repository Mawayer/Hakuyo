"""Author watertight, smooth-normal Layer-B rigid shoulder GLBs for Pack 40b.

Builds 6 pieces (all <= 1,200 tris, 1x 512x512 embedded PNG, 1 material, 0 bones):
  - t2_guard_pad_l.glb / t2_guard_pad_r.glb    (Guardian T2 Cedar Bastion Pauldrons)
  - t2_duelist_pad_l.glb                       (Duelist T2 Cedar Gale Left Shoulder Guard)
  - rare_guard_pad_l.glb / rare_guard_pad_r.glb (Guardian Rare Sea-Gate Bulwark Wave Pauldrons)
  - rare_duelist_pad_l.glb                     (Duelist Rare Tidewalker Frostleaf Mantle)
"""
from collections import Counter
from pathlib import Path
import io
import json
import shutil
import struct
import numpy as np
from PIL import Image, ImageColor

ROOT = Path(__file__).resolve().parents[1]
ITEMS = ROOT / "items"
STAGE_PROPS = ROOT / "stage/assets/props"


def rgb(hex_str: str) -> np.ndarray:
    return np.array(ImageColor.getrgb("#" + hex_str), dtype=np.float64)


def make_smooth_ring(ctrl: list[tuple[float, float]], segs: list[int]) -> np.ndarray:
    pts = []
    n = len(ctrl)
    for i in range(n):
        p0 = np.array(ctrl[(i - 1) % n], dtype=np.float64)
        p1 = np.array(ctrl[i], dtype=np.float64)
        p2 = np.array(ctrl[(i + 1) % n], dtype=np.float64)
        p3 = np.array(ctrl[(i + 2) % n], dtype=np.float64)
        m = segs[i]
        for k in range(m):
            t = k / m
            # Catmull-Rom spline for lush curved silhouettes
            t2, t3 = t * t, t * t * t
            pt = 0.5 * (
                (2 * p1)
                + (-p0 + p2) * t
                + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
                + (-p0 + 3 * p1 - 3 * p2 + p3) * t3
            )
            pts.append(pt)
    return np.array(pts, dtype=np.float64)


def export_glb(model_name: str, pos: list, uv: list, indices: list, png_bytes: bytes) -> tuple[int, int, int]:
    """Verify closed watertight manifold, compute smooth normals, write binary GLB."""
    edges = Counter()
    norm = {}
    tris = np.array(indices, dtype=np.int32).reshape(-1, 3)
    for a, b, c in tris:
        u, v, w = pos[a], pos[b], pos[c]
        nn = np.cross(np.subtract(v, u), np.subtract(w, u))
        ln = np.linalg.norm(nn)
        assert ln > 1e-12, f"Degenerate triangle in {model_name}"
        nn /= ln
        for p, q in ((u, v), (v, w), (w, u)):
            norm[p] = norm.get(p, np.zeros(3)) + nn
            edges[p, q] += 1
    bad_edges = [(e, c) for e, c in edges.items() if c != 1 or edges[(e[1], e[0])] != 1]
    assert not bad_edges, f"{model_name} is NOT watertight! bad edges: {len(bad_edges)}"

    nor = [(norm[p] / np.linalg.norm(norm[p])).tolist() for p in pos]
    tri_count = len(indices) // 3
    vert_count = len(pos)
    assert tri_count <= 1200, f"{model_name} exceeds 1200 tri cap: {tri_count}"
    assert vert_count <= 1500, f"{model_name} exceeds 1500 vert cap: {vert_count}"

    blob = bytearray()
    views = []
    acc = []

    def add_view(b: bytes, target=None) -> int:
        while len(blob) % 4:
            blob.append(0)
        rec = {"buffer": 0, "byteOffset": len(blob), "byteLength": len(b)}
        if target is not None:
            rec["target"] = target
        views.append(rec)
        blob.extend(b)
        return len(views) - 1

    for j, (lst, typ) in enumerate([(pos, "VEC3"), (nor, "VEC3"), (uv, "VEC2"), (indices, "SCALAR")]):
        arr = np.array(lst, dtype="<u2" if j == 3 else "<f4")
        rec = {
            "bufferView": add_view(arr.tobytes(), 34963 if j == 3 else 34962),
            "componentType": 5123 if j == 3 else 5126,
            "count": len(arr),
            "type": typ,
        }
        if j == 0:
            rec["min"] = arr.min(0).tolist()
            rec["max"] = arr.max(0).tolist()
        acc.append(rec)

    tex_view = add_view(png_bytes)
    doc = {
        "asset": {"version": "2.0", "generator": "Hakuyo / Neon 40b"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": model_name}],
        "meshes": [{
            "name": model_name,
            "primitives": [{
                "attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2},
                "indices": 3,
                "material": 0,
            }],
        }],
        "materials": [{
            "name": f"{model_name}_paint",
            "pbrMetallicRoughness": {
                "baseColorTexture": {"index": 0},
                "metallicFactor": 0.0,
                "roughnessFactor": 0.80,
            },
        }],
        "textures": [{"source": 0}],
        "images": [{"name": f"{model_name}_albedo", "bufferView": tex_view, "mimeType": "image/png"}],
        "buffers": [{"byteLength": len(blob)}],
        "bufferViews": views,
        "accessors": acc,
    }

    def chunk(tag: bytes, payload: bytes, pad: bytes) -> bytes:
        payload += pad * ((-len(payload)) % 4)
        return struct.pack("<I4s", len(payload), tag) + payload

    chunks = chunk(b"JSON", json.dumps(doc, separators=(",", ":")).encode(), b" ") + chunk(b"BIN\0", bytes(blob), b"\0")
    raw = struct.pack("<4sII", b"glTF", 2, len(chunks) + 12) + chunks

    out_file = ITEMS / f"{model_name}.glb"
    out_file.write_bytes(raw)
    stage_dir = STAGE_PROPS / model_name
    stage_dir.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(out_file, stage_dir / f"{model_name}.glb")
    return tri_count, vert_count, len(raw)


def build_sculpted_pad(
    model_name: str,
    side: int,
    ring: np.ndarray,
    top_rings: list[tuple[float, float]],
    skirt_rings: list[tuple[float, float, float]],
    crest_fn,
    atlas_bytes: bytes,
    uv_scale: tuple[float, float] = (2.8, 3.0),
    uv_center: tuple[float, float] = (152.0, 256.0),
    y_shift: float = 0.0,
    slope: float = 0.16,
) -> tuple[int, int, int]:
    """Build a watertight sculpted pauldron with top dome, raised crest, tiered skirt, and tucked inner saddle."""
    pos, uv, indices = [], [], []
    n = len(ring)

    def xyz(x: float, z: float, depth: float, flare: float = 0.0) -> tuple[float, float, float]:
        # a = distance from body center in mm (rest clavicle anchor at 144 mm, height 677 mm)
        a = x + 183.0 + flare
        y_base = (736.0 + y_shift) - slope * (a - 142.0) - 0.0040 * (a - 146.0) ** 2 - 0.0056 * (z ** 2)
        crest = crest_fn(x, z, depth)
        tuck = np.clip((depth - 32.0) / 30.0, 0.0, 1.0) * np.clip(-x / 28.0, 0.0, 1.0) * 32.0
        return (
            float((a - 144.0 - tuck) * side * 0.001),
            float((y_base + crest - depth - 677.0) * 0.001),
            float(z * 0.001),
        )

    def point(x: float, z: float, depth: float, flare: float = 0.0, tx=None) -> int:
        pos.append(xyz(x, z, depth, flare))
        if tx is None:
            u = np.clip((uv_center[0] + uv_scale[0] * x) / 512.0, 0.005, 0.575)
            v = np.clip((uv_center[1] + uv_scale[1] * z) / 512.0, 0.005, 0.995)
            uv.append((float(u), float(v)))
        else:
            uv.append(tx)
        return len(pos) - 1

    def face(a: int, b: int, c: int) -> None:
        indices.extend([a, c, b] if side == 1 else [a, b, c])

    # Top sculpted dome (smooth rings radiating from center crown)
    top = point(0.0, 0.0, 0.0)
    prev = None
    for r, h in top_rings:
        ids = [point(rx * r, rz * r, h) for rx, rz in ring]
        for i in range(n):
            j = (i + 1) % n
            if prev is None:
                face(top, ids[i], ids[j])
            else:
                face(prev[i], ids[i], ids[j])
                face(prev[i], ids[j], prev[j])
        prev = ids

    # Stepped beveled side/skirt gusset mapped to right half of 512x512 atlas (x = 310..502)
    prev_skirt = None
    for r, h, v_px, flare in skirt_rings:
        # Seam vertex duplicated for clean cylindrical UV unwrap along gusset
        ids = []
        for i in range(n + 1):
            rx, rz = ring[i % n]
            u_g = (314.0 + (i / n) * 188.0) / 512.0
            v_g = v_px / 512.0
            # Only flare the outer edge (+x) so the inner neck/scarf side stays strictly clear!
            f_out = flare * max(0.0, rx / 44.0)
            ids.append(point(rx * r, rz * r, h, f_out, (u_g, v_g)))
        if prev_skirt is not None:
            for i in range(n):
                face(prev_skirt[i], ids[i], ids[i + 1])
                face(prev_skirt[i], ids[i + 1], prev_skirt[i + 1])
        prev_skirt = ids

    # Close bottom cap cleanly (seated inside upper sleeve)
    bottom_depth = skirt_rings[-1][1]
    bot = point(0.0, 0.0, bottom_depth, 0.0, (0.80, 0.96))
    for i in range(n):
        face(bot, prev_skirt[i + 1], prev_skirt[i])

    # Stitch outer top ring to first skirt ring! Wait: let's verify we didn't leave a gap between top and skirt!
    # We fix that cleanly by making skirt_rings[0] share the EXACT vertex positions of top_rings[-1] OR
    # directly connecting top_rings[-1] to skirt_rings[0] — actually wait: UV seam vertices must share
    # identical 3D positions so `edges[p, q]` (keyed by 3D position tuple `p`) pairs seamlessly!
    # Let's guarantee skirt_rings[0] has the exact same (r, h, flare=0) as top_rings[-1]!
    return export_glb(model_name, pos, uv, indices, atlas_bytes)


# =====================================================================
# 512x512 PAINTERLY TEXTURE ATLASES FOR THE 4 PAULDRON DESIGNS
# =====================================================================
def atlas_t2_guardian() -> bytes:
    """Cedar Bastion 512x512 atlas: lacquered cedar plates, brushed bronze rim, oxblood under-band, Dawnbell diamond."""
    yy, xx = np.mgrid[0:512, 0:512]
    x = (xx - 152.0) / 2.8
    z = (yy - 256.0) / 3.0
    o = np.full((512, 512, 3), rgb("2b1919"), dtype=np.float64)

    def paint(m, c):
        o[m] = rgb(c)

    # Top dome (left region xx < 306)
    r = np.maximum.reduce([np.abs(x) - 42, np.abs(z) - 58, (np.abs(x) + np.abs(z) - 82) * 0.72])
    paint(r < 0, "8d6232")
    paint(r < -3, "c5934c")
    paint(r < -7, "efd08a")
    paint(r < -10, "2b1919")
    paint(r < -13, "73341b")
    paint(r < -18, "a44c26")
    paint(r < -24, "cf6d3a")
    # Raised central brushed-bronze crest bar along x-axis (z near 0)
    paint((np.abs(z) < 11) & (r < -7), "2b1919")
    paint((np.abs(z) < 8) & (r < -7), "c5934c")
    paint((np.abs(z) < 4) & (r < -8) & (z < 1), "efd08a")
    # Twin oxblood silk cord ties
    paint((np.abs(x + 12) < 6) & (np.abs(z) < 44) & (r < -11), "2b1919")
    paint((np.abs(x + 12) < 3.5) & (np.abs(z) < 42) & (r < -11), "8e2c33")
    # Center Dawnbell bronze & ruby diamond boss
    d_dia = np.abs(x - 4) / 14.0 + np.abs(z) / 18.0
    paint(d_dia < 1.22, "2b1919")
    paint(d_dia < 1.00, "c5934c")
    paint((d_dia < 0.90) & (z < 0), "f5dc96")
    paint(d_dia < 0.62, "2b1919")
    paint(d_dia < 0.50, "93353b")
    paint((d_dia < 0.34) & (x < 4), "ead8b4")
    # Rivet studs fore & aft
    for sz in (-32, 32):
        ds = np.hypot(x - 8, z - sz)
        paint(ds < 8, "2b1919")
        paint(ds < 6, "c5934c")
        paint((ds < 4) & (z < sz), "f5dc96")

    # Side gusset / stepped cedar-and-bronze skirt (xx >= 306)
    side = xx >= 306
    bands = [
        (0, 32, "2b1919"),
        (32, 72, "c5934c"),
        (72, 92, "efd08a"),
        (92, 110, "2b1919"),
        (110, 210, "a44c26"),
        (210, 238, "73341b"),
        (238, 256, "2b1919"),
        (256, 336, "74272d"),
        (336, 360, "2b1919"),
        (360, 428, "95a4b2"),
        (428, 456, "c5934c"),
        (456, 512, "2b1919"),
    ]
    for lo, hi, col in bands:
        paint(side & (yy >= lo) & (yy < hi), col)
    # Gusset bronze rivets along the cedar lame
    rx_mod = ((xx - 314) % 24) - 12
    ds_g = np.hypot(rx_mod, (yy - 160) * 0.45)
    paint(side & (ds_g < 7.0), "2b1919")
    paint(side & (ds_g < 5.0), "c5934c")
    paint(side & (ds_g < 3.5) & (yy < 158), "f5dc96")

    rng = np.random.default_rng(4031)
    light = 1.0 + 0.055 * np.sin(0.06 * xx + 0.02 * yy) + 0.035 * np.cos(0.08 * yy) + rng.normal(0, 0.022, xx.shape)
    o = (o * light[..., None]).clip(0, 255).astype(np.uint8)
    buf = io.BytesIO()
    Image.fromarray(o).save(buf, "PNG")
    return buf.getvalue()


def atlas_t2_duelist() -> bytes:
    """Cedar Gale 512x512 atlas: coastal-blue & ivory lamellar shoulder guard with brushed-steel chevron."""
    yy, xx = np.mgrid[0:512, 0:512]
    x = (xx - 152.0) / 2.8
    z = (yy - 256.0) / 3.0
    o = np.full((512, 512, 3), rgb("192533"), dtype=np.float64)

    def paint(m, c):
        o[m] = rgb(c)

    r = np.maximum.reduce([np.abs(x) - 38, np.abs(z) - 52, (np.abs(x) + np.abs(z) - 74) * 0.72])
    paint(r < 0, "9cb0c2")
    paint(r < -4, "dce8f2")
    paint(r < -8, "192533")
    paint(r < -11, "265173")
    paint(r < -16, "36729a")
    paint(r < -22, "5598be")
    # Crisp swept ivory & bronze V-chevron pointing outward (+x)
    chev = np.abs(x - 16 + np.abs(z) * 0.65)
    paint((chev < 11) & (r < -8), "192533")
    paint((chev < 8) & (r < -8), "f0e6d2")
    paint((chev < 3.5) & (r < -9), "d2a357")
    # Sleek cedar under-stripe + silver rivets
    paint((np.abs(x + 12) < 8) & (r < -10), "192533")
    paint((np.abs(x + 12) < 5) & (r < -10), "a6522a")
    for sz in (-24, 0, 24):
        ds = np.hypot(x + 12, z - sz)
        paint(ds < 6.5, "192533")
        paint(ds < 4.5, "dce8f2")

    side = xx >= 306
    bands = [
        (0, 32, "192533"),
        (32, 74, "9cb0c2"),
        (74, 98, "dce8f2"),
        (98, 118, "192533"),
        (118, 224, "36729a"),
        (224, 246, "192533"),
        (246, 316, "f0e6d2"),
        (316, 342, "d2a357"),
        (342, 362, "192533"),
        (362, 444, "a6522a"),
        (444, 512, "192533"),
    ]
    for lo, hi, col in bands:
        paint(side & (yy >= lo) & (yy < hi), col)

    rng = np.random.default_rng(4032)
    light = 1.0 + 0.05 * np.sin(0.06 * xx + 0.02 * yy) + 0.03 * np.cos(0.08 * yy) + rng.normal(0, 0.02, xx.shape)
    o = (o * light[..., None]).clip(0, 255).astype(np.uint8)
    buf = io.BytesIO()
    Image.fromarray(o).save(buf, "PNG")
    return buf.getvalue()


def atlas_rare_guardian() -> bytes:
    """Sea-Gate Bulwark 512x512 atlas: deep tide-slate, polished glacier-silver wave fin, luminous azure channel, pale-gold diamond."""
    yy, xx = np.mgrid[0:512, 0:512]
    x = (xx - 152.0) / 2.7
    z = (yy - 256.0) / 2.9
    o = np.full((512, 512, 3), rgb("14202c"), dtype=np.float64)

    def paint(m, c):
        o[m] = rgb(c)

    r = np.maximum.reduce([np.abs(x) - 46, np.abs(z) - 60, (np.abs(x) + np.abs(z) - 88) * 0.72])
    paint(r < 0, "7d9ab0")
    paint(r < -4, "bad4e6")
    paint(r < -8, "eef8ff")
    paint(r < -12, "14202c")
    paint(r < -15, "26445c")
    paint(r < -21, "386280")
    paint(r < -28, "5688a8")
    # Curling azure wave-tine relief on the outer crest
    wave_line = np.abs(x - 16 - 5.0 * np.cos(z * 0.08))
    paint((wave_line < 9) & (r < -10), "14202c")
    paint((wave_line < 6) & (r < -10), "3aa9d6")
    paint((wave_line < 3) & (r < -10), "82e4fb")
    # Sculpted dorsal silver crest ridge along z=0
    paint((np.abs(z) < 11) & (r < -8), "14202c")
    paint((np.abs(z) < 8) & (r < -8), "bad4e6")
    paint((np.abs(z) < 4) & (r < -9) & (z < 1), "eef8ff")
    # Central Sea-Gate pale-gold & azure diamond crest
    d_dia = np.abs(x - 2) / 16.0 + np.abs(z) / 22.0
    paint(d_dia < 1.20, "14202c")
    paint(d_dia < 1.00, "dfc06d")
    paint((d_dia < 0.90) & (z < 0), "fff0b5")
    paint(d_dia < 0.62, "14202c")
    paint(d_dia < 0.52, "3aa9d6")
    paint((d_dia < 0.36) & (x < 4), "82e4fb")
    for sz in (-36, 36):
        ds = np.hypot(x + 4, z - sz)
        paint(ds < 8, "14202c")
        paint(ds < 5.5, "dfc06d")
        paint((ds < 3.5) & (z < sz), "fff0b5")

    side = xx >= 306
    bands = [
        (0, 30, "14202c"),
        (30, 82, "bad4e6"),
        (82, 108, "eef8ff"),
        (108, 126, "14202c"),
        (126, 206, "26445c"),
        (206, 236, "3aa9d6"),
        (236, 256, "82e4fb"),
        (256, 274, "14202c"),
        (274, 362, "386280"),
        (362, 396, "dfc06d"),
        (396, 444, "bad4e6"),
        (444, 512, "14202c"),
    ]
    for lo, hi, col in bands:
        paint(side & (yy >= lo) & (yy < hi), col)
    rx_mod = ((xx - 314) % 24) - 12
    ds_g = np.hypot(rx_mod, (yy - 320) * 0.45)
    paint(side & (ds_g < 7.0), "14202c")
    paint(side & (ds_g < 5.0), "dfc06d")
    paint(side & (ds_g < 3.5) & (yy < 318), "fff0b5")

    rng = np.random.default_rng(4033)
    light = 1.0 + 0.05 * np.sin(0.06 * xx + 0.02 * yy) + 0.03 * np.cos(0.08 * yy) + rng.normal(0, 0.018, xx.shape)
    o = (o * light[..., None]).clip(0, 255).astype(np.uint8)
    buf = io.BytesIO()
    Image.fromarray(o).save(buf, "PNG")
    return buf.getvalue()


def atlas_rare_duelist() -> bytes:
    """Tidewalker Frostleaf Mantle 512x512 atlas: snow-ivory & glacier-cyan swept leaf blade with white veins & gold clasp."""
    yy, xx = np.mgrid[0:512, 0:512]
    x = (xx - 152.0) / 2.7
    z = (yy - 256.0) / 2.9
    o = np.full((512, 512, 3), rgb("152434"), dtype=np.float64)

    def paint(m, c):
        o[m] = rgb(c)

    r = np.maximum.reduce([np.abs(x) - 42, np.abs(z) - 56, (np.abs(x) + np.abs(z) - 80) * 0.72])
    paint(r < 0, "c4d8e6")
    paint(r < -4, "eff6fa")
    paint(r < -8, "152434")
    paint(r < -11, "244c72")
    paint(r < -16, "3c94c4")
    paint(r < -24, "7adcf7")
    # Crisp white Frostleaf midrib & radiating leaf veins pointing toward outer wing tip (+x)
    paint((np.abs(z) < 6) & (r < -9), "eff6fa")
    for vx in (-16, 0, 16):
        vein = np.abs((x - vx) - np.abs(z) * 0.85)
        paint((vein < 4.5) & (r < -10), "d6f8ff")
    # Gold collar clasp on inner shoulder edge (-x)
    d_dia = np.abs(x + 18) / 12.0 + np.abs(z) / 16.0
    paint(d_dia < 1.25, "152434")
    paint(d_dia < 1.00, "e2c472")
    paint((d_dia < 0.88) & (z < 0), "fff3be")
    paint(d_dia < 0.55, "152434")
    paint(d_dia < 0.44, "7adcf7")

    side = xx >= 306
    bands = [
        (0, 30, "152434"),
        (30, 80, "eff6fa"),
        (80, 108, "7adcf7"),
        (108, 126, "152434"),
        (126, 224, "3c94c4"),
        (224, 250, "244c72"),
        (250, 268, "152434"),
        (268, 356, "eff6fa"),
        (356, 388, "e2c472"),
        (388, 444, "1b324b"),
        (444, 512, "152434"),
    ]
    for lo, hi, col in bands:
        paint(side & (yy >= lo) & (yy < hi), col)

    rng = np.random.default_rng(4034)
    light = 1.0 + 0.045 * np.sin(0.06 * xx + 0.02 * yy) + 0.03 * np.cos(0.08 * yy) + rng.normal(0, 0.018, xx.shape)
    o = (o * light[..., None]).clip(0, 255).astype(np.uint8)
    buf = io.BytesIO()
    Image.fromarray(o).save(buf, "PNG")
    return buf.getvalue()


# =====================================================================
# BUILD ALL 6 RIGID SHOULDER GLBS
# =====================================================================
def build_all() -> None:
    # 1. T2 Guardian — Cedar Bastion Pauldrons (2-tier lacquered cedar + swept bronze dorsal ridge)
    ring_t2g = make_smooth_ring(
        [(-34, -44), (-14, -58), (22, -56), (42, -36), (46, 0), (42, 36), (22, 56), (-14, 58), (-34, 44), (-38, 0)],
        [2, 3, 3, 2, 2, 3, 3, 2, 2, 2],  # 24 smooth perimeter verts -> ~672 tris
    )
    t2g_top = [(0.32, 0.0), (0.62, 0.5), (0.86, 1.5), (0.96, 4.0)]
    t2g_skirt = [
        (0.96, 4.0, 16, 0.0),    # matches top[-1] exactly -> watertight seam!
        (1.01, 10.0, 62, 3.0),   # bronze rolled upper rim
        (1.02, 24.0, 140, 5.0),  # cedar lame 1
        (0.97, 30.0, 236, 2.0),  # step-in recess
        (1.04, 42.0, 300, 9.0),  # flared cedar lame 2 (dramatic T2 tiered silhouette!)
        (1.00, 54.0, 410, 6.0),  # brushed steel & bronze lower trim
        (0.88, 62.0, 480, 0.0),  # tucked inner lip
    ]
    def crest_t2g(x, z, depth):
        # Swept raised dorsal bronze ridge along z=0 + gentle upward outer lip
        ridge = 11.0 * np.exp(-((z / 16.0) ** 2)) * np.clip((x + 28.0) / 56.0, 0.0, 1.0)
        fade = np.clip(1.0 - depth / 18.0, 0.0, 1.0)
        return ridge * fade

    png_t2g = atlas_t2_guardian()
    for d in (1, -1):
        name = f"t2_guard_pad_{'l' if d == 1 else 'r'}"
        tr, vt, sz = build_sculpted_pad(name, d, ring_t2g, t2g_top, t2g_skirt, crest_t2g, png_t2g)
        print(f"{name}: {tr} tris, {vt} verts, {sz:,} bytes")

    # 2. T2 Duelist — Cedar Gale Asymmetric Left Shoulder Guard (sleek backward-swept wing fin)
    ring_t2d = make_smooth_ring(
        [(-32, -40), (-6, -52), (26, -44), (40, -14), (32, 16), (12, 34), (-14, 38), (-34, 24)],
        [2, 3, 3, 2, 3, 3, 2, 2],  # 20 smooth perimeter verts -> 320 tris
    )
    t2d_top = [(0.34, 0.0), (0.66, 0.5), (0.94, 3.5)]
    t2d_skirt = [
        (0.94, 3.5, 16, 0.0),
        (1.00, 9.0, 66, 2.5),
        (1.01, 24.0, 168, 4.5),
        (0.97, 40.0, 290, 3.0),
        (0.95, 54.0, 400, 1.5),
        (0.86, 62.0, 480, 0.0),
    ]
    def crest_t2d(x, z, depth):
        # Gentle sculpted crown hugging the deltoid slope smoothly (no upward perch)
        wing = 5.5 * np.clip((x - 2.0) / 36.0, 0.0, 1.0) * np.exp(-(((z + 10.0) / 26.0) ** 2))
        return wing * np.clip(1.0 - depth / 16.0, 0.0, 1.0)

    png_t2d = atlas_t2_duelist()
    tr, vt, sz = build_sculpted_pad(
        "t2_duelist_pad_l", 1, ring_t2d, t2d_top, t2d_skirt, crest_t2d, png_t2d,
        y_shift=-10.0, slope=0.28,
    )
    print(f"t2_duelist_pad_l: {tr} tris, {vt} verts, {sz:,} bytes")

    # 3. Rare Guardian — Sea-Gate Bulwark Wave-Crest Pauldrons (sculpted sea-steel + curling wave fin)
    ring_rg = make_smooth_ring(
        [(-34, -46), (-12, -60), (26, -58), (48, -32), (52, 0), (48, 32), (26, 58), (-12, 60), (-34, 46), (-38, 0)],
        [3, 3, 3, 3, 3, 3, 3, 3, 2, 2],  # 28 perimeter verts -> ~840 tris (well under 1200!)
    )
    rg_top = [(0.30, 0.0), (0.58, 0.5), (0.82, 1.5), (0.95, 4.0)]
    rg_skirt = [
        (0.95, 4.0, 16, 0.0),
        (1.02, 10.0, 70, 5.0),   # curling silver wave rim
        (1.04, 23.0, 165, 8.0),  # deep tide-slate upper plate
        (0.98, 30.0, 244, 4.0),  # luminous azure recessed channel!
        (1.06, 43.0, 322, 12.0), # broad wave-flared sea-steel skirt
        (1.02, 54.0, 412, 8.0),  # gilded & silver bottom bevel
        (0.88, 63.0, 480, 0.0),  # tucked saddle
    ]
    def crest_rg(x, z, depth):
        # Sculpted curling outer wave crest (+18 mm lift at outer crown, zero lift near head!)
        outer_curl = 18.0 * (np.clip((x - 2.0) / 48.0, 0.0, 1.0) ** 1.35) * np.exp(-((z / 38.0) ** 2))
        dorsal = 10.0 * np.exp(-((z / 15.0) ** 2)) * np.clip((x + 24.0) / 54.0, 0.0, 1.0)
        return (outer_curl + dorsal) * np.clip(1.0 - depth / 22.0, 0.0, 1.0)

    png_rg = atlas_rare_guardian()
    for d in (1, -1):
        name = f"rare_guard_pad_{'l' if d == 1 else 'r'}"
        tr, vt, sz = build_sculpted_pad(
            name, d, ring_rg, rg_top, rg_skirt, crest_rg, png_rg, uv_scale=(2.7, 2.9)
        )
        print(f"{name}: {tr} tris, {vt} verts, {sz:,} bytes")

    # 4. Rare Duelist — Tidewalker Frostleaf Mantle (swept organic leaf-blade wing on LeftShoulder)
    ring_rd = make_smooth_ring(
        [(-32, -40), (-2, -56), (32, -44), (48, -14), (36, 14), (14, 34), (-14, 38), (-34, 24)],
        [3, 3, 3, 3, 3, 3, 3, 3],  # 24 perimeter verts -> 432 tris
    )
    rd_top = [(0.32, 0.0), (0.62, 0.4), (0.85, 1.5), (0.95, 3.8)]
    rd_skirt = [
        (0.95, 3.8, 16, 0.0),
        (1.01, 10.0, 74, 4.0),
        (1.04, 24.0, 175, 7.0),
        (0.99, 40.0, 290, 4.5),
        (0.95, 54.0, 400, 2.0),
        (0.86, 62.0, 480, 0.0),
    ]
    def crest_rd(x, z, depth):
        # Swept frostleaf wing hugging the shoulder slope smoothly + crisp midrib
        wing = 9.0 * (np.clip((x - 4.0) / 44.0, 0.0, 1.0) ** 1.3) * np.exp(-(((z + 12.0) / 26.0) ** 2))
        midrib = 6.0 * np.exp(-(((z + 6.0) / 12.0) ** 2)) * np.clip((x + 22.0) / 56.0, 0.0, 1.0)
        return (wing + midrib) * np.clip(1.0 - depth / 20.0, 0.0, 1.0)

    png_rd = atlas_rare_duelist()
    tr, vt, sz = build_sculpted_pad(
        "rare_duelist_pad_l", 1, ring_rd, rd_top, rd_skirt, crest_rd, png_rd,
        uv_scale=(2.7, 2.9), y_shift=-10.0, slope=0.26,
    )
    print(f"rare_duelist_pad_l: {tr} tris, {vt} verts, {sz:,} bytes")


if __name__ == "__main__":
    build_all()
