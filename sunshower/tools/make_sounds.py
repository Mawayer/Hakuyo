"""Makes the umbrellas' own sounds (sfx/cut_*.wav, paper_*.wav, slice_*.wav) from noise and a few tones.
Run from the project folder: python tools/make_sounds.py   (needs numpy). Nothing here is a recording."""
import wave
import numpy as np

RATE = 44100
rng = np.random.default_rng(7)


def time(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def swept(noise, centre, width):
    """Noise through a band whose middle moves: a state-variable filter, sample by sample."""
    low = band = 0.0
    out = np.empty_like(noise)
    f = 2 * np.sin(np.pi * np.clip(centre, 40, 9000) / (2 * RATE))
    for i, x in enumerate(noise):
        for _ in range(2):
            high = x - low - width * band
            band += f[i] * high
            low += f[i] * band
        out[i] = band
    return out


def bump(t, at, rise, fall):
    return np.where(t < at, np.exp(-((t - at) / rise) ** 2), np.exp(-(t - at) / fall))


def save(name, x, peak=0.89):
    x = x - x.mean()
    n = int(RATE * 0.012)
    x[-n:] *= np.linspace(1, 0, n) ** 2
    x[:32] *= np.linspace(0, 1, 32)
    x = np.tanh(x / np.abs(x).max() * 1.25)
    x = x / np.abs(x).max() * peak
    with wave.open("sfx/%s.wav" % name, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print(name, "%.2f s" % (len(x) / RATE))


def cut(name, low, high, long, flutter):
    """An edge through air, and wound paper fluttering after it."""
    t = time(long)
    peak = 0.055
    path = low + (high - low) * bump(t, peak, 0.030, 0.050)
    air = swept(rng.normal(size=t.size), path, 0.55) * bump(t, peak, 0.026, 0.045)
    paper = swept(rng.normal(size=t.size), np.full(t.size, 950.0), 0.9)
    paper *= bump(t, peak + 0.02, 0.03, 0.060) * (0.35 + 0.65 * np.maximum(np.sin(2 * np.pi * flutter * t * (1 - 0.7 * t)), 0) ** 2)
    steel = sum(a * np.sin(2 * np.pi * f * t + p) for f, a, p in ((3270, 1, 0), (4910, 0.6, 1), (6730, 0.35, 2)))
    steel *= bump(t, peak, 0.008, 0.050)
    save(name, air / np.abs(air).max() + 0.38 * paper / np.abs(paper).max() + 0.045 * steel)


def opens(name, long, deep, thump, flutter):
    """An umbrella snapping open: the ribs click, the paper drums once, then settles."""
    t = time(long)
    body = np.sin(2 * np.pi * np.cumsum(deep * (0.55 + 0.75 * np.exp(-t / 0.035))) / RATE) * np.exp(-t / 0.055) * (1 - np.exp(-t / 0.002))
    drum = swept(rng.normal(size=t.size), 420 + 1900 * np.exp(-t / 0.030), 0.7) * np.exp(-t / 0.040) * (1 - np.exp(-t / 0.0015))
    tail = swept(rng.normal(size=t.size), np.full(t.size, 700.0), 1.0) * np.exp(-t / (long * 0.28)) * np.maximum(np.sin(2 * np.pi * flutter * t), 0) ** 2
    clicks = np.zeros(t.size)
    for k in range(8):
        i = int(RATE * (0.004 + 0.0045 * k + 0.0015 * rng.random()))
        n = int(RATE * 0.004)
        clicks[i:i + n] += rng.normal(size=n) * np.exp(-np.arange(n) / (RATE * 0.0007)) * (0.6 + 0.4 * rng.random())
    save(name, thump * body + 0.95 * drum / np.abs(drum).max() + 0.30 * tail / np.abs(tail).max() + 0.22 * clicks / np.abs(clicks).max())


def slice_(name, ring):
    """The edge going through something soft: a short bright tear over the usual thud."""
    t = time(0.17)
    tear = swept(rng.normal(size=t.size), 5200 * np.exp(-t / 0.050) + 900, 0.6) * np.exp(-t / 0.026) * (1 - np.exp(-t / 0.0008))
    steel = sum(a * np.sin(2 * np.pi * ring * f * t) for f, a in ((1, 1), (1.51, 0.6), (2.27, 0.4))) * np.exp(-t / 0.045)
    save(name, tear / np.abs(tear).max() + 0.10 * steel)


cut("cut_01", 600, 3900, 0.30, 46)
cut("cut_02", 520, 3300, 0.32, 41)
cut("cut_03", 680, 4500, 0.29, 52)
cut("cut_wide", 380, 2500, 0.46, 34)
opens("paper_01", 0.30, 120, 0.85, 40)
opens("paper_02", 0.32, 108, 0.85, 36)
opens("paper_great", 0.60, 72, 1.25, 26)
slice_("slice_01", 2900)
slice_("slice_02", 3350)
slice_("slice_03", 2600)
