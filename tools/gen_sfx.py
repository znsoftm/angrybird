#!/usr/bin/env python3
"""Synthesise the Angry-Birds-style sound effects for the Flutter game.

All sounds are generated procedurally (no third-party samples) and written as
44.1 kHz mono 16-bit WAV into assets/audio/.
Run:  python3 tools/gen_sfx.py
"""
import os
import wave

import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio")
rng = np.random.default_rng(20261226)


# ------------------------------------------------------------------ helpers
def T(dur):
    return np.arange(int(round(SR * dur))) / SR


def bp(x, lo, hi, order=2):
    lo = max(20.0, lo)
    hi = min(SR / 2 - 200.0, hi)
    sos = butter(order, [lo / (SR / 2), hi / (SR / 2)], btype="band", output="sos")
    return sosfilt(sos, x)


def lp(x, hi, order=2):
    sos = butter(order, hi / (SR / 2), btype="low", output="sos")
    return sosfilt(sos, x)


def hp(x, lo, order=2):
    sos = butter(order, lo / (SR / 2), btype="high", output="sos")
    return sosfilt(sos, x)


def sweep(f0, f1, dur, tau=None, exp=False):
    """Sine that glides f0 -> f1 (exponentially if exp=True)."""
    t = T(dur)
    if exp:
        f = f0 * (f1 / f0) ** (t / max(dur, 1e-6))
    else:
        f = f0 + (f1 - f0) * (t / max(dur, 1e-6))
    phase = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(phase)
    if tau is not None:
        x *= np.exp(-t / tau)
    return x


def noise(dur):
    return rng.standard_normal(int(round(SR * dur)))


def place(dur, parts):
    """Mix (start_seconds, signal) pairs into a buffer of length dur."""
    buf = np.zeros(int(round(SR * dur)))
    for start, sig in parts:
        i = int(round(start * SR))
        if i >= len(buf):
            continue
        n = min(len(sig), len(buf) - i)
        buf[i:i + n] += sig[:n]
    return buf


def envelope(x, attack=0.004, release=0.02):
    a = int(attack * SR)
    r = int(release * SR)
    if a > 1:
        x[:a] *= np.linspace(0, 1, a)
    if r > 1:
        x[-r:] *= np.linspace(1, 0, r)
    return x


def save(name, x, peak_db=-3.0):
    x = np.asarray(x, dtype=np.float64)
    x = x - np.mean(x)
    x = envelope(x, 0.003, 0.012)
    m = np.max(np.abs(x))
    if m > 0:
        x = x / m * (10 ** (peak_db / 20.0))
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
    rms = float(np.sqrt(np.mean(x ** 2)))
    print(f"{name:20s} {len(x) / SR:5.2f}s  peak {peak_db:5.1f} dB  rms {20 * np.log10(max(rms, 1e-9)):6.1f} dB")


# ------------------------------------------------------------------ slingshot
def slingshot_stretch():
    """橡胶皮筋被拉开的吱嘎声：带调频的低频锯齿 + 一紧一松的摩擦噪声。"""
    dur = 0.62
    t = T(dur)
    f = 105 + 95 * (t / dur) + 9 * np.sin(2 * np.pi * 7.3 * t)
    ph = 2 * np.pi * np.cumsum(f) / SR
    saw = (np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.28 * np.sin(3 * ph) + 0.14 * np.sin(4 * ph))
    # creak AM: pulses that tighten together as the band stretches
    pulse_rate = 31 + 16 * (t / dur)
    am = np.clip(np.sin(2 * np.pi * np.cumsum(pulse_rate) / SR), 0, 1) ** 2.2
    creak = saw * am * 0.85
    # rubber friction hiss filtered around 900 Hz, same AM
    hiss = bp(noise(dur), 650, 2600, 2) * am * 0.45
    # tension rise over the pull
    rise = 0.35 + 0.65 * (t / dur) ** 0.8
    x = (creak + hiss) * rise
    x = lp(x, 5000, 2)
    return x


def slingshot_launch():
    """松手弹射：高音“崩”一下迅速落到低沉 twang + 皮筋弹回的风声。"""
    dur = 0.42
    t = T(dur)
    f = 95 + 520 * np.exp(-t / 0.028)
    ph = 2 * np.pi * np.cumsum(f) / SR
    twang = np.sin(ph) * np.exp(-t / 0.085)
    twang += 0.45 * np.sin(2 * ph) * np.exp(-t / 0.055)
    twang += 0.22 * np.sin(3 * ph) * np.exp(-t / 0.035)
    snap = bp(noise(dur), 1800, 7000, 2) * np.exp(-t / 0.018) * 0.9
    whoosh = bp(noise(dur), 250, 1200, 2) * np.exp(-((t - 0.09) ** 2) / (2 * 0.055 ** 2)) * 0.5
    x = twang * 1.0 + snap + whoosh
    return x


def bird_fly():
    """红鸟飞行的破风声：三段噪声交错 + 轻微扑翅调幅。"""
    dur = 0.62
    t = T(dur)
    u = t / dur
    w_low = bp(noise(dur), 260, 900, 2)
    w_mid = bp(noise(dur), 900, 2600, 2)
    w_high = bp(noise(dur), 2600, 6500, 2)
    e_low = np.sin(np.pi * np.clip(u / 0.8, 0, 1)) ** 1.4
    e_mid = np.sin(np.pi * u) ** 1.7
    e_high = np.sin(np.pi * np.clip((u - 0.18) / 0.65, 0, 1)) ** 1.8
    flap = 1 + 0.16 * np.sin(2 * np.pi * 13 * t)
    x = (0.9 * w_low * e_low + 1.0 * w_mid * e_mid + 0.45 * w_high * e_high) * flap
    # tiny tonal whistle under the wind
    x += 0.08 * sweep(620, 480, dur) * np.exp(-((u - 0.4) ** 2) / 0.04)
    return x


# ------------------------------------------------------------------ impacts
def impact_wood():
    dur = 0.24
    t = T(dur)
    body = sweep(250, 175, dur, tau=0.045)
    body += 0.55 * sweep(470, 400, dur, tau=0.022)
    body += 0.2 * sweep(720, 640, dur, tau=0.014)
    knock = bp(noise(dur), 900, 4200, 2) * np.exp(-t / 0.007) * 0.75
    x = body * 0.9 + knock
    x = np.tanh(x * 1.2)
    return x


def impact_stone():
    dur = 0.2
    t = T(dur)
    body = sweep(880, 840, dur, tau=0.028) * 0.7
    body += sweep(1720, 1650, dur, tau=0.022) * 0.55
    body += sweep(2480, 2400, dur, tau=0.014) * 0.35
    body += sweep(190, 160, dur, tau=0.02) * 0.5
    click = bp(noise(dur), 2000, 8000, 2) * np.exp(-t / 0.006) * 0.9
    x = body + click
    x = np.tanh(x * 1.4)
    return x


def impact_ice():
    dur = 0.34
    parts = []
    for f, tau, a in ((2500, 0.07, 0.8), (3650, 0.06, 0.6), (5100, 0.045, 0.45), (6800, 0.035, 0.3)):
        parts.append((0.0, sweep(f, f * 0.99, dur, tau=tau) * a))
    t = T(dur)
    glass_noise = hp(noise(dur), 3000, 2) * np.exp(-t / 0.018) * 0.6
    x = place(dur, parts) + glass_noise
    # second smaller tinkle
    s2 = place(0.12, [(0.0, sweep(3300, 3200, 0.12, tau=0.03) * 0.35),
                      (0.035, sweep(5400, 5300, 0.085, tau=0.025) * 0.25)])
    x = place(dur, [(0.0, x), (0.06, s2)])
    return x


def break_wood():
    dur = 0.62
    parts = []
    n = 15
    times = sorted(rng.uniform(0.0, 0.3) ** 1.0 for _ in range(n))
    times = [0.0] + times
    for i, st in enumerate(times):
        amp = (1.0 - 0.55 * st / 0.35) * rng.uniform(0.55, 1.0)
        cdur = rng.uniform(0.035, 0.07)
        crack = bp(noise(cdur), rng.uniform(450, 900), rng.uniform(2600, 4800), 2)
        ct = T(cdur)
        crack = crack * np.exp(-ct / rng.uniform(0.006, 0.015)) * amp
        # small wooden knock tone on each crack
        kt = T(cdur)
        crack += np.sin(2 * np.pi * rng.uniform(170, 320) * kt) * np.exp(-kt / 0.02) * amp * 0.5
        parts.append((st, crack))
    t = T(dur)
    thump = sweep(150, 82, dur, tau=0.075) * 0.75 + lp(noise(dur), 420, 2) * np.exp(-t / 0.05) * 0.5
    parts.append((0.0, thump))
    x = place(dur, parts)
    x = np.tanh(x * 1.15)
    return x


def break_stone():
    dur = 0.8
    t = T(dur)
    thud = sweep(120, 48, dur, tau=0.12) * 0.9
    thud += lp(noise(dur), 380, 2) * np.exp(-t / 0.11) * 0.85
    parts = [(0.0, thud)]
    for _ in range(22):
        st = abs(rng.normal(0.0, 0.17))
        if st > 0.55:
            continue
        amp = rng.uniform(0.2, 0.6) * (1.0 - st * 0.9)
        cdur = rng.uniform(0.02, 0.06)
        chip = bp(noise(cdur), rng.uniform(300, 800), rng.uniform(1400, 3600), 2)
        ct = T(cdur)
        chip = chip * np.exp(-ct / rng.uniform(0.004, 0.012)) * amp
        parts.append((st, chip))
    x = place(dur, parts)
    x = np.tanh(x * 1.3)
    return x


def break_ice():
    dur = 0.72
    parts = []
    t = T(dur)
    shatter = hp(noise(dur), 2200, 2) * np.exp(-t / 0.05) * 0.45
    parts.append((0.0, shatter))
    for _ in range(26):
        st = abs(rng.normal(0.0, 0.12))
        if st > 0.45:
            continue
        f = rng.uniform(2400, 7200)
        d = rng.uniform(0.05, 0.14)
        tk = T(d)
        sg = np.sin(2 * np.pi * f * tk + rng.uniform(0, 6.28)) * np.exp(-tk / rng.uniform(0.012, 0.045))
        sg += 0.4 * np.sin(2 * np.pi * f * 1.52 * tk) * np.exp(-tk / 0.01)
        amp = rng.uniform(0.2, 0.55) * (1.0 - st)
        parts.append((st, sg * amp))
    x = place(dur, parts)
    return x


# ------------------------------------------------------------------ pigs
def pig_hit():
    dur = 0.26
    t = T(dur)
    f0 = 240 * (1.0 - 0.32 * t / dur)
    f0 = f0 * (1 + 0.035 * np.sin(2 * np.pi * 42 * t))
    ph = 2 * np.pi * np.cumsum(f0) / SR
    saw = sum(np.sin(k * ph) / k for k in range(1, 9))
    voice = bp(saw, 420, 1900, 2) * 1.2 + bp(saw, 1900, 3200, 2) * 0.4
    # "oink" double bump envelope
    env = np.exp(-t / 0.06) * (0.6 + 0.5 * np.sin(2 * np.pi * 24 * t) ** 2)
    env *= np.clip(t / 0.008, 0, 1)
    x = voice * env
    return x


def pig_pop():
    dur = 0.42
    t = T(dur)
    pop = sweep(190, 70, dur, tau=0.035) * 0.8
    pop += bp(noise(dur), 250, 1400, 2) * np.exp(-t / 0.016) * 0.6
    squeal = sweep(980, 360, 0.3, tau=0.09)
    st = T(0.3)
    squeal *= (1 + 0.3 * np.sin(2 * np.pi * 38 * st))
    squeal *= np.clip(st / 0.01, 0, 1)
    x = place(dur, [(0.0, pop), (0.055, squeal * 0.65)])
    x = np.tanh(x * 1.1)
    return x


# ------------------------------------------------------------------ explosion
def explosion():
    dur = 0.85
    t = T(dur)
    low = sweep(160, 34, dur, tau=0.26) * 1.0
    rumble = lp(noise(dur), 750, 2) * np.exp(-t / 0.2) * 1.2
    crack = bp(noise(dur), 900, 6000, 2) * np.exp(-t / 0.022) * 1.0
    tail = lp(noise(dur), 240, 2) * np.exp(-t / 0.35) * 0.55
    x = low + rumble + crack + tail
    x = np.tanh(x * 1.7)
    return x


# ------------------------------------------------------------------ jam / fanfare
def _pluck(freq, dur, tau, bright=0.35):
    t = T(dur)
    x = np.sin(2 * np.pi * freq * t)
    x += bright * np.sin(2 * np.pi * 2 * freq * t)
    x += bright * 0.35 * np.sin(2 * np.pi * 3 * freq * t)
    x *= np.exp(-t / tau)
    x *= np.clip(t / 0.004, 0, 1)
    return x


def level_clear():
    dur = 1.35
    notes = [(523.25, 0.0), (659.25, 0.10), (783.99, 0.20), (1046.50, 0.30)]
    parts = []
    for f, st in notes:
        parts.append((st, _pluck(f, 0.55, 0.24) * 0.85))
    # final chord
    for f in (523.25, 659.25, 783.99, 1046.50, 1318.51):
        parts.append((0.42, _pluck(f, 0.9, 0.38, 0.25) * 0.38))
    # sparkle
    for k in range(6):
        st = 0.32 + k * 0.055
        parts.append((st, _pluck(rng.uniform(2600, 4200), 0.25, 0.06, 0.1) * 0.16))
    x = place(dur, parts)
    return x


def level_fail():
    dur = 1.1
    parts = []
    for f, st in ((392.0, 0.0), (329.63, 0.17), (261.63, 0.34)):
        t = T(0.6)
        tone = np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * 2 * f * t)
        tone *= np.exp(-t / 0.3) * np.clip(t / 0.01, 0, 1)
        tone *= 1 + 0.06 * np.sin(2 * np.pi * 5 * t)
        parts.append((st, tone * 0.8))
    # low sad tail
    parts.append((0.34, sweep(261.63, 246.94, 0.7, tau=0.35) * 0.5))
    x = place(dur, parts)
    x = lp(x, 3800, 2)
    return x


def score():
    dur = 0.26
    parts = [(0.0, _pluck(1318.51, 0.26, 0.06, 0.25) * 0.8),
             (0.0, _pluck(2637.0, 0.2, 0.035, 0.1) * 0.25)]
    return place(dur, parts)


SOUNDS = {
    "slingshot_stretch": slingshot_stretch,
    "slingshot_launch": slingshot_launch,
    "bird_fly": bird_fly,
    "impact_wood": impact_wood,
    "impact_stone": impact_stone,
    "impact_ice": impact_ice,
    "break_wood": break_wood,
    "break_stone": break_stone,
    "break_ice": break_ice,
    "pig_hit": pig_hit,
    "pig_pop": pig_pop,
    "explosion": explosion,
    "level_clear": level_clear,
    "level_fail": level_fail,
    "score": score,
}

if __name__ == "__main__":
    peaks = {"slingshot_stretch": -5, "bird_fly": -6, "impact_wood": -3, "impact_stone": -3, "impact_ice": -4,
             "break_wood": -2.5, "break_stone": -2.5, "break_ice": -3, "pig_hit": -3, "pig_pop": -2.5,
             "explosion": -1.5, "slingshot_launch": -3, "level_clear": -3.5, "level_fail": -4, "score": -6}
    for n, fn in SOUNDS.items():
        save(n, fn(), peaks[n])
