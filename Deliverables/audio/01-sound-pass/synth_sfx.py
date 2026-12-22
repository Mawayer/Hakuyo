#!/usr/bin/env python3
"""
Hakuyo (ChibiValley) procedural SFX synthesizer — Pass 01.

Generates 55 original 44.1 kHz mono Ogg Vorbis sound effects into ./sfx/,
all 100% procedural DSP (zero third-party samples, zero licence ambiguity).

Mastering targets:
  - Format: OGG (Vorbis), 44100 Hz, mono
  - Peak: -1.00 dBFS (+/- 0.10 dB), verified by decoding back from disk
  - Active RMS (samples > -36 dBFS): consistently leveled around -14.5 to -10.5 dBFS
  - Click-free edges, DC removed, zero NaN/Inf

Usage:
  uv run --with numpy --with scipy --with soundfile python synth_sfx.py
"""

from __future__ import annotations

import json
import math
import os
from pathlib import Path
from typing import Callable

import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt

SR = 44100
TARGET_PEAK_DB = -1.0
TARGET_PEAK_LIN = 10.0 ** (TARGET_PEAK_DB / 20.0)
OUT_DIR = Path(__file__).resolve().parent / "sfx"
METRICS_PATH = Path(__file__).resolve().parent / "sfx_metrics.json"


# =====================================================================
# DSP Utilities
# =====================================================================

def time_axis(dur: float) -> np.ndarray:
    n = max(1, int(round(dur * SR)))
    return np.arange(n, dtype=np.float64) / SR


def ensure_len(x: np.ndarray, n: int) -> np.ndarray:
    if len(x) >= n:
        return x[:n]
    out = np.zeros(n, dtype=np.float64)
    out[: len(x)] = x
    return out


def mix_layers(*layers: tuple[np.ndarray, float, float]) -> np.ndarray:
    """Mix layers given as (signal, gain, delay_s)."""
    max_len = 1
    prepared = []
    for sig, gain, delay_s in layers:
        d = max(0, int(round(delay_s * SR)))
        max_len = max(max_len, d + len(sig))
        prepared.append((sig, gain, d))
    out = np.zeros(max_len, dtype=np.float64)
    for sig, gain, d in prepared:
        out[d : d + len(sig)] += sig * gain
    return out


def bp_filter(x: np.ndarray, low: float, high: float, order: int = 3) -> np.ndarray:
    nyq = SR * 0.5
    lo = np.clip(low / nyq, 1e-4, 0.98)
    hi = np.clip(high / nyq, lo + 1e-4, 0.99)
    sos = butter(order, [lo, hi], btype="bandpass", output="sos")
    return sosfilt(sos, x)


def lp_filter(x: np.ndarray, cutoff: float, order: int = 3) -> np.ndarray:
    nyq = SR * 0.5
    fc = np.clip(cutoff / nyq, 1e-4, 0.99)
    sos = butter(order, fc, btype="lowpass", output="sos")
    return sosfilt(sos, x)


def hp_filter(x: np.ndarray, cutoff: float, order: int = 3) -> np.ndarray:
    nyq = SR * 0.5
    fc = np.clip(cutoff / nyq, 1e-4, 0.99)
    sos = butter(order, fc, btype="highpass", output="sos")
    return sosfilt(sos, x)


def swept_bp_noise(
    rng: np.random.Generator,
    dur: float,
    f0: float,
    f1: float,
    q: float = 2.0,
    curve: float = 1.0,
    gain_env: np.ndarray | None = None,
) -> np.ndarray:
    """State-variable resonant bandpass swept smoothly from f0 to f1."""
    n = max(1, int(round(dur * SR)))
    noise = rng.standard_normal(n)
    out = np.zeros(n, dtype=np.float64)
    u = np.linspace(0.0, 1.0, n)
    fc = f0 * ((f1 / max(f0, 1.0)) ** (u ** curve))
    fc = np.clip(fc, 40.0, SR * 0.42)
    damp = 1.0 / max(q, 0.5)
    f_coeff = 2.0 * np.sin(np.pi * fc / SR)
    low = 0.0
    band = 0.0
    for i in range(n):
        fi = f_coeff[i]
        low += fi * band
        high = noise[i] - low - damp * band
        band += fi * high
        if band > 10.0:
            band = 10.0
        elif band < -10.0:
            band = -10.0
        out[i] = band
    if gain_env is not None:
        out *= ensure_len(gain_env, n)
    mx = np.max(np.abs(out))
    if mx > 1e-8:
        out /= mx
    return out


def env_ad(t: np.ndarray, attack: float, decay_pow: float = 2.0) -> np.ndarray:
    dur = t[-1] if len(t) > 1 else 1e-3
    att = np.clip(t / max(attack, 1e-5), 0.0, 1.0)
    dec = np.clip(1.0 - np.maximum(t - attack, 0.0) / max(dur - attack, 1e-5), 0.0, 1.0) ** decay_pow
    return np.where(t < attack, att, dec)


def env_bell_arc(t: np.ndarray, skew: float = 0.65, power: float = 1.0) -> np.ndarray:
    dur = t[-1] if len(t) > 1 else 1e-3
    u = np.clip(t / max(dur, 1e-5), 0.0, 1.0)
    return (np.sin(np.pi * (u ** skew))) ** power


def env_exp(t: np.ndarray, attack: float, tau: float) -> np.ndarray:
    att = np.clip(t / max(attack, 1e-5), 0.0, 1.0)
    dec = np.exp(-np.maximum(t - attack, 0.0) / max(tau, 1e-5))
    return np.where(t < attack, att, dec)


def pitch_drop_sine(
    dur: float,
    f0: float,
    f1: float,
    tau_pitch: float,
    tau_amp: float,
    attack: float = 0.002,
    sat: float = 1.2,
    harm2: float = 0.0,
) -> np.ndarray:
    t = time_axis(dur)
    f = f1 + (f0 - f1) * np.exp(-t / max(tau_pitch, 1e-5))
    ph = 2.0 * np.pi * np.cumsum(f) / SR
    sig = np.sin(ph)
    if harm2 > 0.0:
        sig += harm2 * np.sin(2.0 * ph)
    env = env_exp(t, attack, tau_amp)
    out = np.tanh(sig * env * sat)
    return out / max(np.max(np.abs(out)), 1e-8)


def modal_bank(
    dur: float,
    partials: list[tuple[float, float, float]],
    attack: float = 0.002,
    pitch_bend_hz: float = 0.0,
    bend_tau: float = 0.015,
    rng: np.random.Generator | None = None,
) -> np.ndarray:
    """
    partials: list of (freq_hz, amp, tau_s).
    """
    t = time_axis(dur)
    out = np.zeros_like(t)
    att = np.clip(t / max(attack, 1e-5), 0.0, 1.0)
    for freq, amp, tau in partials:
        if freq >= SR * 0.46 or freq <= 15.0:
            continue
        ph0 = float(rng.uniform(0.0, 0.4)) if rng is not None else 0.0
        if pitch_bend_hz != 0.0:
            ratio = 1.0 + (pitch_bend_hz / max(freq, 50.0)) * np.exp(-t / max(bend_tau, 1e-4))
            ph = ph0 + 2.0 * np.pi * np.cumsum(freq * ratio) / SR
        else:
            ph = ph0 + 2.0 * np.pi * freq * t
        out += amp * np.sin(ph) * np.exp(-t / max(tau, 1e-4))
    out *= att
    mx = np.max(np.abs(out))
    if mx > 1e-8:
        out /= mx
    return out


def noise_burst(
    rng: np.random.Generator,
    dur: float,
    low: float,
    high: float,
    tau: float,
    attack: float = 0.001,
    order: int = 3,
) -> np.ndarray:
    t = time_axis(dur)
    n = len(t)
    x = rng.standard_normal(n)
    x = bp_filter(x, low, high, order=order)
    x *= env_exp(t, attack, tau)
    mx = np.max(np.abs(x))
    if mx > 1e-8:
        x /= mx
    return x


def soft_clip(x: np.ndarray, drive: float = 1.6) -> np.ndarray:
    y = np.tanh(x * drive)
    norm = math.tanh(drive) if drive > 0 else 1.0
    return y / max(norm, 1e-8)


def add_space(
    x: np.ndarray,
    wet: float = 0.18,
    size: float = 1.0,
    damp_hz: float = 3800.0,
    tail_pad_s: float = 0.0,
) -> np.ndarray:
    """Algorithmic early reflections + diffused Schroeder-like feedback combs."""
    if wet <= 1e-4:
        return x.copy()
    pad = int(round(tail_pad_s * SR))
    if pad > 0:
        dry = np.concatenate([x, np.zeros(pad, dtype=np.float64)])
    else:
        dry = x.copy()
    n = len(dry)

    # Early reflection taps (ms * size)
    er = np.zeros(n, dtype=np.float64)
    taps = [(7.3, 0.34), (13.1, -0.26), (19.7, 0.22), (27.9, -0.18), (38.3, 0.14), (51.7, -0.10)]
    for ms, g in taps:
        d = int(round(ms * size * 0.001 * SR))
        if 0 < d < n:
            er[d:] += dry[:-d] * g

    # Simple multi-tap diffused tail using damped comb delays
    comb_sum = np.zeros(n, dtype=np.float64)
    comb_ms = [29.7, 37.1, 41.3, 47.9]
    fb = min(0.72, 0.42 + 0.20 * size)
    for ms in comb_ms:
        d = max(16, int(round(ms * size * 0.001 * SR)))
        if d >= n:
            continue
        buf = dry + er * 0.65
        y = np.zeros(n, dtype=np.float64)
        # Vectorized block feedback (fast in numpy!)
        a_lp = 1.0 - math.exp(-2.0 * math.pi * min(damp_hz, SR * 0.45) / SR)
        pos = 0
        while pos < n:
            end = min(pos + d, n)
            chunk = buf[pos:end]
            if pos >= d:
                prev = y[pos - d : end - d]
                # light damping inside feedback loop
                y[pos:end] = chunk + fb * prev
            else:
                y[pos:end] = chunk
            pos = end
        # Apply gentle lowpass to each comb output for natural warmth
        comb_sum += lp_filter(y, damp_hz, order=2) * 0.25

    wet_sig = er * 0.45 + comb_sum * 0.85
    # Ensure wet doesn't overwhelm transient
    wet_sig = hp_filter(wet_sig, 90.0, order=1)
    return dry * (1.0 - wet * 0.45) + wet_sig * wet


def taper_edges(x: np.ndarray, fade_in_ms: float = 1.5, fade_out_ms: float = 22.0) -> np.ndarray:
    y = x.copy()
    n = len(y)
    fi = min(int(round(fade_in_ms * 0.001 * SR)), max(1, n // 10))
    fo = min(int(round(fade_out_ms * 0.001 * SR)), max(1, n // 3))
    if fi > 1:
        y[:fi] *= 0.5 * (1.0 - np.cos(np.pi * np.linspace(0.0, 1.0, fi)))
    if fo > 1:
        y[-fo:] *= 0.5 * (1.0 + np.cos(np.pi * np.linspace(0.0, 1.0, fo)))
    return y


def active_rms_db(x: np.ndarray, thresh_db: float = -36.0) -> float:
    th = 10.0 ** (thresh_db / 20.0)
    act = x[np.abs(x) > th]
    if len(act) == 0:
        rms = float(np.sqrt(np.mean(x ** 2)))
    else:
        rms = float(np.sqrt(np.mean(act ** 2)))
    return 20.0 * math.log10(max(rms, 1e-12))


def peak_db(x: np.ndarray) -> float:
    pk = float(np.max(np.abs(x))) if len(x) else 0.0
    return 20.0 * math.log10(max(pk, 1e-12))


def rms_db(x: np.ndarray) -> float:
    r = float(np.sqrt(np.mean(x ** 2))) if len(x) else 0.0
    return 20.0 * math.log10(max(r, 1e-12))


def level_loudness(
    x: np.ndarray,
    target_active_rms_db: float = -12.6,
    min_active_rms_db: float = -14.2,
    max_active_rms_db: float = -10.8,
) -> np.ndarray:
    """
    Gently shape crest factor so every sound sits cleanly in a consistent loudness band
    at -1.0 dBFS peak without squashing punchy transients.
    """
    y = x - np.mean(x)
    pk = np.max(np.abs(y))
    if pk < 1e-8:
        return y
    y = y * (TARGET_PEAK_LIN / pk)

    # Iteratively apply soft saturation/compression if active RMS is too quiet relative to peak
    for _ in range(8):
        cur_act = active_rms_db(y)
        if cur_act >= min_active_rms_db:
            break
        deficit = min(target_active_rms_db - cur_act, 6.0)
        drive = 10.0 ** ((deficit * 0.52) / 20.0)
        y = np.tanh(y * (1.25 * drive))
        y = y * (TARGET_PEAK_LIN / max(np.max(np.abs(y)), 1e-8))

    # If still too hot/dense (e.g. heavily saturated sub-body), shape envelope gently to restore punchy dynamics
    cur_act = active_rms_db(y)
    if cur_act > max_active_rms_db:
        # Compute short-window RMS envelope and expand transients slightly downward
        for _ in range(8):
            cur_act = active_rms_db(y)
            if cur_act <= max_active_rms_db:
                break
            excess = cur_act - max_active_rms_db
            w = min(len(y), max(12, int(0.012 * SR)))
            env = np.convolve(np.abs(y), np.ones(w) / w, mode="same")
            env = env / max(np.max(env), 1e-8)
            exp_p = min(1.5, 0.25 + 0.14 * excess)
            y = y * (0.35 + 0.65 * (env ** exp_p))
            y = y * (TARGET_PEAK_LIN / max(np.max(np.abs(y)), 1e-8))

    return y


def master_and_export_ogg(
    name: str,
    sig: np.ndarray,
    fade_in_ms: float = 1.2,
    fade_out_ms: float = 24.0,
    target_active_db: float = -12.6,
    min_active_db: float = -14.2,
    max_active_db: float = -10.8,
) -> dict:
    """Master to -1.0 dBFS peak, consistent active RMS, export 44.1 kHz mono OGG Vorbis, verify decoded output."""
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    y = sig.astype(np.float64, copy=True)
    y = y - np.mean(y)
    y = taper_edges(y, fade_in_ms=fade_in_ms, fade_out_ms=fade_out_ms)
    y = level_loudness(
        y,
        target_active_rms_db=target_active_db,
        min_active_rms_db=max(min_active_db, -13.6),
        max_active_rms_db=min(max_active_db, -11.0),
    )
    # Re-apply micro edge fade so saturation never lifts endpoints and Vorbis avoids sample-0 pre-ringing
    y = taper_edges(y, fade_in_ms=max(fade_in_ms, 1.2), fade_out_ms=max(min(fade_out_ms, 18.0), 14.0))
    y = y * (TARGET_PEAK_LIN / max(np.max(np.abs(y)), 1e-8))

    out_path = OUT_DIR / f"{name}.ogg"
    pre_scale = 1.0
    best_scale = 1.0
    best_err = 999.0
    measured_pk_db = -1.0
    decoded = y
    for _attempt in range(10):
        write_buf = np.clip(y * pre_scale, -0.999, 0.999).astype(np.float32)
        sf.write(str(out_path), write_buf, SR, format="OGG", subtype="VORBIS")
        decoded, read_sr = sf.read(str(out_path), dtype="float64")
        assert read_sr == SR, f"{name}: unexpected sample rate {read_sr}"
        measured_pk_db = peak_db(decoded)
        err_db = TARGET_PEAK_DB - measured_pk_db
        if abs(err_db) < best_err:
            best_err = abs(err_db)
            best_scale = pre_scale
        if abs(err_db) <= 0.06:
            break
        # Damped multiplicative update avoids Vorbis quantization oscillation
        pre_scale *= 10.0 ** ((err_db * 0.82) / 20.0)
        pre_scale = min(pre_scale, 1.25 / max(float(np.max(np.abs(y))), 1e-8))

    # Re-write with best verified scale if final attempt drifted
    if abs(TARGET_PEAK_DB - measured_pk_db) > best_err + 1e-4:
        write_buf = np.clip(y * best_scale, -0.999, 0.999).astype(np.float32)
        sf.write(str(out_path), write_buf, SR, format="OGG", subtype="VORBIS")
        decoded, _ = sf.read(str(out_path), dtype="float64")
        measured_pk_db = peak_db(decoded)

    # Hard ceiling safety so decoded peak never exceeds -0.88 dBFS
    if measured_pk_db > -0.88:
        pre_scale = best_scale * (10.0 ** ((-1.02 - measured_pk_db) / 20.0))
        write_buf = np.clip(y * pre_scale, -0.999, 0.999).astype(np.float32)
        sf.write(str(out_path), write_buf, SR, format="OGG", subtype="VORBIS")
        decoded, _ = sf.read(str(out_path), dtype="float64")
        measured_pk_db = peak_db(decoded)

    info = sf.info(str(out_path))
    return {
        "file": f"sfx/{name}.ogg",
        "name": name,
        "format": info.format,
        "subtype": info.subtype,
        "samplerate": info.samplerate,
        "channels": info.channels,
        "frames": int(len(decoded)),
        "duration_s": round(len(decoded) / SR, 3),
        "peak_dbfs": round(measured_pk_db, 2),
        "rms_dbfs": round(rms_db(decoded), 2),
        "active_rms_dbfs": round(active_rms_db(decoded), 2),
        "dc_offset": round(float(np.mean(decoded)), 6),
        "bytes": int(os.path.getsize(out_path)),
    }


# =====================================================================
# Synthesis Recipes (55 SFX)
# =====================================================================

def make_hit(variant: int) -> np.ndarray:
    rng = np.random.default_rng(100 + variant)
    ps = [1.0, 1.07, 0.93][variant]
    dur = [0.19, 0.18, 0.21][variant]
    body = pitch_drop_sine(dur, 172.0 * ps, 48.0 * ps, 0.022, 0.048, attack=0.001, sat=1.25, harm2=0.18)
    snap = noise_burst(rng, 0.055, 1900.0 * ps, 5600.0 * ps, 0.011, attack=0.0005)
    crunch = noise_burst(rng, 0.085, 550.0 * ps, 1800.0 * ps, 0.020, attack=0.001)
    steel = modal_bank(
        0.13,
        [(820.0 * ps, 0.4, 0.022), (1680.0 * ps, 0.28, 0.018), (2890.0 * ps, 0.18, 0.012)],
        attack=0.0006,
        pitch_bend_hz=60.0,
        bend_tau=0.012,
        rng=rng,
    )
    dry = mix_layers((body, 0.92, 0.0), (crunch, 0.58, 0.0), (snap, 0.52, 0.0), (steel, 0.30, 0.001))
    return add_space(soft_clip(dry, 1.15), wet=0.08, size=0.6, damp_hz=3600.0)


def make_hit_crit(variant: int) -> np.ndarray:
    rng = np.random.default_rng(120 + variant)
    ps = [1.0, 1.06, 0.94][variant]
    dur = [0.39, 0.36, 0.42][variant]
    sub = pitch_drop_sine(dur, 195.0 * ps, 40.0 * ps, 0.032, 0.115, attack=0.001, sat=2.0, harm2=0.28)
    crunch = noise_burst(rng, 0.09, 900.0 * ps, 6500.0 * ps, 0.018, attack=0.0005)
    # Bright futuristic-crystal / steel sting
    ring = modal_bank(
        dur,
        [
            (1174.7 * ps, 0.50, 0.11),   # D6
            (1760.0 * ps, 0.46, 0.13),   # A6
            (2637.0 * ps, 0.34, 0.10),   # E7
            (3520.0 * ps, 0.24, 0.085),
            (4698.6 * ps, 0.14, 0.065),
        ],
        attack=0.001,
        pitch_bend_hz=120.0,
        bend_tau=0.015,
        rng=rng,
    )
    shimmer = swept_bp_noise(
        rng, 0.22, 4200.0 * ps, 1600.0 * ps, q=3.2, curve=0.8,
        gain_env=env_ad(time_axis(0.22), 0.005, 1.8),
    )
    dry = mix_layers((sub, 0.90, 0.0), (crunch, 0.58, 0.0), (ring, 0.62, 0.002), (shimmer, 0.28, 0.004))
    return add_space(soft_clip(dry, 1.35), wet=0.18, size=0.95, damp_hz=5200.0)


def make_block(variant: int) -> np.ndarray:
    rng = np.random.default_rng(140 + variant)
    ps = [1.0, 1.055, 0.945][variant]
    dur = [0.30, 0.28, 0.32][variant]
    # Forged iron kite-shield modal strike
    plate = modal_bank(
        dur,
        [
            (478.0 * ps, 0.65, 0.095),
            (896.0 * ps, 0.52, 0.078),
            (1432.0 * ps, 0.42, 0.058),
            (2185.0 * ps, 0.30, 0.045),
            (3420.0 * ps, 0.20, 0.032),
        ],
        attack=0.0008,
        pitch_bend_hz=45.0,
        bend_tau=0.010,
        rng=rng,
    )
    thud = pitch_drop_sine(0.16, 155.0 * ps, 58.0 * ps, 0.018, 0.055, attack=0.001, sat=1.7, harm2=0.18)
    clank = noise_burst(rng, 0.045, 1500.0 * ps, 6200.0 * ps, 0.009, attack=0.0004)
    scrape = swept_bp_noise(
        rng, 0.09, 2800.0 * ps, 1100.0 * ps, q=3.8, curve=0.9,
        gain_env=env_ad(time_axis(0.09), 0.002, 2.2),
    )
    dry = mix_layers((plate, 0.85, 0.0), (thud, 0.72, 0.0), (clank, 0.52, 0.0), (scrape, 0.24, 0.003))
    return add_space(soft_clip(dry, 1.35), wet=0.15, size=0.85, damp_hz=4400.0)


def make_guard_break() -> np.ndarray:
    rng = np.random.default_rng(160)
    dur = 0.56
    sub = pitch_drop_sine(dur, 165.0, 35.0, 0.055, 0.22, attack=0.001, sat=2.1, harm2=0.35)
    clang = modal_bank(
        0.42,
        [(430.0, 0.65, 0.14), (770.0, 0.50, 0.11), (1210.0, 0.42, 0.09), (1990.0, 0.32, 0.07)],
        attack=0.001,
        pitch_bend_hz=-55.0,
        bend_tau=0.04,
        rng=rng,
    )
    # Spirit-seal / glass shatter cascade
    shards = np.zeros(int(round(dur * SR)), dtype=np.float64)
    for k in range(10):
        delay = int(round((0.008 + k * 0.022 + rng.uniform(0.0, 0.012)) * SR))
        f_base = rng.uniform(2400.0, 6200.0)
        sdur = rng.uniform(0.05, 0.12)
        s = modal_bank(
            sdur,
            [(f_base, 0.6, sdur * 0.32), (f_base * 1.47, 0.35, sdur * 0.25)],
            attack=0.0005,
            rng=rng,
        )
        end = min(len(shards), delay + len(s))
        if end > delay:
            shards[delay:end] += s[: end - delay] * rng.uniform(0.28, 0.52)
    burst = noise_burst(rng, 0.16, 1200.0, 7500.0, 0.045, attack=0.001)
    dry = mix_layers((sub, 0.90, 0.0), (clang, 0.72, 0.0), (burst, 0.55, 0.0), (shards, 0.65, 0.0))
    return add_space(soft_clip(dry, 1.5), wet=0.22, size=1.1, damp_hz=5000.0)


def make_dash(variant: int) -> np.ndarray:
    rng = np.random.default_rng(180 + variant)
    ps = [1.0, 1.09, 0.92][variant]
    dur = [0.23, 0.22, 0.25][variant]
    t = time_axis(dur)
    env = env_bell_arc(t, skew=0.48, power=1.15)
    whoosh_hi = swept_bp_noise(rng, dur, 3800.0 * ps, 900.0 * ps, q=1.9, curve=0.85, gain_env=env)
    whoosh_lo = swept_bp_noise(rng, dur, 950.0 * ps, 280.0 * ps, q=1.5, curve=0.95, gain_env=env)
    snap = noise_burst(rng, 0.045, 2200.0 * ps, 6500.0 * ps, 0.010, attack=0.001)
    sheen = modal_bank(
        dur * 0.85,
        [(1320.0 * ps, 0.22, 0.045), (1980.0 * ps, 0.16, 0.038)],
        attack=0.015,
        pitch_bend_hz=-240.0,
        bend_tau=0.09,
        rng=rng,
    )
    dry = mix_layers((whoosh_hi, 0.78, 0.0), (whoosh_lo, 0.50, 0.0), (snap, 0.42, 0.002), (sheen, 0.20, 0.01))
    return add_space(dry, wet=0.10, size=0.7, damp_hz=4500.0)


def make_step_back(variant: int) -> np.ndarray:
    rng = np.random.default_rng(200 + variant)
    ps = [1.0, 0.93][variant]
    dur = [0.25, 0.27][variant]
    t = time_axis(dur)
    env = env_bell_arc(t, skew=0.55, power=1.1)
    cloth = swept_bp_noise(rng, dur, 1400.0 * ps, 420.0 * ps, q=1.7, curve=0.9, gain_env=env)
    # Armored heel scrape & firm plant
    boot = pitch_drop_sine(0.095, 132.0 * ps, 52.0 * ps, 0.018, 0.038, attack=0.001, sat=1.6)
    grit = noise_burst(rng, 0.08, 1200.0 * ps, 3800.0 * ps, 0.022, attack=0.001)
    tuck = modal_bank(
        0.09,
        [(520.0 * ps, 0.35, 0.022), (980.0 * ps, 0.22, 0.016)],
        attack=0.001,
        rng=rng,
    )
    dry = mix_layers((cloth, 0.65, 0.0), (boot, 0.78, 0.005), (grit, 0.44, 0.008), (tuck, 0.32, 0.025), (boot, 0.58, 0.145))
    return add_space(soft_clip(dry, 1.25), wet=0.10, size=0.7, damp_hz=3400.0)


def make_footstep(variant: int) -> np.ndarray:
    rng = np.random.default_rng(220 + variant)
    ps = [1.0, 1.11, 0.91][variant]
    dur = [0.11, 0.10, 0.125][variant]
    heel = pitch_drop_sine(dur, 128.0 * ps, 46.0 * ps, 0.015, 0.032, attack=0.001, sat=1.45)
    grit = noise_burst(rng, dur * 0.9, 1350.0 * ps, 4400.0 * ps, 0.020, attack=0.0015)
    stone = modal_bank(
        0.06,
        [(310.0 * ps, 0.32, 0.014), (690.0 * ps, 0.24, 0.011)],
        attack=0.0008,
        rng=rng,
    )
    dry = mix_layers((heel, 0.82, 0.0), (grit, 0.52, 0.004), (stone, 0.32, 0.0))
    return add_space(dry, wet=0.08, size=0.55, damp_hz=3200.0)


def make_swing(variant: int) -> np.ndarray:
    rng = np.random.default_rng(240 + variant)
    ps = [1.0, 1.08, 0.92][variant]
    dur = [0.18, 0.17, 0.20][variant]
    t = time_axis(dur)
    env = env_bell_arc(t, skew=0.52, power=1.1)
    air = swept_bp_noise(rng, dur, 3200.0 * ps, 820.0 * ps, q=2.4, curve=0.9, gain_env=env)
    edge = swept_bp_noise(rng, dur * 0.85, 5200.0 * ps, 2100.0 * ps, q=5.0, curve=0.75, gain_env=env_bell_arc(time_axis(dur * 0.85), 0.45, 1.4))
    low = swept_bp_noise(rng, dur, 800.0 * ps, 290.0 * ps, q=1.5, curve=1.0, gain_env=env)
    dry = mix_layers((air, 0.82, 0.0), (edge, 0.34, 0.005), (low, 0.40, 0.0))
    return add_space(dry, wet=0.06, size=0.55, damp_hz=4800.0)


def make_swing_heavy(variant: int) -> np.ndarray:
    rng = np.random.default_rng(260 + variant)
    ps = [1.0, 1.05, 0.94][variant]
    dur = [0.30, 0.28, 0.32][variant]
    t = time_axis(dur)
    env = env_bell_arc(t, skew=0.56, power=1.05)
    air = swept_bp_noise(rng, dur, 1850.0 * ps, 360.0 * ps, q=2.0, curve=0.95, gain_env=env)
    edge = swept_bp_noise(rng, dur * 0.9, 3900.0 * ps, 1150.0 * ps, q=4.2, curve=0.8, gain_env=env_bell_arc(time_axis(dur * 0.9), 0.5, 1.25))
    body = pitch_drop_sine(dur * 0.85, 148.0 * ps, 62.0 * ps, 0.08, 0.11, attack=0.015, sat=1.35)
    dry = mix_layers((air, 0.88, 0.0), (edge, 0.36, 0.008), (body, 0.52, 0.01))
    return add_space(dry, wet=0.11, size=0.75, damp_hz=3900.0)


def make_skill_shieldquake() -> np.ndarray:
    rng = np.random.default_rng(300)
    dur = 0.64
    leap = swept_bp_noise(rng, 0.12, 1600.0, 420.0, q=2.0, gain_env=env_bell_arc(time_axis(0.12), 0.7, 1.0))
    seismic = pitch_drop_sine(dur - 0.06, 118.0, 32.0, 0.065, 0.26, attack=0.001, sat=2.2, harm2=0.35)
    stone = noise_burst(rng, 0.28, 220.0, 2900.0, 0.065, attack=0.001)
    # Bronze shrine stun ring
    ring = modal_bank(
        dur - 0.06,
        [(587.3, 0.52, 0.20), (880.0, 0.34, 0.16), (1192.0, 0.26, 0.13), (1745.0, 0.18, 0.10)],
        attack=0.0015,
        pitch_bend_hz=-18.0,
        bend_tau=0.08,
        rng=rng,
    )
    dry = mix_layers((leap, 0.45, 0.0), (seismic, 0.95, 0.075), (stone, 0.68, 0.075), (ring, 0.56, 0.078))
    return add_space(soft_clip(dry, 1.5), wet=0.26, size=1.15, damp_hz=3800.0)


def make_skill_breakthrough() -> np.ndarray:
    rng = np.random.default_rng(310)
    dur = 0.42
    t = time_axis(dur)
    rush = swept_bp_noise(rng, 0.28, 420.0, 2500.0, q=2.4, curve=1.2, gain_env=env_bell_arc(time_axis(0.28), 0.72, 1.1))
    # Armored sprint thumps
    step1 = pitch_drop_sine(0.08, 130.0, 50.0, 0.014, 0.03, attack=0.001, sat=1.5)
    step2 = pitch_drop_sine(0.08, 140.0, 52.0, 0.014, 0.03, attack=0.001, sat=1.5)
    # Piercing metallic pike lock-in
    pierce = modal_bank(
        0.24,
        [(940.0, 0.45, 0.07), (1880.0, 0.38, 0.055), (3120.0, 0.28, 0.04)],
        attack=0.0008,
        pitch_bend_hz=110.0,
        bend_tau=0.012,
        rng=rng,
    )
    punct = pitch_drop_sine(0.20, 180.0, 58.0, 0.02, 0.075, attack=0.001, sat=1.8)
    dry = mix_layers((rush, 0.80, 0.0), (step1, 0.55, 0.03), (step2, 0.60, 0.13), (punct, 0.85, 0.20), (pierce, 0.65, 0.20))
    return add_space(soft_clip(dry, 1.35), wet=0.14, size=0.85, damp_hz=4500.0)


def make_skill_guardians_roar() -> np.ndarray:
    rng = np.random.default_rng(320)
    dur = 0.78
    # Shield plant metallic clank
    plant = modal_bank(
        0.18,
        [(465.0, 0.62, 0.06), (890.0, 0.45, 0.045), (1490.0, 0.30, 0.032)],
        attack=0.0008,
        rng=rng,
    )
    plant_thud = pitch_drop_sine(0.14, 150.0, 55.0, 0.018, 0.045, attack=0.001, sat=1.6)
    # Non-vocal Japanese horagai / bronze horn + deep taiko shockwave
    t_horn = time_axis(0.62)
    f_h = 110.0 * (1.0 + 0.04 * np.sin(2.0 * np.pi * 5.2 * t_horn))
    ph = 2.0 * np.pi * np.cumsum(f_h) / SR
    horn_raw = (
        0.60 * np.sin(ph)
        + 0.45 * np.sin(1.498 * ph)   # warm fifth
        + 0.38 * np.sin(2.0 * ph)
        + 0.22 * np.sin(3.0 * ph)
    )
    horn = lp_filter(np.tanh(horn_raw * 1.45), 980.0, order=3) * env_bell_arc(t_horn, 0.34, 1.15)
    taiko = pitch_drop_sine(0.55, 112.0, 42.0, 0.055, 0.24, attack=0.002, sat=2.0, harm2=0.25)
    shock = swept_bp_noise(rng, 0.50, 950.0, 180.0, q=1.3, curve=0.9, gain_env=env_ad(time_axis(0.50), 0.015, 1.6))
    dry = mix_layers(
        (plant, 0.65, 0.0),
        (plant_thud, 0.65, 0.0),
        (taiko, 0.90, 0.14),
        (horn, 0.68, 0.145),
        (shock, 0.58, 0.14),
    )
    return add_space(soft_clip(dry, 1.45), wet=0.28, size=1.25, damp_hz=3200.0)


def make_skill_shield_bash() -> np.ndarray:
    rng = np.random.default_rng(330)
    dur = 0.38
    sub = pitch_drop_sine(dur, 175.0, 44.0, 0.028, 0.115, attack=0.001, sat=2.0, harm2=0.28)
    iron = modal_bank(
        0.30,
        [(490.0, 0.68, 0.085), (920.0, 0.50, 0.068), (1560.0, 0.38, 0.052), (2420.0, 0.24, 0.036)],
        attack=0.0008,
        pitch_bend_hz=55.0,
        bend_tau=0.012,
        rng=rng,
    )
    burst = swept_bp_noise(rng, 0.22, 2200.0, 480.0, q=1.6, curve=0.85, gain_env=env_ad(time_axis(0.22), 0.002, 1.9))
    dry = mix_layers((sub, 0.95, 0.0), (iron, 0.80, 0.001), (burst, 0.56, 0.002))
    return add_space(soft_clip(dry, 1.5), wet=0.14, size=0.85, damp_hz=4000.0)


def make_skill_crystal_flurry_cut(variant: int) -> np.ndarray:
    rng = np.random.default_rng(340 + variant)
    # Hirajoshi / D-minor crystal glint pitches so 10 rapid alternating cuts feel musical
    pitches = [1174.7, 1318.5, 1760.0]  # D6, E6, A6
    f0 = pitches[variant]
    dur = [0.13, 0.12, 0.14][variant]
    slice_air = swept_bp_noise(
        rng, dur, 5800.0 + variant * 400.0, 1800.0, q=3.2, curve=0.8,
        gain_env=env_ad(time_axis(dur), 0.002, 1.9),
    )
    glint = modal_bank(
        dur,
        [(f0, 0.55, 0.048), (f0 * 1.5, 0.35, 0.038), (f0 * 2.02, 0.20, 0.028)],
        attack=0.0008,
        pitch_bend_hz=90.0,
        bend_tau=0.010,
        rng=rng,
    )
    tick = pitch_drop_sine(0.06, 280.0, 95.0, 0.010, 0.022, attack=0.0006, sat=1.4)
    dry = mix_layers((slice_air, 0.72, 0.0), (glint, 0.62, 0.001), (tick, 0.45, 0.0))
    return add_space(dry, wet=0.12, size=0.75, damp_hz=5800.0)


def make_skill_crystal_flurry_fan() -> np.ndarray:
    rng = np.random.default_rng(350)
    dur = 0.48
    wide = swept_bp_noise(
        rng, 0.32, 4600.0, 720.0, q=1.9, curve=0.85,
        gain_env=env_bell_arc(time_axis(0.32), 0.48, 1.1),
    )
    sub = pitch_drop_sine(0.36, 190.0, 46.0, 0.035, 0.13, attack=0.001, sat=1.8, harm2=0.22)
    # Cascading Hirajoshi crystal shimmer chord
    chord_freqs = [880.0, 1174.7, 1318.5, 1760.0, 2349.3, 2637.0]
    layers = [(wide, 0.72, 0.0), (sub, 0.80, 0.0)]
    for i, f in enumerate(chord_freqs):
        c = modal_bank(0.34, [(f, 0.55, 0.12), (f * 2.01, 0.22, 0.07)], attack=0.001, rng=rng)
        layers.append((c, 0.34, i * 0.018))
    dry = mix_layers(*layers)
    return add_space(soft_clip(dry, 1.3), wet=0.26, size=1.1, damp_hz=6400.0)


def make_skill_passing_cut() -> np.ndarray:
    rng = np.random.default_rng(360)
    dur = 0.35
    # Doppler-like zip + twin cross-cut steel stings
    zip_env = env_bell_arc(time_axis(0.20), 0.42, 1.2)
    zip_air = swept_bp_noise(rng, 0.20, 5200.0, 950.0, q=2.6, curve=0.75, gain_env=zip_env)
    cut1 = modal_bank(0.16, [(1480.0, 0.48, 0.048), (2960.0, 0.28, 0.035)], attack=0.0006, pitch_bend_hz=180.0, bend_tau=0.012, rng=rng)
    cut2 = modal_bank(0.20, [(1760.0, 0.52, 0.062), (2637.0, 0.32, 0.045), (3951.0, 0.18, 0.03)], attack=0.0006, pitch_bend_hz=-140.0, bend_tau=0.015, rng=rng)
    thump = pitch_drop_sine(0.18, 175.0, 52.0, 0.022, 0.068, attack=0.001, sat=1.7)
    dry = mix_layers((zip_air, 0.85, 0.0), (cut1, 0.56, 0.06), (cut2, 0.62, 0.135), (thump, 0.72, 0.135))
    return add_space(soft_clip(dry, 1.3), wet=0.14, size=0.85, damp_hz=5600.0)


def make_skill_blade_spiral() -> np.ndarray:
    rng = np.random.default_rng(370)
    dur = 0.50
    t = time_axis(dur)
    # Modulated swirling dual-blade cyclone
    env = env_bell_arc(t, 0.48, 1.05)
    lfo = 0.58 + 0.42 * np.sin(2.0 * np.pi * 6.5 * t)
    wind = swept_bp_noise(rng, dur, 1200.0, 3400.0, q=2.5, curve=0.9, gain_env=env * lfo)
    wind2 = swept_bp_noise(rng, dur, 3600.0, 900.0, q=2.2, curve=1.05, gain_env=env * (1.15 - 0.5 * lfo))
    # Metallic edge hum
    f_hum = 587.3 + 220.0 * np.sin(2.0 * np.pi * 3.25 * t)
    ph = 2.0 * np.pi * np.cumsum(f_hum) / SR
    hum = (0.5 * np.sin(ph) + 0.3 * np.sin(2.0 * ph)) * env * lfo
    hit1 = pitch_drop_sine(0.15, 160.0, 55.0, 0.02, 0.055, attack=0.001, sat=1.5)
    dry = mix_layers((wind, 0.80, 0.0), (wind2, 0.65, 0.02), (hum, 0.32, 0.0), (hit1, 0.65, 0.06), (hit1, 0.72, 0.25))
    return add_space(soft_clip(dry, 1.25), wet=0.18, size=0.95, damp_hz=5200.0)


def make_skill_leaping_slash() -> np.ndarray:
    rng = np.random.default_rng(380)
    dur = 0.48
    # Upward spring
    spring = swept_bp_noise(rng, 0.16, 700.0, 3400.0, q=2.4, curve=0.85, gain_env=env_bell_arc(time_axis(0.16), 0.55, 1.0))
    # Midair spin slice
    spin = swept_bp_noise(rng, 0.15, 4200.0, 1500.0, q=3.8, curve=0.9, gain_env=env_bell_arc(time_axis(0.15), 0.48, 1.15))
    glint = modal_bank(0.16, [(1568.0, 0.40, 0.05), (2349.3, 0.25, 0.038)], attack=0.001, rng=rng)
    # Downward twin-blade landing
    land_sub = pitch_drop_sine(0.24, 170.0, 42.0, 0.03, 0.10, attack=0.001, sat=1.9, harm2=0.25)
    land_cr = noise_burst(rng, 0.12, 800.0, 4800.0, 0.028, attack=0.001)
    dry = mix_layers((spring, 0.68, 0.0), (spin, 0.62, 0.11), (glint, 0.40, 0.12), (land_sub, 0.92, 0.24), (land_cr, 0.55, 0.24))
    return add_space(soft_clip(dry, 1.4), wet=0.16, size=0.9, damp_hz=4800.0)


def _bonsho_bell(
    dur: float,
    f0: float,
    rng: np.random.Generator,
    beating_hz: float = 1.6,
    brightness: float = 1.0,
) -> np.ndarray:
    """Authentic Japanese bronze bonsho temple bell with inharmonic unari beating pairs."""
    ratios = [
        (1.000, 1.00, 0.72),
        (1.000 + beating_hz / f0, 0.65, 0.68),   # unari shimmer beat
        (2.000, 0.62 * brightness, 0.52),
        (2.756, 0.48 * brightness, 0.38),
        (3.412, 0.36 * brightness, 0.28),
        (4.115, 0.26 * brightness, 0.21),
        (5.430, 0.16 * brightness, 0.14),
        (6.780, 0.10 * brightness, 0.10),
    ]
    partials = [(f0 * r, amp, dur * tau_f) for r, amp, tau_f in ratios]
    return modal_bank(dur, partials, attack=0.004, pitch_bend_hz=f0 * 0.035, bend_tau=0.045, rng=rng)


def make_boss_bell_slam() -> np.ndarray:
    rng = np.random.default_rng(400)
    dur = 1.18
    # Monumental crimson bonsho strike + seismic cavern shatter
    bell = _bonsho_bell(dur, 98.0, rng, beating_hz=1.8, brightness=1.15)
    sub = pitch_drop_sine(dur, 128.0, 30.0, 0.08, 0.40, attack=0.001, sat=2.4, harm2=0.40)
    striker = noise_burst(rng, 0.14, 180.0, 2200.0, 0.035, attack=0.001)
    shatter = noise_burst(rng, 0.42, 450.0, 4200.0, 0.10, attack=0.002)
    dry = mix_layers((sub, 0.95, 0.0), (bell, 0.88, 0.003), (striker, 0.72, 0.0), (shatter, 0.48, 0.015))
    return add_space(soft_clip(dry, 1.55), wet=0.34, size=1.45, damp_hz=3200.0)


def make_boss_claw_sweep(variant: int) -> np.ndarray:
    rng = np.random.default_rng(410 + variant)
    ps = [1.0, 0.91][variant]
    dur = [0.35, 0.38][variant]
    t = time_axis(dur)
    env = env_bell_arc(t, 0.50, 1.05)
    roar = swept_bp_noise(rng, dur, 920.0 * ps, 185.0 * ps, q=1.7, curve=0.95, gain_env=env)
    scrape = swept_bp_noise(rng, dur * 0.85, 4800.0 * ps, 1750.0 * ps, q=4.5, curve=0.8, gain_env=env_bell_arc(time_axis(dur * 0.85), 0.46, 1.2))
    weight = pitch_drop_sine(dur * 0.85, 130.0 * ps, 48.0 * ps, 0.06, 0.14, attack=0.01, sat=1.6)
    dry = mix_layers((roar, 0.90, 0.0), (scrape, 0.42, 0.01), (weight, 0.62, 0.015))
    return add_space(soft_clip(dry, 1.3), wet=0.22, size=1.15, damp_hz=3600.0)


def make_boss_echoing_toll() -> np.ndarray:
    rng = np.random.default_rng(420)
    dur = 1.28
    bell = _bonsho_bell(dur, 146.83, rng, beating_hz=1.6, brightness=1.05)  # D3
    wood = pitch_drop_sine(0.18, 175.0, 65.0, 0.025, 0.065, attack=0.002, sat=1.6)
    hit = noise_burst(rng, 0.09, 300.0, 2600.0, 0.022, attack=0.001)
    dry = mix_layers((bell, 0.95, 0.0), (wood, 0.58, 0.0), (hit, 0.42, 0.0))
    return add_space(soft_clip(dry, 1.25), wet=0.38, size=1.55, damp_hz=3400.0)


def make_boss_echo_wave() -> np.ndarray:
    rng = np.random.default_rng(430)
    dur = 0.96
    # Delayed West-Bell ghostly reverberation — clearly distinct from the initial dry toll
    bell = _bonsho_bell(dur, 142.5, rng, beating_hz=2.9, brightness=0.72)  # slightly lower & wetter
    bell = bp_filter(bell, 110.0, 1850.0, order=2)
    env = env_bell_arc(time_axis(dur), 0.30, 1.15)
    sea_wave = swept_bp_noise(rng, dur, 1100.0, 280.0, q=1.8, curve=1.0, gain_env=env)
    dry = mix_layers((bell * env, 0.85, 0.0), (sea_wave, 0.55, 0.0))
    return add_space(dry, wet=0.45, size=1.7, damp_hz=2400.0)


def make_boss_phase2_toll() -> np.ndarray:
    rng = np.random.default_rng(440)
    dur = 1.48
    bell_lo = _bonsho_bell(dur, 110.0, rng, beating_hz=1.7, brightness=1.1)     # A2
    bell_hi = _bonsho_bell(dur - 0.14, 164.8, rng, beating_hz=2.1, brightness=0.9)  # E3 fifth
    sub_swell = pitch_drop_sine(dur, 92.0, 38.0, 0.25, 0.65, attack=0.04, sat=2.0, harm2=0.30)
    # Dark violet rising tension shimmer
    tension = swept_bp_noise(
        rng, 1.05, 260.0, 2400.0, q=2.6, curve=1.3,
        gain_env=env_bell_arc(time_axis(1.05), 0.68, 1.3),
    )
    dry = mix_layers((bell_lo, 0.90, 0.0), (bell_hi, 0.62, 0.14), (sub_swell, 0.78, 0.0), (tension, 0.48, 0.06))
    return add_space(soft_clip(dry, 1.45), wet=0.38, size=1.6, damp_hz=3600.0)


def make_monster_windup(variant: int) -> np.ndarray:
    rng = np.random.default_rng(460 + variant)
    ps = [1.0, 1.08][variant]
    dur = [0.50, 0.54][variant]
    t = time_axis(dur)
    # Eerie ritual cave-wind inhale + faint muted shrine chime (replaces hated sci-fi sine alarm!)
    swell_env = (np.clip(t / (dur * 0.82), 0.0, 1.0) ** 1.7) * np.clip((dur - t) / (dur * 0.18), 0.0, 1.0)
    inhale = swept_bp_noise(rng, dur, 220.0 * ps, 1150.0 * ps, q=2.4, curve=1.25, gain_env=swell_env)
    # Subtle dissonant ritual bell hum
    tone = (
        0.55 * np.sin(2.0 * np.pi * (293.66 * ps) * t)
        + 0.35 * np.sin(2.0 * np.pi * (311.13 * ps) * t)  # minor-second tension
    ) * swell_env
    dry = mix_layers((inhale, 0.82, 0.0), (tone, 0.36, 0.0))
    return add_space(dry, wet=0.26, size=1.2, damp_hz=2900.0)


def make_monster_swipe(variant: int) -> np.ndarray:
    rng = np.random.default_rng(480 + variant)
    ps = [1.0, 0.92][variant]
    dur = [0.23, 0.25][variant]
    t = time_axis(dur)
    env = env_bell_arc(t, 0.50, 1.1)
    whip = swept_bp_noise(rng, dur, 1450.0 * ps, 410.0 * ps, q=2.1, curve=0.95, gain_env=env)
    crackle = noise_burst(rng, 0.10, 2200.0 * ps, 5800.0 * ps, 0.025, attack=0.002)
    dry = mix_layers((whip, 0.90, 0.0), (crackle, 0.34, 0.015))
    return add_space(dry, wet=0.14, size=0.85, damp_hz=3600.0)


def make_monster_death() -> np.ndarray:
    rng = np.random.default_rng(500)
    dur = 0.74
    t = time_axis(dur)
    # Hollow cloth collapse + ascending ghostly violet-mote release chime
    collapse = pitch_drop_sine(0.40, 195.0, 58.0, 0.09, 0.16, attack=0.008, sat=1.35)
    motes = swept_bp_noise(
        rng, dur, 520.0, 2800.0, q=3.0, curve=1.1,
        gain_env=env_bell_arc(t, 0.42, 1.25),
    )
    release = modal_bank(
        dur,
        [(440.0, 0.45, 0.22), (587.3, 0.35, 0.25), (880.0, 0.25, 0.20)],
        attack=0.035,
        pitch_bend_hz=28.0,
        bend_tau=0.25,
        rng=rng,
    )
    dry = mix_layers((collapse, 0.72, 0.0), (motes, 0.58, 0.02), (release, 0.55, 0.05))
    return add_space(dry, wet=0.34, size=1.35, damp_hz=4200.0)


def make_crab_snap(variant: int) -> np.ndarray:
    rng = np.random.default_rng(510 + variant)
    ps = [1.0, 1.09][variant]
    dur = [0.17, 0.19][variant]
    # Dry chitinous double-click pincer snap
    shell1 = modal_bank(
        0.07,
        [(740.0 * ps, 0.65, 0.015), (1420.0 * ps, 0.55, 0.012), (2480.0 * ps, 0.38, 0.008)],
        attack=0.0005,
        pitch_bend_hz=120.0,
        bend_tau=0.008,
        rng=rng,
    )
    shell2 = modal_bank(
        0.09,
        [(690.0 * ps, 0.72, 0.018), (1680.0 * ps, 0.58, 0.014), (3150.0 * ps, 0.34, 0.009)],
        attack=0.0004,
        pitch_bend_hz=90.0,
        bend_tau=0.007,
        rng=rng,
    )
    clack = noise_burst(rng, 0.03, 1800.0 * ps, 6200.0 * ps, 0.006, attack=0.0004)
    splash = noise_burst(rng, 0.08, 900.0, 3200.0, 0.022, attack=0.002)
    dry = mix_layers((shell1, 0.60, 0.0), (clack, 0.50, 0.0), (shell2, 0.90, 0.045), (clack, 0.62, 0.045), (splash, 0.25, 0.05))
    return add_space(dry, wet=0.09, size=0.65, damp_hz=4800.0)


def make_hurt(variant: int) -> np.ndarray:
    rng = np.random.default_rng(530 + variant)
    ps = [1.0, 0.93][variant]
    dur = [0.23, 0.25][variant]
    # Non-vocal leather/cloth impact thump (safe to keep ON by default!)
    thump = pitch_drop_sine(dur, 144.0 * ps, 44.0 * ps, 0.026, 0.062, attack=0.001, sat=1.3, harm2=0.22)
    rip = noise_burst(rng, 0.14, 380.0 * ps, 2100.0 * ps, 0.032, attack=0.001)
    tense = modal_bank(0.18, [(290.0 * ps, 0.42, 0.055), (415.0 * ps, 0.30, 0.045)], attack=0.002, pitch_bend_hz=-35.0, bend_tau=0.05, rng=rng)
    dry = mix_layers((thump, 0.95, 0.0), (rip, 0.62, 0.0), (tense, 0.38, 0.005))
    return add_space(soft_clip(dry, 1.15), wet=0.14, size=0.85, damp_hz=2800.0)


def make_hero_death() -> np.ndarray:
    rng = np.random.default_rng(550)
    dur = 1.18
    # Weighty solemn collapse tuned to sound graceful during 0.3x slow-motion
    drop = pitch_drop_sine(dur, 118.0, 32.0, 0.14, 0.50, attack=0.005, sat=2.0, harm2=0.25)
    wind = swept_bp_noise(rng, dur, 720.0, 140.0, q=1.5, curve=0.95, gain_env=env_ad(time_axis(dur), 0.03, 1.45))
    chime = _bonsho_bell(dur, 130.81, rng, beating_hz=1.2, brightness=0.55)  # sombre low C3
    dry = mix_layers((drop, 0.90, 0.0), (wind, 0.52, 0.02), (chime, 0.62, 0.015))
    return add_space(soft_clip(dry, 1.3), wet=0.38, size=1.55, damp_hz=2500.0)


def make_respawn() -> np.ndarray:
    rng = np.random.default_rng(560)
    dur = 0.60
    # Warm shrine-lantern materialization (D Yo pentatonic ripple)
    breeze = swept_bp_noise(rng, dur, 480.0, 2600.0, q=2.0, curve=0.95, gain_env=env_bell_arc(time_axis(dur), 0.48, 1.15))
    notes = [587.33, 739.99, 880.0, 1174.66]  # D5, F#5, A5, D6
    layers = [(breeze, 0.42, 0.0)]
    for i, f in enumerate(notes):
        n = modal_bank(0.42, [(f, 0.55, 0.15), (f * 2.0, 0.18, 0.08)], attack=0.004, rng=rng)
        layers.append((n, 0.42, i * 0.055))
    dry = mix_layers(*layers)
    return add_space(dry, wet=0.32, size=1.25, damp_hz=5200.0)


def make_weapon_awaken() -> np.ndarray:
    rng = np.random.default_rng(570)
    dur = 0.98
    # Mid-fight 45% HP Kintsugi golden forging bloom!
    forge = modal_bank(
        dur,
        [(587.33, 0.62, 0.34), (880.0, 0.55, 0.32), (1174.66, 0.48, 0.28), (1760.0, 0.35, 0.24)],
        attack=0.003,
        pitch_bend_hz=24.0,
        bend_tau=0.04,
        rng=rng,
    )
    bloom = swept_bp_noise(rng, dur * 0.9, 600.0, 4800.0, q=2.2, curve=1.15, gain_env=env_bell_arc(time_axis(dur * 0.9), 0.40, 1.25))
    sparkle_notes = [1174.66, 1479.98, 1760.0, 2349.32]
    layers = [(forge, 0.78, 0.0), (bloom, 0.45, 0.02)]
    for i, f in enumerate(sparkle_notes):
        c = modal_bank(0.45, [(f, 0.5, 0.16), (f * 1.5, 0.22, 0.10)], attack=0.002, rng=rng)
        layers.append((c, 0.30, 0.08 + i * 0.06))
    sub = pitch_drop_sine(0.55, 146.8, 55.0, 0.08, 0.24, attack=0.004, sat=1.5)
    layers.append((sub, 0.65, 0.0))
    dry = mix_layers(*layers)
    return add_space(soft_clip(dry, 1.2), wet=0.35, size=1.4, damp_hz=6200.0)


def make_shiori_heal() -> np.ndarray:
    rng = np.random.default_rng(580)
    dur = 0.70
    # Gentle glass furin wind-chime arpeggio (Hirajoshi: D5, E5, F5, A5, D6) + spirit breeze
    pad_t = time_axis(dur)
    pad_env = env_bell_arc(pad_t, 0.42, 1.2)
    breeze = swept_bp_noise(rng, dur, 900.0, 2600.0, q=2.2, curve=0.9, gain_env=pad_env)
    notes = [587.33, 659.25, 880.0, 1174.66]
    layers = [(breeze, 0.36, 0.0)]
    for i, f in enumerate(notes):
        chime = modal_bank(
            0.48,
            [(f, 0.58, 0.18), (f * 2.005, 0.22, 0.10), (f * 3.01, 0.08, 0.06)],
            attack=0.004,
            rng=rng,
        )
        layers.append((chime, 0.42, i * 0.065))
    dry = mix_layers(*layers)
    return add_space(dry, wet=0.36, size=1.35, damp_hz=5800.0)


def make_shiori_cleanse() -> np.ndarray:
    rng = np.random.default_rng(590)
    dur = 0.54
    # Cool coastal seafoam shimmer + purifying twin crystal chimes
    foam = swept_bp_noise(rng, dur, 3600.0, 1100.0, q=1.8, curve=0.9, gain_env=env_bell_arc(time_axis(dur), 0.38, 1.1))
    c1 = modal_bank(0.38, [(1046.5, 0.56, 0.13), (2093.0, 0.24, 0.08)], attack=0.002, rng=rng)
    c2 = modal_bank(0.42, [(1567.98, 0.62, 0.15), (3135.96, 0.22, 0.09)], attack=0.002, rng=rng)
    dry = mix_layers((foam, 0.50, 0.0), (c1, 0.52, 0.04), (c2, 0.58, 0.12))
    return add_space(dry, wet=0.30, size=1.2, damp_hz=6400.0)


# =====================================================================
# Build Manifest (exact 55 files)
# =====================================================================

def build_manifest() -> list[tuple[str, Callable[[], np.ndarray], dict]]:
    m: list[tuple[str, Callable[[], np.ndarray], dict]] = []

    # 1. Core Combat Hits (6)
    for i in range(3):
        m.append((f"hit_{i+1:02d}", lambda v=i: make_hit(v), {"fade_in_ms": 0.6, "fade_out_ms": 20.0, "target_active_db": -12.2, "min_active_db": -13.6}))
    for i in range(3):
        m.append((f"hit_crit_{i+1:02d}", lambda v=i: make_hit_crit(v), {"fade_in_ms": 0.8, "fade_out_ms": 28.0, "target_active_db": -12.0, "min_active_db": -13.5}))

    # 2. Block & Guard Break (4)
    for i in range(3):
        m.append((f"block_{i+1:02d}", lambda v=i: make_block(v), {"fade_in_ms": 0.6, "fade_out_ms": 25.0, "target_active_db": -12.4, "min_active_db": -13.8}))
    m.append(("guard_break", make_guard_break, {"fade_in_ms": 0.8, "fade_out_ms": 35.0, "target_active_db": -12.2, "min_active_db": -13.8}))

    # 3. Dodges & Footsteps (8)
    for i in range(3):
        m.append((f"dash_{i+1:02d}", lambda v=i: make_dash(v), {"fade_in_ms": 1.5, "fade_out_ms": 22.0, "target_active_db": -12.6, "min_active_db": -14.0}))
    for i in range(2):
        m.append((f"step_back_{i+1:02d}", lambda v=i: make_step_back(v), {"fade_in_ms": 1.0, "fade_out_ms": 22.0, "target_active_db": -12.8, "min_active_db": -14.2}))
    for i in range(3):
        m.append((f"footstep_{i+1:02d}", lambda v=i: make_footstep(v), {"fade_in_ms": 0.8, "fade_out_ms": 16.0, "target_active_db": -13.0, "min_active_db": -14.2}))

    # 4. Weapon Swings (6)
    for i in range(3):
        m.append((f"swing_{i+1:02d}", lambda v=i: make_swing(v), {"fade_in_ms": 1.5, "fade_out_ms": 20.0, "target_active_db": -12.6, "min_active_db": -14.0}))
    for i in range(3):
        m.append((f"swing_heavy_{i+1:02d}", lambda v=i: make_swing_heavy(v), {"fade_in_ms": 1.5, "fade_out_ms": 24.0, "target_active_db": -12.4, "min_active_db": -13.8}))

    # 5. Guardian Skills (4)
    m.append(("skill_shieldquake", make_skill_shieldquake, {"fade_in_ms": 1.0, "fade_out_ms": 40.0, "target_active_db": -12.2, "min_active_db": -13.8}))
    m.append(("skill_breakthrough", make_skill_breakthrough, {"fade_in_ms": 1.5, "fade_out_ms": 28.0, "target_active_db": -12.4, "min_active_db": -13.8}))
    m.append(("skill_guardians_roar", make_skill_guardians_roar, {"fade_in_ms": 0.8, "fade_out_ms": 45.0, "target_active_db": -12.0, "min_active_db": -13.6}))
    m.append(("skill_shield_bash", make_skill_shield_bash, {"fade_in_ms": 0.7, "fade_out_ms": 28.0, "target_active_db": -12.2, "min_active_db": -13.6}))

    # 6. Duelist Skills (7)
    for i in range(3):
        m.append((f"skill_crystal_flurry_cut_{i+1:02d}", lambda v=i: make_skill_crystal_flurry_cut(v), {"fade_in_ms": 0.7, "fade_out_ms": 18.0, "target_active_db": -12.8, "min_active_db": -14.2}))
    m.append(("skill_crystal_flurry_fan", make_skill_crystal_flurry_fan, {"fade_in_ms": 1.0, "fade_out_ms": 36.0, "target_active_db": -12.4, "min_active_db": -13.8}))
    m.append(("skill_passing_cut", make_skill_passing_cut, {"fade_in_ms": 1.0, "fade_out_ms": 26.0, "target_active_db": -12.4, "min_active_db": -13.8}))
    m.append(("skill_blade_spiral", make_skill_blade_spiral, {"fade_in_ms": 1.5, "fade_out_ms": 34.0, "target_active_db": -12.4, "min_active_db": -13.8}))
    m.append(("skill_leaping_slash", make_skill_leaping_slash, {"fade_in_ms": 1.2, "fade_out_ms": 32.0, "target_active_db": -12.4, "min_active_db": -13.8}))

    # 7. Boss: The Bell Warden (6)
    m.append(("boss_bell_slam", make_boss_bell_slam, {"fade_in_ms": 1.0, "fade_out_ms": 55.0, "target_active_db": -12.0, "min_active_db": -13.6}))
    for i in range(2):
        m.append((f"boss_claw_sweep_{i+1:02d}", lambda v=i: make_boss_claw_sweep(v), {"fade_in_ms": 1.5, "fade_out_ms": 28.0, "target_active_db": -12.4, "min_active_db": -13.8}))
    m.append(("boss_echoing_toll", make_boss_echoing_toll, {"fade_in_ms": 1.5, "fade_out_ms": 55.0, "target_active_db": -12.4, "min_active_db": -13.8}))
    m.append(("boss_echo_wave", make_boss_echo_wave, {"fade_in_ms": 2.0, "fade_out_ms": 50.0, "target_active_db": -12.8, "min_active_db": -14.2}))
    m.append(("boss_phase2_toll", make_boss_phase2_toll, {"fade_in_ms": 1.5, "fade_out_ms": 60.0, "target_active_db": -12.2, "min_active_db": -13.8}))

    # 8. Enemies: Cultists & Breaker Crab (7)
    for i in range(2):
        m.append((f"monster_windup_{i+1:02d}", lambda v=i: make_monster_windup(v), {"fade_in_ms": 2.5, "fade_out_ms": 32.0, "target_active_db": -12.8, "min_active_db": -14.2}))
    for i in range(2):
        m.append((f"monster_swipe_{i+1:02d}", lambda v=i: make_monster_swipe(v), {"fade_in_ms": 1.2, "fade_out_ms": 22.0, "target_active_db": -12.6, "min_active_db": -14.0}))
    m.append(("monster_death", make_monster_death, {"fade_in_ms": 2.0, "fade_out_ms": 45.0, "target_active_db": -12.8, "min_active_db": -14.2}))
    for i in range(2):
        m.append((f"crab_snap_{i+1:02d}", lambda v=i: make_crab_snap(v), {"fade_in_ms": 2.2, "fade_out_ms": 18.0, "target_active_db": -12.6, "min_active_db": -14.0}))

    # 9. Hero Hurt/Death, Respawn, Awakening & Shiori (7)
    for i in range(2):
        m.append((f"hurt_{i+1:02d}", lambda v=i: make_hurt(v), {"fade_in_ms": 0.8, "fade_out_ms": 24.0, "target_active_db": -12.4, "min_active_db": -13.8}))
    m.append(("hero_death", make_hero_death, {"fade_in_ms": 2.0, "fade_out_ms": 60.0, "target_active_db": -12.6, "min_active_db": -14.2}))
    m.append(("respawn", make_respawn, {"fade_in_ms": 2.0, "fade_out_ms": 38.0, "target_active_db": -12.8, "min_active_db": -14.2}))
    m.append(("weapon_awaken", make_weapon_awaken, {"fade_in_ms": 1.5, "fade_out_ms": 50.0, "target_active_db": -12.2, "min_active_db": -13.8}))
    m.append(("shiori_heal", make_shiori_heal, {"fade_in_ms": 2.0, "fade_out_ms": 45.0, "target_active_db": -12.8, "min_active_db": -14.2}))
    m.append(("shiori_cleanse", make_shiori_cleanse, {"fade_in_ms": 1.5, "fade_out_ms": 36.0, "target_active_db": -12.8, "min_active_db": -14.2}))

    return m


def main() -> None:
    manifest = build_manifest()
    print(f"[synth_sfx] Generating {len(manifest)} OGG Vorbis files (44.1 kHz, mono, peak {TARGET_PEAK_DB:.1f} dBFS)...")
    records: list[dict] = []
    for name, fn, kwargs in manifest:
        sig = fn()
        if not np.all(np.isfinite(sig)):
            raise ValueError(f"{name}: generated NaN or Inf samples")
        rec = master_and_export_ogg(name, sig, **kwargs)
        records.append(rec)
        print(
            f"  {rec['file']:36s} dur={rec['duration_s']:5.3f}s "
            f"peak={rec['peak_dbfs']:6.2f}dB act_rms={rec['active_rms_dbfs']:6.2f}dB "
            f"bytes={rec['bytes']:6d}"
        )

    METRICS_PATH.write_text(json.dumps(records, indent=2), encoding="utf-8")
    peaks = [r["peak_dbfs"] for r in records]
    arms = [r["active_rms_dbfs"] for r in records]
    print(f"\n[synth_sfx] Done: {len(records)} files written to {OUT_DIR}")
    print(f"[synth_sfx] Peak range:       {min(peaks):.2f} .. {max(peaks):.2f} dBFS")
    print(f"[synth_sfx] Active RMS range: {min(arms):.2f} .. {max(arms):.2f} dBFS (spread {max(arms)-min(arms):.2f} dB)")
    print(f"[synth_sfx] Metrics saved to {METRICS_PATH}")


if __name__ == "__main__":
    main()
