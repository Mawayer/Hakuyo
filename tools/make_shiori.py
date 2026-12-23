"""Shiori for the fights: pack 43's body (white hood, teal skirt), with the clips of the old companion.

    python tools/make_shiori.py <old shrine_maiden.glb>

Both models are on the same 24 bones with the same axes, so a clip's turns carry over as they are; only the hips'
height is moved across (the old rig was in centimetres). Afterwards import, then bake her walking clips:
tools/godot.ps1 --headless -- --bake-clips
"""
import json, struct, sys

OUT = "assets/characters/shrine_maiden/shrine_maiden.glb"
SIZE = {5126: 4, 5123: 2, 5121: 1, 5125: 4}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def load(path):
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[28 + n:]


def raw(doc, data, i):
    a = doc["accessors"][i]
    v = doc["bufferViews"][a["bufferView"]]
    at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    assert "byteStride" not in v
    return data[at:at + a["count"] * WIDE[a["type"]] * SIZE[a["componentType"]]]


def main():
    body, body_bin = load("npcs/shiori.glb")
    old, old_bin = load(sys.argv[1])
    out = bytearray()
    views, accs = [], []

    def put(doc, data, i, scale=1.0):
        a = {k: v for k, v in doc["accessors"][i].items() if k not in ("bufferView", "byteOffset")}
        chunk = raw(doc, data, i)
        if scale != 1.0:
            f = struct.unpack("<%df" % (len(chunk) // 4), chunk)
            chunk = struct.pack("<%df" % len(f), *[x * scale for x in f])
            for k in ("min", "max"):
                if k in a:
                    a[k] = [x * scale for x in a[k]]
        view(chunk)
        a["bufferView"] = len(views) - 1
        accs.append(a)
        return len(accs) - 1

    def view(chunk):
        while len(out) % 4:
            out.append(0)
        views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(chunk)})
        out.extend(chunk)

    prim = body["meshes"][0]["primitives"][0]
    prim["attributes"] = {k: put(body, body_bin, v) for k, v in prim["attributes"].items()}
    prim["indices"] = put(body, body_bin, prim["indices"])
    prim["material"] = 0
    skin = body["skins"][0]
    skin["inverseBindMatrices"] = put(body, body_bin, skin["inverseBindMatrices"])
    nodes = body["nodes"]
    far = next(i for i, n in enumerate(nodes) if n["name"] == "shiori_far")
    for n in nodes:
        if far in n.get("children", []):
            n["children"].remove(far)
    nodes[far] = {"name": "unused"}
    by_name = {n["name"]: i for i, n in enumerate(nodes)}
    scale = next(n for n in old["nodes"] if n["name"] == "Armature")["scale"][0]
    anims = []
    for a in old["animations"]:
        channels, samplers = [], []
        for c in a["channels"]:
            bone = old["nodes"][c["target"]["node"]]["name"]
            path = c["target"]["path"]
            if path != "rotation" and not (path == "translation" and bone == "Hips"):
                continue
            s = a["samplers"][c["sampler"]]
            samplers.append({"input": put(old, old_bin, s["input"]), "interpolation": s.get("interpolation", "LINEAR"),
                             "output": put(old, old_bin, s["output"], scale if path == "translation" else 1.0)})
            channels.append({"sampler": len(samplers) - 1, "target": {"node": by_name[bone], "path": path}})
        anims.append({"name": a["name"], "channels": channels, "samplers": samplers})
    view(open("npcs/tex/shiori.png", "rb").read())
    doc = {"asset": {"version": "2.0"}, "scene": 0, "scenes": body["scenes"], "nodes": nodes, "skins": [skin],
           "meshes": [body["meshes"][0]], "animations": anims, "accessors": accs, "bufferViews": views,
           "images": [{"name": "Image_0", "mimeType": "image/png", "bufferView": len(views) - 1}],
           "samplers": [{}], "textures": [{"sampler": 0, "source": 0}],
           "materials": [{"name": "shiori", "doubleSided": True, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0}}]}
    while len(out) % 4:
        out.append(0)
    doc["buffers"] = [{"byteLength": len(out)}]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(OUT, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(out)))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(out), 0x004E4942) + bytes(out))


main()
