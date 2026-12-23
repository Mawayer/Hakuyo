"""Shared loader for hero.glb mesh, skin, baseColor texture, and precomputed UV maps."""
from pathlib import Path
import json
import struct
import numpy as np
from PIL import Image

BASE = Path(__file__).resolve().parents[1]
SRC = BASE / "stage/assets/characters/hero"
RAW_GLB = (SRC / "hero.glb").read_bytes()
_JSON_LEN = struct.unpack_from("<I", RAW_GLB, 12)[0]
GLTF = json.loads(RAW_GLB[20 : 20 + _JSON_LEN])
BIN_BUF = RAW_GLB[28 + _JSON_LEN :]


def read_accessor(idx: int) -> np.ndarray:
    a = GLTF["accessors"][idx]
    v = GLTF["bufferViews"][a["bufferView"]]
    dtype = {5121: "u1", 5123: "u2", 5125: "u4", 5126: "f4"}[a["componentType"]]
    comp = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
    offset = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(BIN_BUF, dtype=dtype, offset=offset, count=a["count"] * comp).reshape(a["count"], -1)


PRIM = GLTF["meshes"][0]["primitives"][0]
POS, UV, JOINTS_IDX, WEIGHTS = [
    read_accessor(PRIM["attributes"][k]) for k in ("POSITION", "TEXCOORD_0", "JOINTS_0", "WEIGHTS_0")
]
TRI = read_accessor(PRIM["indices"]).reshape(-1, 3)
JOINTS = [GLTF["nodes"][i]["name"] for i in GLTF["skins"][0]["joints"]]
BIND = np.linalg.inv(read_accessor(GLTF["skins"][0]["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1))
BASE_IMG = np.array(Image.open(SRC / "hero_Material_0_baseColor.png").convert("RGB"))
POS = (POS - [0, POS[:, 1].min(), 0]) * 1.2 / np.ptp(POS[:, 1])
