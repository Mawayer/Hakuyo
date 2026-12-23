"""Export portable byte-verified inspection GLBs into looks/ (exact 24-bone rig & 44 clips preserved)."""
from copy import deepcopy
import io
import json
import shutil
import struct
import numpy as np
from PIL import Image
from hero_ref import BASE, RAW_GLB, GLTF, BIN_BUF, BASE_IMG

LOOKS = BASE / "looks"
ITEMS = BASE / "items"
STAGE_KIT = BASE / "stage/kit"
LOOKS.mkdir(exist_ok=True)
STAGE_KIT.mkdir(parents=True, exist_ok=True)


def chunk(tag: bytes, payload: bytes, pad: bytes) -> bytes:
    payload += pad * ((-len(payload)) % 4)
    return struct.pack("<I4s", len(payload), tag) + payload


def export_body_glb(label: str, composed_rgb: np.ndarray | None) -> None:
    gg = deepcopy(GLTF)
    img_view_idx = gg["images"][0]["bufferView"]
    v = gg["bufferViews"][img_view_idx]
    start = v["byteOffset"]
    end = start + v["byteLength"]
    end += (-end) % 4

    if composed_rgb is None:
        result = RAW_GLB
        expected = BASE_IMG
    else:
        stream = io.BytesIO()
        Image.fromarray(composed_rgb).save(stream, "PNG")
        png = stream.getvalue()
        v["byteLength"] = len(png)
        png += bytes((-len(png)) % 4)
        binary = BIN_BUF[:start] + png + BIN_BUF[end:]
        delta = len(binary) - len(BIN_BUF)
        for view in gg["bufferViews"]:
            if view.get("byteOffset", 0) >= end:
                view["byteOffset"] += delta
        gg["buffers"][0]["byteLength"] = len(binary)
        gg["images"][0]["name"] = f"{label}_albedo"
        chunks = chunk(b"JSON", json.dumps(gg, separators=(",", ":")).encode(), b" ") + chunk(b"BIN\0", binary, b"\0")
        result = struct.pack("<4sII", b"glTF", 2, len(chunks) + 12) + chunks
        expected = composed_rgb

    out_path = LOOKS / f"{label}.glb"
    out_path.write_bytes(result)

    # Byte-verify every non-image bufferView, skin, accessor, and animation against source hero.glb!
    raw = out_path.read_bytes()
    nn = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20 : 20 + nn])
    b = raw[28 + nn :]
    for i, view in enumerate(doc["bufferViews"]):
        src_v = GLTF["bufferViews"][i]
        subset = b[view.get("byteOffset", 0) : view.get("byteOffset", 0) + view["byteLength"]]
        if i == img_view_idx:
            assert np.array_equal(np.array(Image.open(io.BytesIO(subset)).convert("RGB")), expected)
        else:
            src_sub = BIN_BUF[src_v.get("byteOffset", 0) : src_v.get("byteOffset", 0) + src_v["byteLength"]]
            assert subset == src_sub, f"BufferView {i} mutated in {label}"
    assert doc["skins"] == GLTF["skins"]
    assert doc["accessors"] == GLTF["accessors"]
    assert doc["animations"] == GLTF["animations"]
    print(f"looks/{label}.glb: {len(result):,} bytes | {len(GLTF['bufferViews']) - 1} non-image views byte-identical")


def compose(patches: list[str]) -> np.ndarray:
    tex = BASE_IMG.copy()
    for name in patches:
        p = np.array(Image.open(ITEMS / f"{name}.png").convert("RGBA"))
        sel = p[:, :, 3] > 0
        tex[sel] = p[:, :, :3][sel]
    return tex


if __name__ == "__main__":
    # Stage kit runtime files into isolated stage/kit/
    for fname in [
        "t2_guardian_armor.png", "t2_guardian_boots.png",
        "t2_duelist_armor.png", "t2_duelist_boots.png",
        "rare_guardian_armor.png", "rare_duelist_armor.png",
        "armor_kit.gd", "rarity_leaves.gdshader",
    ]:
        shutil.copy2(ITEMS / fname, STAGE_KIT / fname)

    # Export portable body-inspection GLBs (matching 40a's looks/ convention)
    export_body_glb("castaway", None)
    export_body_glb("t2_guardian_armor", compose(["t2_guardian_armor"]))
    export_body_glb("t2_guardian_boots", compose(["t2_guardian_boots"]))
    export_body_glb("t2_guardian_set", compose(["t2_guardian_armor", "t2_guardian_boots"]))
    export_body_glb("t2_duelist_armor", compose(["t2_duelist_armor"]))
    export_body_glb("t2_duelist_boots", compose(["t2_duelist_boots"]))
    export_body_glb("t2_duelist_set", compose(["t2_duelist_armor", "t2_duelist_boots"]))
    export_body_glb("rare_guardian_sea_gate_bulwark", compose(["rare_guardian_armor"]))
    export_body_glb("rare_guardian_with_t2_boots", compose(["rare_guardian_armor", "t2_guardian_boots"]))
    export_body_glb("rare_duelist_tidewalker_haori", compose(["rare_duelist_armor"]))
    export_body_glb("rare_duelist_with_t2_boots", compose(["rare_duelist_armor", "t2_duelist_boots"]))
    print("All 11 looks/*.glb exported and byte-verified.")
