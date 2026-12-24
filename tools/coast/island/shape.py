"""The small modelling kit the island's own pieces are made with. y is up, the ground is y = 0, sizes in metres.

A piece is a list of corners, nine numbers each (place, normal, u, v, shade), and the triangles between them. u holds
the number of the sheet as well (0 Joinery, 1 Festival, 2 Salvage, 3 Shore), as in pieces.npz.
"""
import numpy as np

UP = np.array([0.0, 1.0, 0.0])


def unit(a):
    a = np.asarray(a, float)
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


def turned(degrees):
    t = np.radians(degrees)
    return np.array([[np.cos(t), 0, np.sin(t)], [0, 1, 0], [-np.sin(t), 0, np.cos(t)]])


def tile(sheet, index, uv):
    uv = np.clip(np.asarray(uv, float), 0, 1) * 0.92 + 0.04
    return np.column_stack([sheet + (index % 4 + uv[:, 0]) / 4, (index // 4 + uv[:, 1]) / 4])


class Piece:
    def __init__(self):
        self.v, self.i, self.n = [], [], 0

    def add(self, pos, nrm, uv, shade, tris):
        """uv is already on its tile (see tile())."""
        pos = np.asarray(pos, float)
        self.v.append(np.column_stack([pos, unit(nrm), uv, np.broadcast_to(shade, len(pos))]))
        self.i.append(np.asarray(tris, int).reshape(-1, 3) + self.n)
        self.n += len(pos)

    def flat(self, corners, sheet, index, uv=None, shade=1.0, away=None):
        """One flat face, three or four corners or more; `away` is a point it looks away from."""
        p = np.asarray(corners, float)
        n = np.cross(p[1] - p[0], p[2] - p[0])
        if np.linalg.norm(n) < 1e-9:
            return
        if away is not None and n @ (p.mean(0) - np.asarray(away, float)) < 0:
            n = -n
        if uv is None:
            uv = [(0, 1), (1, 1), (1, 0), (0, 0)] if len(p) == 4 else [(0.5 + 0.5 * np.cos(a), 0.5 + 0.5 * np.sin(a)) for a in np.arange(len(p)) * 2 * np.pi / len(p)]
        self.add(p, np.tile(n, (len(p), 1)), tile(sheet, index, uv), shade, [(0, k, k + 1) for k in range(1, len(p) - 1)])

    def block(self, centre, size, sheet, index, bevel=0.03, turn=None, shade=1.0, top=None):
        """A box with its edges cut, which is what makes joinery and masonry catch the light. `top` narrows its upper end."""
        c, h = np.asarray(centre, float), np.asarray(size, float) / 2
        R = np.eye(3) if turn is None else np.asarray(turn, float)
        b = min(bevel, *(h * 0.45))

        def at(p):
            p = np.array(p, float)
            if top is not None:
                k = 1 + (top - 1) * (p[1] + h[1]) / (2 * h[1])
                p[0] *= k
                p[2] *= k
            return R @ p + c
        for axis in range(3):
            u, w = (axis + 1) % 3, (axis + 2) % 3
            if axis == 0:
                u, w = 2, 1
            elif axis == 2:
                u, w = 0, 1
            else:
                u, w = (0, 2) if h[0] >= h[2] else (2, 0)
            for s in (-1, 1):
                q = []
                for a, d in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    p = np.zeros(3)
                    p[axis], p[u], p[w] = s * h[axis], a * (h[u] - b), d * (h[w] - b)
                    q.append(at(p))
                self.flat(q, sheet, index, shade=shade * (0.86 if axis == 1 and s < 0 else 1), away=c)
        for axis in range(3):  # the twelve cut edges
            u, w = (axis + 1) % 3, (axis + 2) % 3
            for a in (-1, 1):
                for d in (-1, 1):
                    q = []
                    for e, (x, y) in ((-1, (0, b)), (1, (0, b)), (1, (b, 0)), (-1, (b, 0))):
                        p = np.zeros(3)
                        p[axis], p[u], p[w] = e * (h[axis] - b), a * (h[u] - x), d * (h[w] - y)
                        q.append(at(p))
                    self.flat(q, sheet, index, uv=[(0, 0.10), (1, 0.10), (1, 0.02), (0, 0.02)], shade=shade * 1.12, away=c)

    def limb(self, path, radii, sheet, index, sides=7, shade=1.0, ends=(False, False), long=1.0):
        """A round, bending thing: a trunk, a branch, a pole, a rope."""
        P, r = np.asarray(path, float), np.asarray(radii, float)
        T = unit(np.gradient(P, axis=0))
        side = unit(np.cross(T[0], UP if abs(T[0] @ UP) < 0.9 else [1.0, 0, 0]))
        pos, nrm, uv, sh = [], [], [], []
        shade = np.broadcast_to(shade, len(P))
        for k in range(len(P)):
            side = unit(side - T[k] * (side @ T[k]))
            other = np.cross(T[k], side)
            for j in range(sides + 1):
                a = 2 * np.pi * j / sides
                n = np.cos(a) * side + np.sin(a) * other
                pos.append(P[k] + n * r[k])
                nrm.append(n)
                uv.append((k / (len(P) - 1) * long % 1.0001, j / sides))
                sh.append(shade[k])
        m = sides + 1
        tris = [(k * m + j, k * m + j + 1, (k + 1) * m + j + 1) for k in range(len(P) - 1) for j in range(sides)]
        tris += [(k * m + j, (k + 1) * m + j + 1, (k + 1) * m + j) for k in range(len(P) - 1) for j in range(sides)]
        self.add(pos, nrm, tile(sheet, index, uv), sh, tris)
        for end, on in zip((0, -1), ends):
            if on:
                ring = pos[:sides] if end == 0 else pos[-m:-1]
                self.flat(ring, sheet, index, shade=1.06, away=P[end] + (T[0] if end == 0 else -T[-1]))

    def join(self, other, at=(0, 0, 0), turn=0.0, size=1.0):
        R = turned(turn)
        size = np.broadcast_to(np.asarray(size, float), 3)
        for v, i in zip(other.v, other.i):
            w = v.copy()
            w[:, :3] = (v[:, :3] * size) @ R.T + at
            w[:, 3:6] = unit((v[:, 3:6] / size) @ R.T)
            self.v.append(w)
        self.i += [i + self.n for i in other.i]
        self.n += other.n

    def done(self):
        v, i = np.concatenate(self.v).astype("f4"), np.concatenate(self.i)
        a, b, c = (v[i[:, k], :3] for k in range(3))
        keep = np.linalg.norm(np.cross(b - a, c - a), axis=1) > 1e-7
        return v, i[keep]


def fit(piece, low, high, axes="xyz"):
    """Stretches a finished piece to fill the box from `low` to `high`, so it stands where the old one's wall is."""
    v, i = piece
    v = v.copy()
    for k, axis in enumerate("xyz"):
        if axis in axes:
            a, b = v[:, k].min(), v[:, k].max()
            v[:, k] = low[k] + (v[:, k] - a) * (high[k] - low[k]) / (b - a)
    return v, i


def ball(times):
    """An even ball of triangles: 20, 80 or 320 of them."""
    g = (1 + 5 ** 0.5) / 2
    p = [(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)]
    f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
         (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    p = [tuple(unit(q)) for q in p]
    for _ in range(times):
        seen, out = {}, []

        def mid(a, b):
            k = (min(a, b), max(a, b))
            if k not in seen:
                seen[k] = len(p)
                p.append(tuple(unit(np.add(p[a], p[b]))))
            return seen[k]
        for a, b, c in f:
            x, y, z = mid(a, b), mid(b, c), mid(c, a)
            out += [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]
        f = out
    return np.array(p), np.array(f)


def creased(pos, tris, angle=38.0):
    """Corner normals that are soft over gentle bends and hard over sharp ones. Gives new corners and triangles."""
    a, b, c = pos[tris[:, 0]], pos[tris[:, 1]], pos[tris[:, 2]]
    big = np.cross(b - a, c - a)
    face = unit(big)
    at = [[] for _ in pos]
    for t, tri in enumerate(tris):
        for k in tri:
            at[k].append(t)
    limit, out_p, out_n, out_t, seen = np.cos(np.radians(angle)), [], [], [], {}
    for t, tri in enumerate(tris):
        row = []
        for k in tri:
            near = [s for s in at[k] if face[s] @ face[t] > limit]
            key = (k, tuple(near))
            if key not in seen:
                seen[key] = len(out_p)
                out_p.append(pos[k])
                out_n.append(unit(big[near].sum(0)))
            row.append(seen[key])
        out_t.append(row)
    return np.array(out_p), np.array(out_n), np.array(out_t)
