"""Gives Tide Cave's caster and summoner their own heads (D196), so they are told apart by outline alone.

    python tools/make_cultist_heads.py

Both share the melee cultist's body. This starts from that body every time (assets/characters/monster/monster.glb),
so running it again changes nothing. It writes only the mesh and the texture inside cultist_caster.glb and
cultist_summoner.glb: skeleton, skin and animations stay as they are, byte for byte.

  caster    the hood itself is pulled up tall, and forks into two peaks
  summoner  a bell frame stands on the hood: two posts, two crossed beams with raised ends, a bell in the middle and one
            at each end, so it is as wide from the side as from the front

A cultist may have 8,000 triangles (docs/PERF_BUDGET.md) and the body has just that many, so what a head adds is
first taken from the robe, where merging two corners moves the cloth least.
Afterwards: tools/godot.ps1 --headless --import. Needs numpy and Pillow.
"""
import heapq
import io
import json
import math
import os
import struct

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "characters")
MOST = 8000
ATTRS = {"POSITION": (np.float32, 3), "NORMAL": (np.float32, 3), "TEXCOORD_0": (np.float32, 2), "JOINTS_0": (np.uint8, 4), "WEIGHTS_0": (np.float32, 4)}


# ---------------------------------------------------------------- the file
def read(name):
    raw = open(os.path.join(ROOT, name, name + ".glb"), "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    return json.loads(raw[20:20 + n]), raw[28 + n:]


def view(doc, data, index):
    v = doc["bufferViews"][index]
    at = v.get("byteOffset", 0)
    return data[at:at + v["byteLength"]]


class Body:
    """A skinned mesh as plain arrays. Corners on a texture seam appear once per side, as in the file."""

    def __init__(self, doc, data):
        prim = doc["meshes"][0]["primitives"][0]
        self.a = {}
        for key, (kind, width) in ATTRS.items():
            self.a[key] = np.frombuffer(view(doc, data, doc["accessors"][prim["attributes"][key]]["bufferView"]), kind).reshape(-1, width).copy()
        self.tris = np.frombuffer(view(doc, data, doc["accessors"][prim["indices"]]["bufferView"]), np.uint16).reshape(-1, 3).astype(int)
        self.names = [doc["nodes"][i]["name"] for i in doc["skins"][0]["joints"]]

    @property
    def p(self):
        return self.a["POSITION"]

    def spots(self):
        """For every corner, the number of the place it is at: the same for both sides of a seam."""
        seen = {}
        return np.array([seen.setdefault(tuple(q), len(seen)) for q in np.round(self.p, 5).tolist()])

    def add(self, points, normals, uvs, tris, joint):
        n = len(self.p)
        k = len(points)
        new = {"POSITION": points, "NORMAL": normals, "TEXCOORD_0": uvs,
               "JOINTS_0": np.tile([self.names.index(joint), 0, 0, 0], (k, 1)), "WEIGHTS_0": np.tile([1.0, 0, 0, 0], (k, 1))}
        for key, (kind, _w) in ATTRS.items():
            self.a[key] = np.vstack([self.a[key], np.asarray(new[key], kind)])
        self.tris = np.vstack([self.tris, np.asarray(tris, int) + n])

    def tidy(self):
        """Drops corners no triangle uses."""
        used = np.unique(self.tris)
        to = np.full(len(self.p), -1)
        to[used] = np.arange(len(used))
        self.a = {k: v[used] for k, v in self.a.items()}
        self.tris = to[self.tris]

    def smooth(self, where):
        """New normals for the corners in `where`, from the triangles around each place."""
        spot = self.spots()
        t = self.p[self.tris]
        face = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
        total = np.zeros((spot.max() + 1, 3))
        for c in range(3):
            np.add.at(total, spot[self.tris[:, c]], face)
        total /= np.maximum(np.linalg.norm(total, axis=1, keepdims=True), 1e-12)
        self.a["NORMAL"][where] = total[spot[where]].astype(np.float32)


def write(name, doc, data, body, image):
    """The mesh and the texture are replaced; everything else is copied."""
    prim = doc["meshes"][0]["primitives"][0]
    new = {}
    for key, (kind, _w) in ATTRS.items():
        acc = doc["accessors"][prim["attributes"][key]]
        acc["count"] = len(body.p)
        new[acc["bufferView"]] = body.a[key].astype(kind).tobytes()
        if key == "POSITION":
            acc["min"], acc["max"] = [float(x) for x in body.p.min(0)], [float(x) for x in body.p.max(0)]
    acc = doc["accessors"][prim["indices"]]
    acc["count"] = body.tris.size
    new[acc["bufferView"]] = body.tris.astype(np.uint16).tobytes()
    if image is not None:
        png = io.BytesIO()
        image.save(png, "PNG", optimize=True)
        new[doc["images"][0]["bufferView"]] = png.getvalue()
    out = bytearray()
    for i, v in enumerate(doc["bufferViews"]):
        part = new.get(i, view(doc, data, i))
        out += b"\0" * (-len(out) % 4)
        v["byteOffset"], v["byteLength"] = len(out), len(part)
        out += part
    out += b"\0" * (-len(out) % 4)
    doc["buffers"][0]["byteLength"] = len(out)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(os.path.join(ROOT, name, name + ".glb"), "wb") as f:
        f.write(b"glTF" + struct.pack("<II", 2, 28 + len(text) + len(out)))
        f.write(struct.pack("<I", len(text)) + b"JSON" + text + struct.pack("<I", len(out)) + b"BIN\0" + out)


# ---------------------------------------------------------------- triangles
def thin(body, target, top):
    """Merges corners of the cloth below height `top` into a neighbour, flattest places first, until `target` triangles are left."""
    p = body.p.astype(float)
    tris = [tuple(t) for t in body.tris]
    alive = [True] * len(tris)
    around = [set() for _ in p]
    for i, t in enumerate(tris):
        for v in t:
            around[v].add(i)
    spot = body.spots()
    seam = np.bincount(spot)[spot] > 1  # both sides of a seam would have to move together: leave them
    bones = np.zeros((len(p), len(body.names)))
    for c in range(4):
        np.add.at(bones, (np.arange(len(p)), body.a["JOINTS_0"][:, c]), body.a["WEIGHTS_0"][:, c])

    def normal(t):
        n = np.cross(p[t[1]] - p[t[0]], p[t[2]] - p[t[0]])
        return n, np.linalg.norm(n)

    def best(v):
        """The neighbour `v` can go to with the least change, and how much that is; None if there is none."""
        mine = [tris[i] for i in around[v]]
        ring = {}
        for t in mine:
            for u in t:
                if u != v:
                    ring[u] = ring.get(u, 0) + 1
        if len(mine) < 3 or any(k != 2 for k in ring.values()):
            return None  # on an edge of the cloth
        planes = []
        for t in mine:
            n, size = normal(t)
            if size > 1e-12:
                planes.append((n / size, p[t[0]]))
        found = None
        for u in ring:
            if len((set(x for i in around[u] for x in tris[i]) & set(ring)) - {u}) != 2:
                continue  # the cloth would fold onto itself
            off = max(abs(float(np.dot(n, p[u] - at))) for n, at in planes)
            cost = off + 0.02 * float(np.abs(bones[u] - bones[v]).sum()) + 0.01 * float(np.linalg.norm(p[u] - p[v]))
            if found and cost >= found[0]:
                continue
            fine = True
            for t in mine:
                if u in t:
                    continue
                n0, s0 = normal(t)
                n1, s1 = normal(tuple(u if x == v else x for x in t))
                if s1 < 1e-9 or float(np.dot(n0, n1)) < 0.8 * s0 * s1:
                    fine = False
                    break
            if fine:
                found = (cost, u)
        return found

    left = len(tris)
    heap = []
    for v in range(len(p)):
        if not seam[v] and p[v][1] < top and around[v]:
            b = best(v)
            if b:
                heapq.heappush(heap, (b[0], v, b[1]))
    while left > target:
        cost, v, u = heapq.heappop(heap)
        if not around[v]:
            continue
        b = best(v)
        if b is None:
            continue
        if b[0] > cost + 1e-9 or b[1] != u:  # its surroundings changed: queue it again at today's price
            heapq.heappush(heap, (b[0], v, b[1]))
            continue
        for i in list(around[v]):
            t = tris[i]
            for x in t:
                around[x].discard(i)
            if u in t:
                alive[i] = False
                left -= 1
            else:
                tris[i] = tuple(u if x == v else x for x in t)
                for x in tris[i]:
                    around[x].add(i)
    body.tris = np.array([t for t, ok in zip(tris, alive) if ok])
    body.tidy()
    return cost


def refine(body, shape, longest, room):
    """Halves edges that `shape` (corners -> new places) would stretch beyond `longest`, for at most `room` new triangles."""
    while room > 0:
        spot = body.spots()
        q = shape(body)
        lift = np.linalg.norm(q - body.p, axis=1) > 0.004
        length = {}
        for t in body.tris[lift[body.tris].any(axis=1)]:
            for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
                length[tuple(sorted((spot[a], spot[b])))] = float(np.linalg.norm(q[a] - q[b]))
        edge = max(length, key=length.get)
        if length[edge] < longest:
            return
        made, out = {}, []
        near = (spot[body.tris] == edge[0]).any(axis=1) & (spot[body.tris] == edge[1]).any(axis=1)
        for t in body.tris[near]:
            for c in range(3):
                a, b, z = t[c], t[(c + 1) % 3], t[(c + 2) % 3]
                if tuple(sorted((spot[a], spot[b]))) == edge:
                    key = tuple(sorted((a, b)))
                    if key not in made:
                        made[key] = len(body.p)
                        for k, (kind, _w) in ATTRS.items():
                            mid = (body.a[k][a].astype(float) + body.a[k][b]) / 2
                            if k == "NORMAL":
                                mid /= max(np.linalg.norm(mid), 1e-9)
                            if k == "JOINTS_0":
                                mid = body.a[k][a]
                            if k == "WEIGHTS_0":
                                mid = body.a[k][a]  # the peaks move with the head alone; see caster()
                            body.a[k] = np.vstack([body.a[k], np.asarray([mid], kind)])
                    m = made[key]
                    out += [(a, m, z), (m, b, z)]
                    room -= 1
                    break
        body.tris = np.vstack([body.tris[~near], np.array(out)])


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- the caster
RISE = 0.12         # the whole hood grows this much taller,
RISE_FOOT = (0.17, 0.2)  # over a foot this wide and deep (half of it),
PEAK = 0.25         # and its top forks into two peaks this tall
PEAK_AT = 0.08     # each to the side
PEAK_BACK = -0.03   # and back from the middle of the head
PEAK_FOOT = (0.085, 0.13)
PEAK_OUT = 0.07     # how far a tip bends out
PEAK_LEAN = 0.07    # and back


def caster(body, image):
    pixels = np.asarray(image.convert("L")).astype(float)
    size = len(pixels)

    def shape(b):
        uv = np.clip((b.a["TEXCOORD_0"] * size).astype(int), 0, size - 1)
        cloth = pixels[uv[:, 1], uv[:, 0]] < 110  # not the skull, which is close under it
        q = b.p.astype(float).copy()
        top = step(b.p[:, 1], 0.93, 1.06) * cloth
        far = np.hypot(b.p[:, 0] / RISE_FOOT[0], (b.p[:, 2] - PEAK_BACK) / RISE_FOOT[1])
        rise = np.clip(1.0 - far, 0.0, 1.0) ** 0.8 * top
        q[:, 1] += RISE * rise
        q[:, 0] *= 1.0 - 0.18 * rise  # narrower as it rises
        for side in (-1.0, 1.0):
            d = np.hypot((b.p[:, 0] - side * PEAK_AT) / PEAK_FOOT[0], (b.p[:, 2] - PEAK_BACK) / PEAK_FOOT[1])
            up = np.clip(1.0 - d, 0.0, 1.0) ** 1.25 * top
            q[:, 1] += PEAK * up
            q[:, 0] += side * PEAK_OUT * up ** 1.4
            q[:, 2] -= PEAK_LEAN * up ** 1.6
        return q

    refine(body, shape, 0.045, 520)
    q = shape(body)
    moved = np.linalg.norm(q - body.p, axis=1) > 0.0005
    body.a["POSITION"] = q.astype(np.float32)
    body.smooth(moved)
    return image


# ---------------------------------------------------------------- the summoner
class Kit:
    """Simple solids, all with rounded normals, coloured from two swatches painted into a free corner of the texture."""

    def __init__(self):
        self.p, self.n, self.uv, self.t = [], [], [], []

    def _ring(self, points, normals, uvs):
        first = len(self.p)
        self.p += points
        self.n += normals
        self.uv += uvs
        return first

    def tube(self, path, wide, sides, swatch):
        """A bar along `path` ([x, y, z] points), `wide` = its half width and height at each point."""
        path = np.array(path, float)
        rings = []
        flat = [0, 0, 1.0] if abs(path[-1][2] - path[0][2]) < 0.01 else [1.0, 0, 0]
        for i, at in enumerate(path):
            along = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
            along /= np.linalg.norm(along)
            side = np.cross(along, flat)
            side = side / np.linalg.norm(side)
            deep = np.cross(side, along)
            w, h = wide[i]
            pts, nrm, uvs = [], [], []
            for k in range(sides + 1):
                a = math.tau * k / sides + math.pi / sides
                out = side * math.cos(a) / w + deep * math.sin(a) / h
                pts.append(at + side * math.cos(a) * w + deep * math.sin(a) * h)
                nrm.append(out / np.linalg.norm(out))
                uvs.append(swatch(0.5 - 0.5 * nrm[-1][1], k / sides))
            rings.append(self._ring(pts, nrm, uvs))
        for a, b in zip(rings, rings[1:]):
            for k in range(sides):
                self.t += [(a + k, b + k, b + k + 1), (a + k, b + k + 1, a + k + 1)]
        for ring, at, sign in ((rings[0], path[0], -1), (rings[-1], path[-1], 1)):
            c = self._ring([at], [(path[1] - path[0] if sign < 0 else path[-1] - path[-2]) * sign / np.linalg.norm(path[1] - path[0])], [swatch(0.4, 0.5)])
            for k in range(sides):
                self.t.append((c, ring + k + 1, ring + k) if sign < 0 else (c, ring + k, ring + k + 1))

    def bell(self, top, size, sides, swatch):
        """A temple bell hanging from `top`, `size` tall."""
        line = [(0.0, 0.0), (0.26, 0.02), (0.36, 0.14), (0.39, 0.55), (0.43, 0.8), (0.5, 0.94), (0.5, 1.0), (0.36, 1.0), (0.0, 0.86)]
        rings = []
        for i, (r, d) in enumerate(line):
            a, b = line[max(i - 1, 0)], line[min(i + 1, len(line) - 1)]
            slope = np.array([b[1] - a[1], b[0] - a[0]])
            slope /= max(np.linalg.norm(slope), 1e-9)
            pts, nrm, uvs = [], [], []
            for k in range(sides + 1):
                a = math.tau * k / sides
                pts.append(np.array(top) + size * np.array([r * math.cos(a), -d, r * math.sin(a)]))
                nrm.append(np.array([slope[0] * math.cos(a), slope[1], slope[0] * math.sin(a)]) if i else np.array([0, 1.0, 0]))
                uvs.append(swatch(0.92 if i >= 7 else d * 0.75 - (0.25 if i in (3, 5) else 0.0), k / sides))
            rings.append(self._ring(pts, nrm, uvs))
        for i, (a, b) in enumerate(zip(rings, rings[1:])):
            for k in range(sides):
                if i > 0:
                    self.t.append((a + k, a + k + 1, b + k + 1))
                if i < len(line) - 2:
                    self.t.append((a + k, b + k + 1, b + k))


def summoner(body, image):
    # a free corner of the texture, checked below: left half lacquered wood, right half bronze, each light to dark
    at, wide = (216, 2), 44
    size = image.width
    uv = body.a["TEXCOORD_0"] * size
    t = uv[body.tris]
    lo, hi = t.min(1), t.max(1)
    clear = (hi[:, 0] < at[0]) | (lo[:, 0] > at[0] + wide) | (hi[:, 1] < at[1]) | (lo[:, 1] > at[1] + wide)
    assert clear.all(), "the colour swatches would cover the robe's texture"
    image = image.copy()
    ramps = [[(116, 78, 66), (74, 46, 46), (38, 25, 32)], [(246, 206, 120), (178, 118, 56), (84, 50, 44)]]
    for y in range(wide):
        for x in range(wide):
            ramp = ramps[0 if x < wide // 2 else 1]
            u = y / (wide - 1) * 2
            a, b = ramp[int(min(u, 1.999))], ramp[int(min(u, 1.999)) + 1]
            image.putpixel((at[0] + x, at[1] + y), tuple(round(a[c] + (b[c] - a[c]) * (u - int(min(u, 1.999)))) for c in range(3)))

    def swatch(half):
        return lambda dark, _round: ((at[0] + wide * (0.25 + 0.5 * half)) / size, (at[1] + 3 + (wide - 6) * min(max(dark, 0.0), 1.0)) / size)

    wood, bronze = swatch(0), swatch(1)
    kit = Kit()
    z = -0.02
    for s in (-1.0, 1.0):
        kit.tube([[s * 0.15, 1.0, z], [s * 0.195, 1.13, z], [s * 0.205, 1.4, z]], [(0.022, 0.026), (0.022, 0.026), (0.019, 0.023)], 6, wood)
    for x, y in ((1.0, 0.0), (0.0, 1.0)):
        bar = [(-0.36, 1.47), (-0.27, 1.418), (-0.12, 1.4), (0.12, 1.4), (0.27, 1.418), (0.36, 1.47)]
        kit.tube([[x * d, h, z + y * d] for d, h in bar],
                 [(0.02, 0.026), (0.028, 0.034), (0.026, 0.032), (0.026, 0.032), (0.028, 0.034), (0.02, 0.026)], 5, wood)
        for s in (-0.3, 0.3):
            kit.tube([[x * s, 1.43, z + y * s], [x * s + 0.0001, 1.34, z + y * s]], [(0.006, 0.006)] * 2, 3, wood)
            kit.bell([x * s, 1.35, z + y * s], 0.115, 6, bronze)
    kit.bell([0, 1.385, z], 0.2, 9, bronze)
    body.add(np.array(kit.p), np.array(kit.n), np.array(kit.uv), kit.t, "Head")
    return image


def main():
    for name, head in (("cultist_caster", caster), ("cultist_summoner", summoner)):
        body = Body(*read("monster"))
        doc, data = read(name)
        image = Image.open(io.BytesIO(view(doc, data, doc["images"][0]["bufferView"]))).convert("RGB")
        painted = head(body, image)
        extra = len(body.tris) - MOST
        moved = thin(body, MOST, 0.62) if extra > 0 else 0.0
        write(name, doc, data, body, None if painted is image else painted)
        print("%s: %d triangles, %d corners; the head took %d, freed from the robe by moving it %.1f mm at most" % (
            name, len(body.tris), len(body.p), extra, moved * 1000))


main()
