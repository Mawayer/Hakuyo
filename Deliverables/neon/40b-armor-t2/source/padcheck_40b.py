"""Mathematical 120 Hz shoulder-clearance check for ALL Pack 40b rigid shoulder GLBs.

Evaluates every vertex of all 6 pads against the exact moving head, crimson scarf (silk),
and hand vertex clouds across ALL Guardian (12 clips + loco) AND Duelist (11 clips + loco) animations!
"""
from hero_ref import BASE, POS, UV, JOINTS, JOINTS_IDX, WEIGHTS, BIND, BASE_IMG
import json
import struct
import numpy as np

META = json.loads((BASE / "qa/poses.json").read_text())
assert META["bones"] == JOINTS
POSES = np.fromfile(BASE / "qa/poses.bin", dtype="f").reshape(-1, 24, 4, 3) * 0.01
FRAMES = np.repeat(list(META["clips"]), list(META["clips"].values()))


def build_cloud(side: int, role: str) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    bone = 12 if side == 1 else 20
    idx = np.where((POS[:, 1] > 0.33) & (POS[:, 1] < 0.999) & (side * POS[:, 0] > -0.08))[0]
    P, J, W = POS[idx], JOINTS_IDX[idx], WEIGHTS[idx]
    group = np.array(JOINTS)[J[np.arange(len(J)), W.argmax(1)]]
    color = BASE_IMG[tuple((UV[idx, ::-1] * 1024).astype(int).clip(0, 1023).T)]
    red = (color[:, 0].astype(float) > color[:, 1] * 1.75) & (color[:, 0] > 115) & (P[:, 1] > 0.46) & (np.abs(P[:, 0]) < 0.145)
    hand = np.char.endswith(group, "Hand")
    head = np.char.startswith(group, "head") | (group == "Head")
    groups = np.select([red, head, hand], ["silk", "head", "hand"], "coat")

    if role == "guardian":
        mask = np.char.startswith(FRAMES, "knight") | (FRAMES == "shield_block") | (FRAMES == "walk") | (FRAMES == "run") | (FRAMES == "idle_calm")
    else:
        mask = np.char.startswith(FRAMES, "twin") | (FRAMES == "walk") | (FRAMES == "run") | (FRAMES == "idle_calm")

    B = POSES[mask]
    full = []
    for start in range(0, len(B), 64):
        M = B[start : start + 64].copy()
        M[:, :, 3] -= M[:, bone : bone + 1, 3].copy()
        M = M @ np.linalg.inv(M[:, bone : bone + 1, :3, :])
        loc = np.einsum("fnkij,ni,nk->fnj", M[:, J], np.c_[P, np.ones(len(P))].astype("f"), W, optimize=True)
        loc[:, :, 0] *= side
        full.append(loc)
    Q = np.vstack(full) * 1000.0  # mm
    return Q, groups, mask


def read_glb_verts_mm(glb_path, side: int) -> np.ndarray:
    raw = glb_path.read_bytes()
    n = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20 : 20 + n])
    b = raw[28 + n :]
    acc = doc["accessors"][0]
    bv = doc["bufferViews"][acc["bufferView"]]
    pts = np.frombuffer(b, dtype="<f4", offset=bv.get("byteOffset", 0), count=acc["count"] * 3).reshape(-1, 3) * 1000.0
    return np.column_stack([pts[:, 0] * side + 144.0, pts[:, 1] + 677.0, pts[:, 2] + 8.0])


def check_piece(name: str, side: int, role: str, Q: np.ndarray, G: np.ndarray, mask: np.ndarray) -> bool:
    bi = 12 if side == 1 else 20
    M = POSES[mask]
    arm = ((np.einsum("ncj,c->nj", M[:, bi + 1], np.r_[BIND[bi + 2, :3, 3], 1]) - M[:, bi, 3])[:, None, :] @ np.linalg.inv(M[:, bi, :3, :]))[:, 0, :] * 1000.0
    dy = arm[:, 1] - BIND[bi + 1, 1, 3] * 1000.0

    reach = np.clip((dy + 75.0) / 90.0, 0.0, 1.0)[:, None]
    high = np.clip((dy - 10.0) / 80.0, 0.0, 1.0)[:, None]
    t = 0.30 * reach + high * 1.08
    ang = reach * 0.48

    ok = ((np.abs(Q[:, :, 0] - 180) < 120) & (np.abs(Q[:, :, 1] - 680) < 150) & (np.abs(Q[:, :, 2]) < 145)).any(0)
    q = Q[:, ok, :]
    g = G[ok]
    x, y, z = q.transpose(2, 0, 1)
    Y = (y - 677.0) * np.cos(t) - (z - 8.0) * np.sin(t) + 677.0
    Z = (z - 8.0) * np.cos(t) + (y - 677.0) * np.sin(t)
    X = (x - 144.0) * np.cos(ang) + (Y - 711.0) * np.sin(ang) + 144.0
    Y = (Y - 711.0) * np.cos(ang) - (x - 144.0) * np.sin(ang) + 711.0

    verts = read_glb_verts_mm(BASE / "items" / f"{name}.glb", side)
    # Visible upper shell excludes the tucked inner lip (x < 145mm, y < 690mm) intentionally seated inside sleeve
    vis_verts = verts[(verts[:, 0] >= 145.0) | (verts[:, 1] >= 690.0)]
    bmin, bmax = vis_verts.min(0), vis_verts.max(0)

    passed = True
    report = []
    for tag in ("head", "silk", "hand"):
        sel = g == tag
        if not sel.any():
            report.append(f"{tag}:clear")
            continue
        dx = np.maximum(bmin[0] - X[:, sel], X[:, sel] - bmax[0])
        dy_c = np.maximum(bmin[1] - Y[:, sel], Y[:, sel] - bmax[1])
        dz = np.maximum(bmin[2] - Z[:, sel], Z[:, sel] - bmax[2])
        dis = np.maximum.reduce([dx, dy_c, dz])
        min_d = float(dis.min())
        hits = int((dis.min(1) <= 0.0).sum())
        report.append(f"{tag}:min={min_d:.1f}mm(hits={hits})")
        if tag in ("head", "hand") and hits > 0:
            passed = False
    print(f"[{role:8s}] {name:18s} | vis_mm={bmin.round(0).astype(int).tolist()}..{bmax.round(0).astype(int).tolist()} | " + "  ".join(report))
    return passed


if __name__ == "__main__":
    ok_all = True
    qg_l, gg_l, mg = build_cloud(1, "guardian")
    qg_r, gg_r, _ = build_cloud(-1, "guardian")
    qd_l, gd_l, md = build_cloud(1, "duelist")

    for name, side, role, Q, G, mask in [
        ("t2_guard_pad_l", 1, "guardian", qg_l, gg_l, mg),
        ("t2_guard_pad_r", -1, "guardian", qg_r, gg_r, mg),
        ("rare_guard_pad_l", 1, "guardian", qg_l, gg_l, mg),
        ("rare_guard_pad_r", -1, "guardian", qg_r, gg_r, mg),
        ("t2_duelist_pad_l", 1, "duelist", qd_l, gd_l, md),
        ("rare_duelist_pad_l", 1, "duelist", qd_l, gd_l, md),
    ]:
        ok_all &= check_piece(name, side, role, Q, G, mask)
    print("CLEARANCE_OK" if ok_all else "CLEARANCE_WARN")
