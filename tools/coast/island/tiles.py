"""Paints the four sheets of tiles everything on the Dusk Coast is covered with, 256 px a tile, onto one atlas.

A face shows one whole tile, so a tile's own worn, lighter rim becomes the painted edge of every board and block.
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N = 256
SHEETS = ["Joinery", "Festival", "Salvage", "Shore"]
# what each tile is made of, and its colour
TILES = {
    "Joinery": ["wood 5b3a34", "wood 86543a", "wood b67a4a", "wood dfb27a", "roof 3a4a66", "roof 56688a", "roof 2b3553", "plaster e9d3a8",
                "waves 1d3f60", "paper f6a13c", "cloth b8463a", "shoji fbe6a6", "stone 7d756f", "wood 3a2b36", "straw b98f45", "cloth 4a8583"],
    "Festival": ["wood 6a2430", "wood a03a32", "lacquer cc4a33", "gold f2b850", "roof 24475a", "roof 356876", "roof 4a8583", "plaster f3dcaa",
                 "wood 543438", "wood 855640", "wood cf9660", "cloth f6eed2", "stone 7f7c84", "wood 382a3a", "cloth c1502f", "paper ff9436"],
    "Salvage": ["wood 45303f", "wood 734638", "wood 9c6446", "wood c9935a", "wood 8b6250", "wood b98a62", "wood 33293a", "rope e4c68e",
                "sail f4e0ac", "wood 9c3f34", "cloth 3a6c7c", "stone 7a8688", "paper f7b14c", "cloth 683a48", "cloth cf5e48", "cloth 24465c"],
    "Shore": ["stone d9b98e", "stone b98d64", "slate 565168", "slate 7c7388", "stone 968a85", "bark 6d544c", "bark 8f6b52", "needle 1f4448",
              "needle 326255", "leaf 5f7b52", "leaf 8a935a", "leaf ab9a62", "cloth f7ecc8", "glass 35a3b2", "glass 78d0c2", "cloth f0e4dc"],
}


def rgb(h):
    return np.array([int(h[k:k + 2], 16) for k in (0, 2, 4)], float) / 255


def cloud(r, size, slope=1.8):
    f = np.fft.rfft2(r.standard_normal((N, N)))
    k = np.hypot(np.fft.fftfreq(N)[:, None], np.fft.rfftfreq(N)[None])
    f *= np.where(k < 0.6 / size, 0, 1 / np.maximum(k, 1 / size) ** slope)
    n = np.fft.irfft2(f, s=(N, N))
    return np.clip(n / n.std() * 0.5, -1.4, 1.4)


def marks(r, count, long, wide, lean, spread=0.15, soft=0.6):
    """Flat brush marks, about -1 to 1 round nothing."""
    im = Image.new("L", (N, N), 128)
    d = ImageDraw.Draw(im)
    for _ in range(count):
        x, y = r.uniform(-20, N + 20, 2)
        a, l, w = lean + r.normal(0, spread), long * r.uniform(0.4, 1.3), wide * r.uniform(0.5, 1.3)
        t = np.linspace(-1, 1, 7)
        half = w / 2 * np.sqrt(np.clip(1 - t ** 2, 0, 1))
        px = np.concatenate([t, t[::-1]]) * l / 2
        py = np.concatenate([-half, half[::-1]])
        d.polygon([(x + u * np.cos(a) - v * np.sin(a), y + u * np.sin(a) + v * np.cos(a)) for u, v in zip(px, py)], fill=int(r.uniform(58, 198)))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(soft)), float) / 127.5 - 1


def drawn(fn, soft=0.5):
    im = Image.new("L", (N, N), 0)
    fn(ImageDraw.Draw(im))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(soft)), float) / 255


def rim(width, r, rough=2.5):
    y, x = np.mgrid[0:N, 0:N] + 0.5
    edge = np.minimum(np.minimum(x, N - x), np.minimum(y, N - y)) + rough * cloud(r, 40)
    return np.clip(1 - (edge - 10) / width, 0, 1), y / N


def tile(kind, colour, seed):
    r = np.random.default_rng(seed)
    c = rgb(colour)
    y, x = np.mgrid[0:N, 0:N] / N
    light = 1.06 - 0.12 * y + 0.05 * cloud(r, 120)
    warm = np.zeros((N, N))
    if kind == "wood":
        grain = np.sin(2 * np.pi * (y * 9 + 0.35 * cloud(r, 200, 2.2) + 0.05 * np.sin(x * 9)))
        light += 0.075 * marks(r, 260, 120, 7, 0.0, 0.03) - 0.055 * np.clip(grain - 0.55, 0, 1) * 2
        knots = [(r.uniform(0.2, 0.8), r.uniform(0.2, 0.8)) for _ in range(2)]
        for kx, ky in knots:
            q = np.hypot((x - kx) * 0.5, y - ky)
            light -= 0.16 * np.exp(-(q / 0.022) ** 2) + 0.05 * np.exp(-((q - 0.05) / 0.012) ** 2)
        e, _ = rim(9, r)
        light += 0.20 * e
        warm += 0.10 * e
    elif kind in ("stone", "slate"):
        light += 0.075 * marks(r, 110, 90, 34, 0.5, 0.5, 2.0) + 0.05 * marks(r, 160, 26, 9, 0.5, 0.6)

        def crack(d):
            for _ in range(3):
                p = r.uniform(30, N - 30, 2)
                a = r.uniform(0, 6)
                for _ in range(5):
                    q = p + 22 * np.array([np.cos(a), np.sin(a)])
                    d.line([*p, *q], fill=150, width=2)
                    p, a = q, a + r.normal(0, 0.6)
        light -= 0.16 * drawn(crack, 0.8)
        e, _ = rim(12, r, 4)
        light += 0.17 * e
        warm += 0.05 * e
    elif kind == "roof":
        rows, cols = 4, 7
        v = (y * rows) % 1
        u = (x * cols + 0.0) % 1
        curve = np.sin(np.pi * u)
        light += 0.20 * curve - 0.12 - 0.34 * np.clip(1 - v / 0.12, 0, 1) + 0.14 * np.clip((v - 0.8) / 0.2, 0, 1) - 0.20 * (np.abs(u - 0.5) > 0.44)
        rr = np.random.default_rng(seed + 9).uniform(-1, 1, (rows, cols))
        light += 0.055 * rr[(y * rows).astype(int) % rows, (x * cols).astype(int) % cols] + 0.03 * marks(r, 200, 30, 8, 1.5)
        warm += 0.08 * np.clip((v - 0.8) / 0.2, 0, 1)
    elif kind == "straw":
        light += 0.22 * marks(r, 900, 60, 3, np.pi / 2, 0.08, 0.4)
        v = (y * 3) % 1
        light -= 0.30 * np.clip(1 - v / 0.14, 0, 1) - 0.12 * np.clip((v - 0.75) / 0.25, 0, 1)
    elif kind == "bark":
        light += 0.13 * marks(r, 260, 70, 9, 0.0, 0.12) + 0.05 * marks(r, 120, 24, 8, 0.3, 0.6)
    elif kind in ("needle", "leaf"):
        def fans(shade_from, shade_to, count, size):
            def draw(d):
                for _ in range(count):
                    px, py = r.uniform(-8, N + 8, 2)
                    a0, s = r.uniform(0, 2 * np.pi), size * r.uniform(0.7, 1.3)
                    v = int(r.uniform(shade_from, shade_to))
                    for a in np.linspace(-0.95, 0.95, 6) + a0:
                        q = np.array([np.cos(a), np.sin(a)])
                        w = np.array([-q[1], q[0]]) * 1.8
                        d.polygon([(px - w[0], py - w[1]), (px + w[0], py + w[1]), (px + q[0] * s, py + q[1] * s)], fill=v)
            return draw
        k = 1.0 if kind == "needle" else 0.45
        light += 0.06 * cloud(r, 70) - 0.20 * k * drawn(fans(120, 255, 210, 20)) + 0.30 * k * drawn(fans(90, 255, 230, 17))
        warm += 0.12 * k * drawn(fans(60, 200, 90, 15))
    elif kind in ("plaster", "cloth", "sail", "rope", "gold", "lacquer", "glass"):
        light += 0.035 * marks(r, 120, 90, 26, 0.4, 0.5, 2.0)
        if kind == "plaster":
            e, h = rim(26, r, 8)
            light -= 0.10 * e * (0.4 + h)
        if kind in ("cloth", "sail"):
            light += 0.05 * np.sin(2 * np.pi * (x * 3 + 0.12 * np.sin(y * 7))) + 0.02 * marks(r, 200, 60, 2, np.pi / 2, 0.03)
        if kind == "rope":
            light += 0.16 * np.sin(2 * np.pi * (x * 16 + y * 5))
        if kind in ("gold", "lacquer"):
            e, _ = rim(12, r)
            light += 0.18 * e
    elif kind in ("paper", "shoji"):
        glow = np.exp(-((x - 0.5) ** 2 + (y - 0.55) ** 2) / 0.16)
        light = 0.86 + 0.26 * glow - 0.10 * (np.abs((y * (9 if kind == "paper" else 13)) % 1 - 0.5) > 0.42)
        warm += 0.10 * glow
    out = c[None, None] * light[..., None]
    out = out + warm[..., None] * np.array([1.0, 0.62, 0.36])
    # shade leans to violet, light to peach: the island's own light, carried into the paint
    k = np.clip((light - 1.0) * 2.4, -1, 1)[..., None]
    out = out * (1 + np.where(k > 0, k * np.array([0.05, 0.02, -0.06]), -k * np.array([-0.05, -0.05, 0.10])))
    out = np.clip(out, 0, 1)
    if kind == "waves":
        out = waves(c, r)
    if kind == "sail":
        out = moon(out)
    return out


def big(fn, base):
    im = Image.new("RGB", (N * 3, N * 3), tuple(int(v * 255) for v in base))
    fn(ImageDraw.Draw(im), N * 3)
    return np.asarray(im.resize((N, N), Image.LANCZOS), float) / 255


def waves(c, r):
    line = tuple(int(v * 255) for v in rgb("8fc4bf"))
    deep = tuple(int(v * 255) for v in c)

    def draw(d, n):
        s = n // 8
        for row in range(5, 18):
            for col in range(-1, 10):
                cx, cy = col * s + (row % 2) * s // 2, n * 0.34 + (row - 4) * s * 0.42
                for q in (1.0, 0.68, 0.36):
                    k = s * 0.5 * q
                    d.ellipse((cx - k, cy - k, cx + k, cy + k), fill=deep, outline=line, width=5)
        d.rectangle((0, 0, n, n * 0.40), fill=deep)
        d.ellipse((n * 0.40, n * 0.09, n * 0.62, n * 0.31), fill=(247, 210, 140))
        d.ellipse((n * 0.46, n * 0.06, n * 0.68, n * 0.28), fill=deep)
    return big(draw, c)


def moon(out):
    m = drawn(lambda d: (d.ellipse((38, 38, 218, 218), fill=255), d.ellipse((84, 14, 244, 174), fill=0)), 1.0)[..., None]
    return out * (1 - m) + m * rgb("bf4a38") * (0.9 + 0.2 * out)


def atlas():
    out = np.zeros((N * 8, N * 8, 3))
    for s, name in enumerate(SHEETS):
        for k, what in enumerate(TILES[name]):
            kind, colour = what.split()
            y, x = (s // 2 * 4 + k // 4) * N, (s % 2 * 4 + k % 4) * N
            out[y:y + N, x:x + N] = tile(kind, colour, 100 * s + k)
    return Image.fromarray((out * 255 + 0.5).astype("u1"))


if __name__ == "__main__":
    atlas().save("atlas.png")
