"""Where people's things stand: the village's wells and racks, field walls, signposts where the ways part, and the
little stone watchers beside the road. Also gives the paved places stones of more than one cut."""
from math import cos, hypot, pi, radians, sin

# what one cannot walk through: pillars across the piece, (how far to each side, radius, height)
STOPS = {"Well": ([0], 0.92, 1.2), "Rubble": ([-0.75, 0, 0.75], 0.34, 0.8), "Firewood": ([-0.45, 0.45], 0.48, 1.0), "Bench": ([-0.45, 0, 0.45], 0.24, 0.6),
         "FishRack": ([-0.95, -0.3, 0.3, 0.95], 0.26, 1.4), "Jizo": ([0], 0.26, 1.0), "Signpost": ([0], 0.22, 1.7)}
ROOM = {"Well": 1.25, "Rubble": 1.0, "Firewood": 0.95, "Bench": 0.8, "FishRack": 1.2, "Jizo": 0.35, "Signpost": 0.4}
# name, x, y (north), turn; each goes to the nearest free ground within 3 m, or not at all
THINGS = [
    # the village
    ("Well", 96.4, 28.7, 20), ("Bench", 89.2, 28.1, 180), ("Firewood", 106.5, 36, 90), ("Firewood", 74.5, 25, 90), ("FishRack", 103.4, 51.8, 10), ("FishRack", 99.6, 46.2, 24),
    ("FishRack", 75.5, 46, 80), ("Bench", 114, 36, 180), ("Signpost", 81.9, 34.9, 0), ("Firewood", 86, 21, 0), ("Bench", 70, 31.5, 0), ("Jizo", 118.6, 28.4, 0), ("Jizo", 119.3, 28.2, -8),
    # where the ways part
    ("Signpost", 60.8, 80.5, 0), ("Signpost", 57.2, 92, 0), ("Signpost", 85.6, 140.6, 0), ("Signpost", 185.4, 153, 0), ("Signpost", 246, 151, 0), ("Signpost", 95.5, 109, 0),
    # the watchers: on the beach road, before the stairs, in the forest, at the stones, on the black coast
    ("Jizo", 53.2, 71.8, 90), ("Jizo", 53, 72.8, 84), ("Jizo", 53.2, 73.8, 98), ("Jizo", 86.5, 113.6, 0), ("Jizo", 85.6, 113.7, 6), ("Jizo", 97.6, 113.5, 0),
    ("Jizo", 110, 151.5, 0), ("Jizo", 111, 151.8, -10), ("Jizo", 142, 158.5, 180), ("Jizo", 170, 156.5, 0), ("Jizo", 171, 156.2, 8), ("Jizo", 205, 160.5, 180), ("Jizo", 252.6, 126, -90), ("Jizo", 252.7, 125, -84),
    # field walls: along the beach road, the meadow and the plateau
    *[("Rubble", 67.8 - 0.05 * k, 57 + 2.0 * k, 91) for k in range(4)], *[("Rubble", 74 + 0.1 * k, 97 + 2.0 * k, 87) for k in range(4)],
    *[("Rubble", 104 + 2.0 * k, 141.2 + 0.7 * k, 19) for k in range(4)], *[("Rubble", 149 + 2.0 * k, 163.4 + 0.5 * k, 14) for k in range(4)], *[("Rubble", 178 + 2.05 * k, 153.6, 0) for k in range(4)],
]


def vary(fixed):
    """Paving, treads and sea wall in several cuts; a wall is drawn only where nothing stands against it."""
    walls = [(p[1], -p[3]) for p in fixed if p[0] == "SeaWall"]
    count = 0
    for p in fixed:
        count += 1
        if p[0] in ("QuayTile", "GraniteStep"):
            p[0] += ("", "B", "C")[(count * 7 + int(p[1] * 3) + int(-p[3] * 5)) % 3]
        elif p[0] == "SeaWall":
            x, y = p[1], -p[3]
            sx, sz = p[5][0], p[5][2]
            bare = 0
            for k, (dx, dy) in enumerate(((0, -2 * sz), (2 * sx, 0), (0, 2 * sz), (-2 * sx, 0))):  # as the sides turn: +z, +x, -z, -x
                if not any(hypot(x + dx - u, y + dy - v) < 0.6 for u, v in walls):
                    bare |= 1 << k
            p[0] = "SeaWall%d" % bare if bare else None
    fixed[:] = [p for p in fixed if p[0]]


def settle(bed, height):
    """Stands every thing on free ground, with its wall."""
    left = []
    for n, (name, x, y, turn) in enumerate(THINGS):
        spot = next(((x + cos(a) * d, y + sin(a) * d) for d in [0.25 * k for k in range(13)] for a in ([0] if d == 0 else [k * pi / 6 for k in range(12)])
                     if bed.free(x + cos(a) * d, y + sin(a) * d, ROOM[name])), None)
        if spot is None:
            left.append((name, x, y))
            continue
        x, y = spot
        across, radius, tall = STOPS[name]
        up = float(height(x, y))
        look = name + ("B" if name == "Rubble" and n % 2 else "")
        bed.out.append([look, x, up, -y, turn, 1.0])
        own = []
        for s in across:
            u, v = x + cos(radians(turn)) * s, y + sin(radians(turn)) * s
            bed.walls.append([u, up, -v, radius, tall])
            own.append([u, v, radius])
        bed.later.extend(own) if name == "Rubble" else bed.block(own)
    bed.block(bed.later)
    return left
