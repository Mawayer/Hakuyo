"""The Spirit Caller's five skill icons, in the frame of the existing set (ui/icons.png). Writes ui/icons_caller.png."""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
ROOT = Path(__file__).resolve().parents[1]
S = 4
N = 256 * S
src = Image.open(ROOT / "ui/icons.png").convert("RGBA").crop((7 * 256, 0, 8 * 256, 256)).resize((N, N), Image.LANCZOS)
INK = (18, 12, 30, 255)


def octagon(m, c):
    return [(c, m), (N - c, m), (N - m, c), (N - m, N - c), (N - c, N - m), (c, N - m), (m, N - c), (m, c)]


def ground(top, low):
    img = Image.new("RGBA", (N, N))
    d = ImageDraw.Draw(img)
    for y in range(N):
        t = y / N
        d.line([(0, y), (N, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip(top, low)) + (255,))
    glow = Image.new("L", (N, N), 0)
    ImageDraw.Draw(glow).ellipse([N * .18, N * .18, N * .82, N * .82], fill=90)
    img = Image.composite(Image.new("RGBA", (N, N), tuple(min(255, v + 70) for v in top) + (255,)), img, glow.filter(ImageFilter.GaussianBlur(N * .09)))
    return img


def shape(img, pts, fill, w=7):
    d = ImageDraw.Draw(img)
    pts = [(x * N, y * N) for x, y in pts]
    d.line(pts + [pts[0], pts[1]], fill=INK, width=w * 2 * S // 2, joint="curve")
    d.polygon(pts, fill=fill)


def curve(f, a, b, n=60):
    return [f(a + (b - a) * i / n) for i in range(n + 1)]


def frame(img):
    mask = Image.new("L", (N, N), 0)
    ImageDraw.Draw(mask).polygon(octagon(17 * S, 47 * S), fill=255)
    out = src.copy()
    out.paste(img, (0, 0), mask)
    d = ImageDraw.Draw(out)
    o = octagon(17 * S, 47 * S)
    d.line(o + [o[0], o[1]], fill=(150, 222, 236, 255), width=3 * S)
    return out


def flame(cx, cy, r, k=1.0):
    def f(t):
        a = 2 * math.pi * t
        up = max(0, math.cos(a))
        rr = r * (0.78 + 0.9 * up ** 5 * k + 0.05 * math.sin(3 * a))
        return cx + rr * math.sin(a) * (1 - 0.35 * up ** 2) + 0.10 * r * up ** 3, cy - rr * math.cos(a)
    return curve(f, 0, 1, 90)[:-1]


def petal(cx, cy, r, turn, wide=0.44):
    pts = [(0, 0), (wide * .55, .28), (wide, .62), (wide * .72, .93), (wide * .2, 1.0), (0, .86), (-wide * .2, 1.0), (-wide * .72, .93), (-wide, .62), (-wide * .55, .28)]
    c, s = math.cos(turn), math.sin(turn)
    return [(cx + r * (x * c - y * s), cy + r * (x * s + y * c)) for x, y in pts]


def blossom(img, cx, cy, r, turn, col, heart=(255, 226, 120, 255)):
    for i in range(5):
        shape(img, petal(cx, cy, r, turn + i * 2 * math.pi / 5), col, 5)
    for i in range(5):
        d = ImageDraw.Draw(img)
        a = turn + i * 2 * math.pi / 5 + math.pi / 2
        d.line([(cx * N, cy * N), ((cx + r * .42 * math.cos(a)) * N, (cy + r * .42 * math.sin(a)) * N)], fill=(222, 70, 122, 255), width=3 * S)
    shape(img, curve(lambda t: (cx + r * .17 * math.cos(6.283 * t), cy + r * .17 * math.sin(6.283 * t)), 0, 1, 24)[:-1], heart, 3)


def crescent(cx, cy, r, turn, bite=0.55):
    out = curve(lambda a: (cx + r * math.cos(a + turn), cy + r * math.sin(a + turn)), -2.25, 2.25)
    tip = out[-1]
    inn = curve(lambda a: (cx - r * bite * .62 * math.cos(turn) * -1 * 0 + (cx * 0) + r * (math.cos(a) * .82) * math.cos(turn) - r * .80 * math.sin(a) * math.sin(turn) - r * .42 * math.cos(turn) + cx * 1 - 0,
                             cy + r * (math.cos(a) * .82) * math.sin(turn) + r * .80 * math.sin(a) * math.cos(turn) - r * .42 * math.sin(turn)), 1.75, -1.75)
    return out + inn


def streaks(img, col, lines):
    d = ImageDraw.Draw(img, "RGBA")
    for x0, y0, x1, y1, w in lines:
        dx, dy = x1 - x0, y1 - y0
        l = math.hypot(dx, dy)
        nx, ny = -dy / l * w, dx / l * w
        d.polygon([(x0 * N, y0 * N), ((x0 + dx * .5 + nx) * N, (y0 + dy * .5 + ny) * N), (x1 * N, y1 * N), ((x0 + dx * .5 - nx) * N, (y0 + dy * .5 - ny) * N)], fill=col)


icons = []
a = ground((40, 58, 104), (22, 24, 58))
streaks(a, (127, 224, 255, 120), [(.14, .84, .42, .56, .012), (.20, .66, .40, .50, .010), (.32, .90, .54, .68, .012)])
shape(a, flame(.56, .55, .25), (70, 170, 235, 255))
shape(a, flame(.55, .60, .165), (150, 232, 255, 255), 3)
shape(a, flame(.545, .635, .085, .7), (255, 255, 255, 255), 2)
shape(a, flame(.27, .30, .07), (255, 158, 200, 255), 4)
shape(a, flame(.80, .27, .05), (150, 232, 255, 255), 4)
icons.append(frame(a))

b = ground((34, 66, 110), (18, 24, 60))
streaks(b, (127, 224, 255, 130), [(.10, .72, .60, .30, .02), (.30, .92, .80, .46, .02)])
for i, (x, y) in enumerate([(.30, .70), (.46, .54), (.62, .38)]):
    r = .19 - i * .035
    d = ImageDraw.Draw(b)
    box = lambda q: [(x - q * .62) * N, (y - q) * N, (x + q * .62) * N, (y + q) * N]
    lay = Image.new("RGBA", (N, N))
    ld = ImageDraw.Draw(lay)
    ld.ellipse(box(r), outline=INK, width=13 * S)
    ld.ellipse(box(r - .008), outline=(127, 224, 255, 255), width=7 * S)
    b.alpha_composite(lay.rotate(-45, center=(x * N, y * N), resample=Image.BICUBIC))
shape(b, [(.12, .90), (.62, .30), (.86, .13), (.70, .38), (.14, .92)], (255, 255, 255, 255), 6)
shape(b, [(.58, .26), (.88, .11), (.74, .42), (.68, .33)], (150, 232, 255, 255), 5)
icons.append(frame(b))

c = ground((96, 42, 92), (44, 20, 62))
for k in range(3):
    pts = curve(lambda t: (.5 + (.17 + .055 * k + .10 * t) * math.cos(6.283 * t * .62 + k * 2.1), .5 + (.17 + .055 * k + .10 * t) * math.sin(6.283 * t * .62 + k * 2.1)), 0, 1)
    d = ImageDraw.Draw(c)
    q = [(x * N, y * N) for x, y in pts]
    d.line(q, fill=INK, width=15 * S, joint="curve")
    d.line(q, fill=(255, 170, 206, 255), width=8 * S, joint="curve")
blossom(c, .5, .5, .27, .3, (255, 150, 192, 255))
for x, y, r, t in [(.21, .25, .10, 1.0), (.80, .30, .09, 3.0), (.78, .79, .11, 5.0), (.24, .77, .08, 2.0)]:
    shape(c, petal(x, y, r, t), (255, 206, 224, 255), 4)
icons.append(frame(c))

e = ground((30, 92, 88), (16, 40, 60))
d = ImageDraw.Draw(e)
for r in (.36, .30):
    d.ellipse([(.5 - r) * N, (.5 - r) * N, (.5 + r) * N, (.5 + r) * N], outline=(143, 240, 196, 120), width=5 * S)
def heart(t):
    a = 2 * math.pi * t
    return .5 + .0165 * 16 * math.sin(a) ** 3, .47 - .0165 * (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a))
shape(e, curve(heart, 0, 1, 90)[:-1], (110, 226, 172, 255), 8)
def heart2(t):
    x, y = heart(t)
    return .5 + (x - .5) * .62 - .015, .45 + (y - .47) * .62
shape(e, curve(heart2, 0, 1, 90)[:-1], (206, 255, 230, 255), 2)
for x, y, s in [(.20, .30, .055), (.81, .26, .045), (.78, .74, .06), (.23, .74, .045)]:
    shape(e, [(x, y - s), (x + s * .28, y - s * .28), (x + s, y), (x + s * .28, y + s * .28), (x, y + s), (x - s * .28, y + s * .28), (x - s, y), (x - s * .28, y - s * .28)], (255, 246, 196, 255), 4)
icons.append(frame(e))

f = ground((52, 48, 122), (16, 16, 50))
streaks(f, (190, 226, 255, 150), [(.90, .06, .62, .34, .016), (.74, .05, .52, .26, .012), (.95, .24, .72, .46, .012)])
disc = curve(lambda t: (.47 + .24 * math.cos(6.283 * t), .47 + .24 * math.sin(6.283 * t)), 0, 1, 80)[:-1]
shape(f, disc, (232, 243, 255, 255), 8)
d = ImageDraw.Draw(f)
for x, y, r in [(.40, .42, .05), (.53, .53, .065), (.51, .36, .03), (.39, .56, .028)]:
    d.ellipse([(x - r) * N, (y - r) * N, (x + r) * N, (y + r) * N], fill=(188, 208, 240, 255))
for x, dx in [(.16, -.05), (.30, -.02), (.47, 0), (.64, .02), (.79, .05)]:
    h = .15 if x == .47 else .11
    shape(f, [(x - .045, .88), (x + dx, .88 - h), (x + .045, .88)], (127, 224, 255, 255), 5)
icons.append(frame(f))

out = Image.new("RGBA", (256 * 5, 512))
for i, im in enumerate(icons):
    im = im.resize((256, 256), Image.LANCZOS)
    out.paste(im, (256 * i, 0))
    g = im.convert("LA").convert("RGBA")
    out.paste(g, (256 * i, 256))
out.save(ROOT / "ui/icons_caller.png")
