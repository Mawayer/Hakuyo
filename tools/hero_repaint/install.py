# Puts the repainted base colour into the hero: the extracted PNG Godot uses, the copy embedded
# in hero.glb (so the model's source matches), and the md5 in the PNG's .import (Godot's
# check for whether to re-extract the glb's image; md5 of the decoded RGB8 pixels).
#   python install.py <project_dir> <repainted.png>
import json, struct, hashlib, io, sys, re
import numpy as np
from PIL import Image

wt = sys.argv[1]
newpng = sys.argv[2]
hero = wt + "/assets/characters/hero/"
im = Image.open(newpng).convert("RGB")
buf = io.BytesIO(); im.save(buf, "PNG", optimize=True); png = buf.getvalue()
md5 = hashlib.md5(np.asarray(im).tobytes()).hexdigest()

d = open(hero + "hero.glb", "rb").read()
magic, ver, total = struct.unpack("<III", d[:12])
jl, jt = struct.unpack("<II", d[12:20]); assert jt == 0x4E4F534A
j = json.loads(d[20:20 + jl])
bl, bt = struct.unpack("<II", d[20 + jl:28 + jl]); assert bt == 0x004E4942
binb = d[28 + jl:28 + jl + bl]
a4 = lambda n: (n + 3) & ~3
img = j["images"][0]; bv = j["bufferViews"][img["bufferView"]]
off, old = bv.get("byteOffset", 0), bv["byteLength"]
assert off % 4 == 0
nxt = [b.get("byteOffset", 0) for b in j["bufferViews"] if b.get("byteOffset", 0) > off]
assert min(nxt) >= off + a4(old), "image not followed by padding"
delta = a4(len(png)) - a4(old)
newbin = binb[:off] + png + b"\0" * (a4(len(png)) - len(png)) + binb[off + a4(old):]
for b in j["bufferViews"]:
    if b.get("byteOffset", 0) > off:
        b["byteOffset"] = b["byteOffset"] + delta
bv["byteLength"] = len(png)
j["buffers"][0]["byteLength"] = len(newbin)
js = json.dumps(j, separators=(",", ":")).encode()
js += b" " * (a4(len(js)) - len(js))
newbin += b"\0" * (a4(len(newbin)) - len(newbin))
out = struct.pack("<III", magic, ver, 12 + 8 + len(js) + 8 + len(newbin)) + struct.pack("<II", len(js), 0x4E4F534A) + js \
    + struct.pack("<II", len(newbin), 0x004E4942) + newbin
open(hero + "hero.glb", "wb").write(out)
open(hero + "hero_Material_0_baseColor.png", "wb").write(png)
imp = hero + "hero_Material_0_baseColor.png.import"
t = open(imp, newline="").read()
t2 = re.sub(r'"md5": "[0-9a-f]{32}"', '"md5": "%s"' % md5, t)
assert t2 != t
open(imp, "w", newline="").write(t2)
print("png", len(png), "md5", md5, "glb", len(d), "->", len(out), "delta", delta)
