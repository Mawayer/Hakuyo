"""Cuts a real loop out of a generated piece of music, and levels it.

    python tools/music/loop_cut.py <take.wav> <out.wav> --bpm 86 --bars 32 [--beats 4] [--lufs -16] [--around 4]

Stable Audio doesn't make loops: a take has its own intro and ending. This looks through the take for a start, on a
beat, from which `bars` bars (or up to `around` fewer or more, four at a time) come back to a moment that sounds the
same. The end is faded into the head over one beat, so the last note rings on into the first. Then it is brought to
`lufs` (ITU BS.1770) with its peaks under -1 dB. to_ogg.py makes the game's file of it. Needs numpy.
"""
import argparse
import wave

import numpy as np

HOP = 1024
EARLY = 0.03  # s: the join lies this long before the beat, where a drum has not struck yet
FADE = 256  # samples, Godot's own (AudioStreamPlaybackOggVorbis::FADE_SIZE)


def load(path):
    w = wave.open(path)
    a = np.frombuffer(w.readframes(w.getnframes()), np.int16).reshape(-1, w.getnchannels()).astype(np.float32) / 32768
    return (a if a.shape[1] == 2 else np.repeat(a[:, :1], 2, 1)), w.getframerate()


def save(path, a, sr):
    w = wave.open(path, "wb")
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(sr)
    w.writeframes((np.clip(a, -1, 1) * 32767).round().astype(np.int16).tobytes())
    w.close()


def bands(m, sr):
    """What each moment sounds like: the strength of every quarter tone band from 55 Hz up, and of all together."""
    n = 8192
    win = np.lib.stride_tricks.sliding_window_view(np.pad(m, (n // 2, n // 2)), n)[::HOP] * np.hanning(n).astype(np.float32)
    f = np.fft.rfftfreq(n, 1 / sr)
    where = np.floor(24 * np.log2(np.maximum(f, 1) / 55)).astype(int)
    out = np.zeros((len(win), 168), np.float32)
    for i in range(0, len(win), 512):
        p = np.abs(np.fft.rfft(win[i:i + 512], axis=1)).astype(np.float32)
        for b in range(168):
            s = where == b
            if s.any():
                out[i:i + 512, b] = p[:, s].sum(1)
    return np.log1p(out)


def onsets(b):
    d = np.maximum(np.diff(b, axis=0, prepend=b[:1]), 0).sum(1)
    return d


def loudness(a, sr):
    """Integrated LUFS: the two K filters as their response on the whole piece, then blocks of 0.4 s, gated twice."""
    def shelf(f):
        z = np.exp(-2j * np.pi * f / sr)
        k, g, q = np.tan(np.pi * 1681.97 / sr), 10 ** (3.99984 / 20), 0.70718
        v = g ** 0.49967
        a0 = 1 + k / q + k * k
        return ((g + v * k / q + k * k) + 2 * (k * k - g) * z + (g - v * k / q + k * k) * z * z) / a0 \
            / (1 + 2 * (k * k - 1) / a0 * z + (1 - k / q + k * k) / a0 * z * z)

    def high(f):
        z = np.exp(-2j * np.pi * f / sr)
        k, q = np.tan(np.pi * 38.1355 / sr), 0.50033
        a0 = 1 + k / q + k * k
        return (1 - 2 * z + z * z) / (1 + 2 * (k * k - 1) / a0 * z + (1 - k / q + k * k) / a0 * z * z)

    f = np.fft.rfftfreq(len(a), 1 / sr)
    h = shelf(f) * high(f)
    y = np.stack([np.fft.irfft(np.fft.rfft(a[:, c]) * h, len(a)) for c in range(2)], 1)
    n, step = int(0.4 * sr), int(0.1 * sr)
    e = np.concatenate([[0], np.cumsum((y ** 2).sum(1))])
    p = np.array([(e[i + n] - e[i]) / n for i in range(0, len(a) - n, step)])
    l = -0.691 + 10 * np.log10(p + 1e-12)
    keep = p[l > -70]
    keep = keep[-0.691 + 10 * np.log10(keep) > -0.691 + 10 * np.log10(keep.mean()) - 10]
    return -0.691 + 10 * np.log10(keep.mean())


def true_peak(a):
    n = len(a)
    return max(np.abs(np.fft.irfft(np.fft.rfft(a[:, c]), n * 2) * 2).max() for c in range(2))


def limited(a, sr, top):
    """Turns the few peaks over `top` down smoothly instead of cutting them."""
    over = np.maximum(np.abs(a).max(1) / top, 1)
    n = int(0.005 * sr)
    pad = np.pad(over, (n, n), mode="wrap")
    most = np.lib.stride_tricks.sliding_window_view(pad, 2 * n + 1).max(1) if len(a) < 1 << 16 else held(pad, 2 * n + 1)
    k = np.hanning(2 * n + 1)
    soft = np.convolve(np.pad(most, (n, n), mode="wrap"), k / k.sum(), "valid")
    return a / soft[:, None]


def held(x, n):
    """The largest of every n in a row, by blocks."""
    m = len(x) // n * n + n
    y = np.concatenate([x, np.ones(m - len(x))]).reshape(-1, n)
    left = np.maximum.accumulate(y, 1).ravel()
    right = np.maximum.accumulate(y[:, ::-1], 1)[:, ::-1].ravel()
    k = len(x) - n + 1
    return np.maximum(right[:k], left[n - 1:n - 1 + k])


def main():
    p = argparse.ArgumentParser()
    p.add_argument("take")
    p.add_argument("out")
    p.add_argument("--bpm", type=float, required=True)
    p.add_argument("--bars", type=int, required=True)
    p.add_argument("--beats", type=int, default=4)
    p.add_argument("--lufs", type=float, default=-16.0)
    p.add_argument("--around", type=int, default=4)
    o = p.parse_args()
    a, sr = load(o.take)
    m = a.mean(1)
    beat = 60 / o.bpm * sr
    b = bands(m, sr)
    on = onsets(b)
    at = lambda s: np.clip(np.round(np.asarray(s) / HOP).astype(int), 0, len(b) - 1)
    # where the beats fall: the shift that puts the most onsets on them
    shifts = np.arange(0, beat, HOP / 2)
    first = shifts[int(np.argmax([on[at(np.arange(s, len(m), beat))].sum() for s in shifts]))]
    unit = b / (np.linalg.norm(b, axis=1, keepdims=True) + 1e-6)
    level = b.mean(1)
    ends = len(m) - 6 * beat
    found = []
    for bars in range(o.bars - o.around, o.bars + o.around + 1, 4):
        long = bars * o.beats * beat
        s = first + beat * 4
        while s + long < ends:
            # four beats before the join and four after it, both ways round
            w = np.arange(-4 * beat, 4 * beat, HOP)
            x, y = at(s + w), at(s + long + w)
            like = (unit[x] * unit[y]).sum(1).mean() - 0.35 * np.abs(level[x] - level[y]).mean()
            # and the beat before the join leads into the beat after it as softly as beats do in the piece
            i, j = b[at(s + long - beat):at(s + long)].mean(0), b[at(s):at(s + beat)].mean(0)
            lead = float(i @ j / np.linalg.norm(i) / np.linalg.norm(j))
            found.append((like + 1.5 * lead, bars, s))
            s += beat
    found.sort(reverse=True)
    like, bars, s = found[0]
    # the exact sample: slide the end by up to 8 ms, too little to hear in the beat, to where the waves agree best
    long = bars * o.beats * beat
    s -= EARLY * sr
    s, e = int(round(s)), int(round(s + long))
    n, r = int(beat), int(0.008 * sr)
    head = m[s - n:s + n]
    tail = m[e - n - r:e + n + r]
    c = np.fft.irfft(np.fft.rfft(tail, 1 << 19) * np.conj(np.fft.rfft(head, 1 << 19)))[:2 * r]
    size = np.sqrt(np.convolve(tail ** 2, np.ones(len(head)), "valid")[:2 * r] + 1e-9)
    slide = int(np.argmax(c / size)) - r
    e += slide
    # one beat of what follows the end fades out over the head
    t = np.linspace(0, np.pi / 2, n)[:, None]
    loop = a[s:e].copy()
    loop[:n] = a[s:s + n] * np.sin(t) + a[e:e + n] * np.cos(t)
    was = loudness(np.concatenate([loop, loop[:sr]]), sr)
    loop *= 10 ** ((o.lufs - was) / 20)
    top = 10 ** (-1.2 / 20)
    loop = limited(loop, sr, top)
    # the OGG encoder spoils the last thousandth of a second, so the file goes on for half a second after the loop.
    # Godot jumps back at the loop's last beat and fades 256 samples of what comes after into the head: the head
    # comes in over the same 256, and the two together are the piece as it was
    ramp = np.minimum(np.arange(len(loop)) / FADE, 1)[:, None]
    save(o.out, np.concatenate([loop * ramp, loop[:sr // 2]]), sr)
    # does the join stand out? How alike the beat before and the beat after it sound, against every other pair of beats
    lb = bands(np.concatenate([loop, loop[:n * 4]]).mean(1), sr)
    lb /= np.linalg.norm(lb, axis=1, keepdims=True) + 1e-6
    step = beat / HOP
    mean = np.stack([lb[int(i * step):int((i + 1) * step)].mean(0) for i in range(bars * o.beats + 2)])
    pair = (mean[:-1] * mean[1:]).sum(1) / np.linalg.norm(mean[:-1], axis=1) / np.linalg.norm(mean[1:], axis=1)
    rank = (pair[:-1] < pair[bars * o.beats - 1]).mean() * 100
    # half a sample more: Godot rounds the loop's length down
    print("import settings: loop=true, bpm=%.6f, beat_count=%d, bar_beats=%d" % (bars * o.beats * 60 * sr / (len(loop) + 0.5), bars * o.beats, o.beats))
    print("%s: %d bars, %.2f s from %.2f s, score %.3f, end moved %.1f ms, %.1f LUFS to %.1f, peak %.2f dB; the join is smoother than %d%% of its beats" % (
        o.out.replace("\\", "/").split("/")[-1], bars, len(loop) / sr, s / sr, like, slide / sr * 1000, was,
        loudness(np.concatenate([loop, loop[:sr]]), sr), 20 * np.log10(true_peak(loop)), rank))


if __name__ == "__main__":
    main()
