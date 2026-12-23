"""Makes the story's bells and the sea's hiss from sines and noise: python tools/make_story_sounds.py
The great bell is low and far away; Sachi's three are small, dry and brassy, so neither passes for the other."""
import wave
import numpy as np

RATE = 22050
OUT = "assets/sfx/"
rng = np.random.default_rng(7)


def save(name, x, peak):
    x = x / np.max(np.abs(x)) * peak
    x[-400:] *= np.linspace(1, 0, 400)
    with wave.open(OUT + name + ".wav", "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes((x * 32767).astype("<i2").tobytes())


def bell(base, partials, secs, attack=0.004):
    t = np.arange(int(secs * RATE)) / RATE
    x = sum(a * np.exp(-t / d) * np.sin(2 * np.pi * base * r * t + i) for i, (r, a, d) in enumerate(partials))
    return x * np.minimum(t / attack, 1.0)


def smooth(x, n):
    return np.convolve(x, np.ones(n) / n, "same")


far = bell(98.0, [(0.5, .8, 2.6), (1, 1, 2.0), (1.19, .55, 1.5), (1.5, .3, 1.0), (2, .4, .8), (2.66, .16, .5)], 4.6, .03)
echo = np.zeros_like(far)
for gap, k in [(.31, .34), (.57, .22), (.93, .13)]:
    n = int(gap * RATE); echo[n:] += far[:-n] * k
save("sea_toll", smooth(far + echo, 9), .8)
brass = [(1, 1, .32), (2.4, .5, .16), (3.9, .3, .08), (5.3, .15, .05)]
for i, base in enumerate([880.0, 1175.0, 1568.0]):
    save("small_bell_%02d" % (i + 1), bell(base, brass, .9), .55)
n = int(3.2 * RATE); t = np.linspace(0, 1, n)
hiss = smooth(rng.standard_normal(n), 6) - smooth(rng.standard_normal(n), 60)
save("sea_draw", hiss * np.sin(np.pi * t) ** 1.4, .5)
t = np.arange(int(1.4 * RATE)) / RATE
save("stone_hum", (np.sin(2 * np.pi * 73 * t) + .6 * np.sin(2 * np.pi * 77.5 * t)) * np.sin(np.pi * t / 1.4), .5)
save("lantern_catch", smooth(rng.standard_normal(int(.7 * RATE)), 14) * np.exp(-np.linspace(0, 5, int(.7 * RATE))) + .25 * bell(660, brass, .7)[:int(.7 * RATE)], .5)
