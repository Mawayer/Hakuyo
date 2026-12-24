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


# ---------------------------------------------------------------- wind-ups (scripts/actors/monster.gd WINDUP_SOUNDS)
def clock(secs):
    return np.arange(int(secs * RATE)) / RATE


def glide(points, t):
    """A tone's phase, its pitch going through `points` [(second, Hz), ...]."""
    return 2 * np.pi * np.cumsum(np.interp(t, *zip(*points))) / RATE


def swell(t, top, fall):
    """Grows until `top`, then dies away."""
    return np.where(t < top, (t / top) ** 1.7, np.exp(-(t - top) / fall))


def band(n, low, high):
    """Noise between two pitches."""
    f = np.fft.rfft(rng.standard_normal(n))
    hz = np.fft.rfftfreq(n, 1 / RATE)
    x = np.fft.irfft(f * np.exp(-((np.log(np.maximum(hz, 1)) - np.log((low * high) ** .5)) / np.log(high / low) * 2) ** 2), n)
    return x / np.max(np.abs(x))


# the caster: a glassy hum that climbs, trembling faster and faster
t = clock(1.0)
hum = glide([(0, 240), (.8, 720), (1, 760)], t)
save("caster_windup", (np.sin(hum) + .5 * np.sin(2.01 * hum) + .25 * np.sin(3.03 * hum))
     * (.65 + .35 * np.sin(glide([(0, 6), (.8, 22), (1, 22)], t))) * swell(t, .78, .06), .9)
# the summoner: the iron of his frame rattled quicker and quicker; dry, as a bell's ring is the Warden's alone
x = np.zeros(int(1.15 * RATE))
iron = [(1, 1, .03), (1.51, .8, .026), (2.32, .6, .02), (3.17, .45, .015), (4.6, .3, .01)]
for i, at in enumerate([0, .2, .37, .51, .62, .71, .78]):
    one = bell([410, 520, 465][i % 3], iron, .37, .002) * (.45 + .09 * i)
    n = int(at * RATE)
    x[n:n + len(one)] += one[:len(x) - n]
save("summoner_windup", x, .9)
# the shade: a breath drawn in through an empty hood
t = clock(1.0)
save("shade_windup", (band(len(t), 350, 900) * np.interp(t, [0, .5, 1], [1, .5, .2]) + band(len(t), 1100, 2600) * np.interp(t, [0, .8, 1], [0, .9, .6]))
     * swell(t, .76, .05), .9)
# the elite: a deep growl
t = clock(1.05)
low = glide([(0, 92), (.8, 155), (1.05, 120)], t)
throat = sum(np.sin(k * low + k * k) / k ** .8 for k in range(1, 11))
save("elite_windup", np.tanh(throat * (.6 + .4 * np.sin(glide([(0, 21), (1.05, 33)], t)))) * swell(t, .74, .1) + .12 * band(len(t), 200, 700) * swell(t, .74, .1), .9)
# the crab: its claws clacking, quicker and quicker
x = np.zeros(int(.95 * RATE))
for i, at in enumerate([0, .19, .35, .48, .58, .66, .73, .79]):
    n = int(at * RATE)
    c = clock(.05)
    one = (band(len(c), 1500, 3600) + .6 * np.sin(2 * np.pi * (900 + 60 * (i % 3)) * c)) * np.exp(-c / .009) * (.5 + .07 * i)
    x[n:n + len(one)] += one
save("crab_windup", x, .9)
# a bolt leaves the hand: a short falling cry in a puff of air
t = clock(.34)
save("bolt_throw", (np.sin(glide([(0, 1250), (.1, 520), (.34, 210)], t)) + .5 * band(len(t), 500, 2400)) * np.minimum(t / .004, 1) * np.exp(-t / .085), .9)


# ---------------------------------------------------------------- the Bell Warden's blows (scripts/actors/boss_bell_warden.gd)
# His claw keeps "boss_claw_sweep": a short tear. The other two are told from it, and from each other, by length, pitch
# and bronze: the reap is two wide strokes that each ring, the second lower; the lunge is a rush that ends in a crash.
BRONZE = [(.5, .7, .55), (1, 1, .42), (1.19, .6, .3), (1.5, .35, .22), (2, .45, .16), (2.66, .25, .1), (4.1, .12, .05)]


def stroke(secs, top, low, high):
    """A blade's air: noise that rises to `top` and falls away, its pitch falling with it."""
    t = clock(secs)
    return (band(len(t), high * .7, high * 1.6) * np.interp(t, [0, top, secs], [.3, 1, 0])
            + band(len(t), low * .7, low * 1.6) * np.interp(t, [0, top, secs], [.1, .7, .5])) * swell(t, top, secs * .28)


def blow(name, secs, air, ring, at, base, damp, thud=0.0):
    x = np.zeros(int(secs * RATE))
    x[:len(air)] += air
    n = int(at * RATE)
    r = bell(base, [(p, a, d * damp) for p, a, d in BRONZE], secs - at, .003)
    r = r[:len(x) - n]
    x[n:n + len(r)] += ring * r / np.max(np.abs(r))
    if thud:
        t = clock(min(.35, secs - at))
        x[n:n + len(t)] += thud * np.sin(glide([(0, 120), (.06, 62), (.35, 44)], t)) * np.exp(-t / .09)
    save(name, np.tanh(1.3 * x), .9)


blow("boss_reap", .62, stroke(.42, .07, 420, 1500), .55, .05, 294.0, .55)
blow("boss_reap_last", .95, stroke(.55, .1, 260, 1050), .8, .07, 196.0, .9, .5)
blow("boss_lunge", 1.05, 1.3 * stroke(.5, .27, 240, 900), 1.1, .3, 165.0, .6, .7)
# all his blows wind up with the bell itself, as if it were heard backward. Loudest at 1.3 s, his longest wind-up: a
# shorter one starts further in (WINDUP_PEAK), so it always ends on the blow.
t = clock(1.4)
k = np.minimum(t / 1.3, 1)
back = sum(a * np.sin(2 * np.pi * 196 * r * t + i) * k ** (.6 / d) for i, (r, a, d) in enumerate(BRONZE))
back += sum(.5 * np.sin(2 * np.pi * hz * t) * k ** 4 for hz in [588, 784, 1047])  # what a small speaker can play of it
save("boss_windup", (back + .5 * band(len(t), 500, 1500) * k ** 3) * np.where(t < 1.3, 1, np.exp(-(t - 1.3) / .025)), .9)
