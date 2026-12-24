"""What grows and lies on the Dusk Coast, set out in groups: a stone with grass at its foot, a drift of flowers, a bed of
pampas, the tide's own line of driftwood. An even sprinkle reads as noise; groups with bare ground between them read as
places, and leave the floor calm where he fights.

growth(layout) takes the island's fixed pieces and gives them back with everything loose laid out anew.
Pieces are [name, x, height, z, turn, size], as in layout.json.
"""
from math import atan2, cos, degrees, hypot, pi, sin
from pathlib import Path
import re
import numpy as np
import terrain as T
import compose

LOOSE = {"ReedTuft", "PearlDaisies", "SunPoppies", "DuneGrass", "Shingle", "CinderFan", "Driftwood"}
ROOT = Path(__file__).resolve().parents[3]
# pieces one must be able to walk round: how far from their middle they reach, at size 1
WIDE = {"FisherHouse": 3.4, "NetHouse": 3.0, "TideShrine": 2.6, "OldHall": 7.5, "SeaBreak": 2.1, "Dike": 2.0, "WreckBow": 3.0, "LintelRuin": 1.8, "SplitRail": 1.6,
        "WindPine": 0.7, "CliffPine": 0.7, "Bluff": 1.5, "Reef": 1.2, "Pier": 2.4, "FishingSkiff": 2.6, "BrokenKeel": 1.4, "BanditCanvas": 2.6, "MendingNet": 1.4,
        "WashLine": 2.0, "LanternLine": 2.4, "SeaArch": 11.0, "GraniteStep": 3.6, "GraniteStepB": 3.6, "GraniteStepC": 3.6, "PikeSentinel": 1.6, "TwinSentinel": 1.6, "OfferingTable": 2.0}
SOLID = {"LowPine": 0.34, "Reef": 0.80, "Crag": 1.15}  # new ones get a wall this wide (pack.gd)


def near(a, x, y):
    return float(a[int(round(np.clip(y, -4, 224))) + 4, int(round(np.clip(x, -4, 304))) + 4])


def spots():
    """Every place the story's scripts name: people, quest things, lanterns, trails. They stay clear."""
    found = set()
    for folder in ("scripts/story", "scripts/world", "region1"):
        for f in (ROOT / folder).glob("*.gd"):
            for m in re.finditer(r"Vector3\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\)", f.read_text(encoding="utf-8")):
                x, _, z = map(float, m.groups())
                if 10 < x < 304 and -210 < z < -3:
                    found.add((x, -z))
    return np.array(sorted(found))


class Bed:
    def __init__(self, fixed):
        self.r = np.random.default_rng(1225)
        self.out, self.walls = [], []
        self.keep = spots()
        self.solid = np.array([[p[1], -p[3], WIDE.get(p[0], 0.8) * float(np.max(p[5]))] for p in fixed])
        self.later = []
        # the drawn road's sights and lamps stand 3 to 7 m from its middle (tools/coast/roadside_bake.gd)
        text = (ROOT / "tools/coast/roadside_bake.gd").read_text(encoding="utf-8")
        line = np.array(T.route, float)
        leg = np.r_[0, np.cumsum(np.hypot(*np.diff(line, axis=0).T))]
        self.sights = []
        rows = [(float(a), float(b), 2.6) for a, b in re.findall(r'": \[([\d.]+), (-?[\d.]+), \[\[', text)]
        rows += [(float(a), float(b), 0.9) for a, b in re.findall(r"Vector2\(([\d.]+), (-?[\d.]+)\)", text)]
        for m, side, room in rows:
            k = min(int(np.searchsorted(leg, m, "right")) - 1, len(line) - 2)
            d = (line[k + 1] - line[k]) / (leg[k + 1] - leg[k])
            p = line[k] + d * (m - leg[k])
            self.sights.append((p[0] + d[1] * side, p[1] - d[0] * side, room))
        self.sights = np.array(self.sights)

    def block(self, circles):
        if circles:
            self.solid = np.vstack([self.solid, circles])

    def free(self, x, y, room=0.3, road=0.0):
        """Off the road and the camps' ground, not in the sea, a wall or somebody's place."""
        if not (6 < x < 298 and 3 < y < 206) or near(T.D, x, y) < 0.8:
            return False
        if near(T.trail, x, y) < 1.75 + room + road or near(T.road, x, y) < 2.75 + room + road or near(T.clears, x, y) < 8.4 + room:
            return False
        if 236 < x < 294 and y < 101 or 86 < x < 98 and 112 < y < 164:  # the quay; the shrine's stairs and court
            return False
        if np.any(np.hypot(self.keep[:, 0] - x, self.keep[:, 1] - y) < 1.5 + room):
            return False
        if np.any(np.hypot(self.sights[:, 0] - x, self.sights[:, 1] - y) < self.sights[:, 2] + room):
            return False
        return not np.any(np.hypot(self.solid[:, 0] - x, self.solid[:, 1] - y) < self.solid[:, 2] * 0.85 + room)

    def put(self, name, x, y, size=1.0, turn=None, room=0.12, sink=0.0):
        if not self.free(x, y, room):
            return False
        size *= self.r.uniform(0.86, 1.14)
        up = float(T.h(x, y)) - sink * size
        self.out.append([name, x, up, -y, self.r.uniform(0, 360) if turn is None else turn, size])
        if name in SOLID and size * SOLID[name] > 0.3:
            self.walls.append([x, up, -y, SOLID[name] * size, 1.6])
            self.solid = np.vstack([self.solid, [x, y, SOLID[name] * size]])
        return True

    def ring(self, x, y, near_, far, n):
        for a in np.arange(n) * 2 * pi / n + self.r.uniform(0, 6):
            d = self.r.uniform(near_, far)
            yield x + cos(a) * d, y + sin(a) * d

    # the groups
    def stones(self, x, y, big, grass, size=0.62):
        if not self.put(big, x, y, size, room=0.9 * size, sink=0.08):
            return
        for k, (u, v) in enumerate(self.ring(x, y, 1.15 * size + 0.1, 1.6 * size + 0.35, 6)):
            what = grass if k % 3 else "Pebbles"
            self.put(what, u, v, self.r.uniform(0.7, 1.15))
        u, v = x + self.r.uniform(-1, 1) * 1.7, y + self.r.uniform(-1, 1) * 1.7
        self.put("Shingle", u, v, self.r.uniform(0.6, 0.95))

    def drift(self, x, y, what, grass, n=9, long=1.9):
        a = self.r.uniform(0, pi)
        for k in range(n):
            s, w = self.r.normal(0, 0.5) * long, self.r.normal(0, 0.42)
            self.put(what if k % 4 else grass, x + cos(a) * s - sin(a) * w, y + sin(a) * s + cos(a) * w, self.r.uniform(0.75, 1.15))

    def bed(self, x, y, what="DuneGrass", n=7, wide=1.0):
        for k in range(n):
            a, d = self.r.uniform(0, 2 * pi), wide * np.sqrt(self.r.uniform(0, 1))
            self.put(what if k % 4 else "ReedTuft", x + cos(a) * d, y + sin(a) * d, self.r.uniform(0.8, 1.45) * (1.15 - 0.3 * d / wide))


def growth(layout):
    fixed = []
    for p in layout:
        p = list(p)
        if p[0] in LOOSE and not (p[2] < 0 and near(T.D, p[1], -p[3]) < 4):
            continue  # what lies in the surf stays
        fixed.append(p)
    r = np.random.default_rng(14)
    for p in fixed:
        x, y, D = p[1], -p[3], near(T.D, p[1], -p[3])
        if p[0] in ("WindPine", "CliffPine") and D < 13 and y > 52:
            p[0] = "LeaningPine"  # out over the water, away from the land
            gx = near(T.D, x + 3, y) - near(T.D, x - 3, y)
            gy = near(T.D, x, y + 3) - near(T.D, x, y - 3)
            p[4] = degrees(atan2(gy, -gx)) % 360
        if p[0] == "Bluff" and (x > 205 or D < 4):
            p[0] = "Crag"
        if p[0] == "Shingle":
            p[5] = float(np.max(p[5])) * 1.15
        if p[0] in ("WindPine", "CliffPine"):
            p[4] = r.uniform(0, 360)
    b = Bed(fixed)
    compose.vary(fixed)
    for lost in compose.settle(b, T.h):
        print("no room for", *lost)
    r = b.r
    centres = []

    def tries(n, apart, box, test):
        x0, y0, x1, y1 = box
        got = 0
        for _ in range(n * 40):
            if got == n:
                return
            x, y = r.uniform(x0, x1), r.uniform(y0, y1)
            if near(T.D, x, y) < 1.5 or not test(x, y) or not b.free(x, y, 0.35):
                continue
            if centres and min(hypot(x - u, y - v) - max(apart, w) for u, v, w in centres) < 0:
                continue
            centres.append((x, y, apart))
            got += 1
            yield x, y

    def road_edge(x, y, far=6.5):
        return min(near(T.trail, x, y) - 1.75, near(T.road, x, y) - 2.75) < far

    volcanic = lambda x, y: x > 208
    # along the roads first: these frame every step of the way
    for k, (x, y) in enumerate(tries(270, 2.7, (12, 10, 292, 205), road_edge)):
        gold = x > 140
        if volcanic(x, y):
            if k % 3 == 0:
                b.stones(x, y, "Crag", "ReedTuft", r.uniform(0.34, 0.5))
            else:
                b.put("CinderFan", x, y, r.uniform(0.8, 1.2), room=0.5)
                for u, v in b.ring(x, y, 0.9, 1.5, 4):
                    b.put(("ReedTuft", "Pebbles", "DuskBells")[int(r.integers(3))], u, v, 0.85)
        elif y < 52:
            if k % 3 == 0 and x > 64:
                b.bed(x, y, "ReedTuft", 4, 0.6)  # no boulders among the houses
            elif k % 3 == 0:
                b.stones(x, y, "Reef", "ReedTuft", r.uniform(0.42, 0.62))
            elif k % 3 == 1:
                b.bed(x, y, n=6, wide=0.8)
            else:
                b.put("Driftwood", x, y, r.uniform(0.9, 1.3), room=0.5)
                b.put("Pebbles", x + 0.7, y + 0.5)
                b.put("ReedTuft", x - 0.6, y + 0.4)
        else:
            kind = k % 5
            grass = "GoldTuft" if gold else "ReedTuft"
            if kind == 0:
                b.stones(x, y, "Reef" if gold else "Bluff", grass, r.uniform(0.36, 0.56))
            elif kind == 1:
                b.drift(x, y, "PearlDaisies" if y > 112 else "SunPoppies", grass)
            elif kind == 2:
                b.bed(x, y)
            elif kind == 3:
                b.drift(x, y, "DuskBells" if y > 100 else "PearlDaisies", grass, 7, 1.4)
            else:
                b.put("LowPine", x, y, r.uniform(0.9, 1.3), room=0.75)
                for u, v in b.ring(x, y, 0.8, 1.3, 5):
                    b.put(grass, u, v)
    # then the open land behind them, thinner
    for k, (x, y) in enumerate(tries(230, 4.7, (12, 52, 292, 205), lambda x, y: True)):
        gold, grass = x > 140, "GoldTuft" if x > 140 else "ReedTuft"
        if volcanic(x, y):
            b.put("CinderFan", x, y, r.uniform(0.9, 1.5), room=0.6)
            for u, v in b.ring(x, y, 1.1, 1.9, 4):
                b.put("CinderFan" if r.random() < 0.4 else "ReedTuft", u, v, 0.7)
        elif k % 4 == 0:
            b.stones(x, y, "Reef" if gold else "Bluff", grass, r.uniform(0.5, 0.85))
        elif k % 4 == 1:
            b.bed(x, y, n=10, wide=1.6)
        elif k % 4 == 2:
            b.drift(x, y, ("PearlDaisies", "SunPoppies", "DuskBells")[k % 3], grass, 12, 2.6)
        else:
            for u, v in b.ring(x, y, 0.2, 2.0, 7):
                b.put(grass, u, v, r.uniform(0.9, 1.3))
    # grass at the foot of what already stands
    for p in fixed:
        if p[0] in ("WindPine", "CliffPine", "LeaningPine", "Bluff", "LintelRuin", "TideStone", "SunStone", "MoonStone", "SplitRail") and p[1] < 215:
            size = float(np.max(p[5]))
            reach = WIDE.get(p[0], 0.8) * size
            for u, v in b.ring(p[1], -p[3], reach + 0.1, reach + 0.6, 4):
                b.put("GoldTuft" if p[1] > 140 else "ReedTuft", u, v, r.uniform(0.7, 1.1), room=-0.15)
    # and what the tide left, along the beaches
    shore = np.array(T.shore + T.shore[:1], float)
    for p, q in zip(shore, shore[1:]):
        for s in np.arange(0, np.hypot(*(q - p)), 2.6):
            x, y = p + (q - p) * s / np.hypot(*(q - p))
            g = np.array([near(T.D, x + 2, y) - near(T.D, x - 2, y), near(T.D, x, y + 2) - near(T.D, x, y - 2)])
            x, y = np.array([x, y]) + g / max(np.hypot(*g), 0.1) * r.uniform(2.2, 4.6)
            if T.beach[int(np.clip(y, 0, 224)) + 4, int(np.clip(x, 0, 304)) + 4] < 0.3 and y > 50:
                continue
            what = ("Driftwood", "Pebbles", "Shingle", "DuneGrass", "Pebbles")[int(r.integers(5))]
            b.put(what, x, y, r.uniform(0.8, 1.2))
            if r.random() < 0.4:
                b.put("ReedTuft", x + 0.6, y + 0.5, 0.9)
    return fixed + b.out, b.walls
