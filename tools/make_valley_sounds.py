#!/usr/bin/env python3
"""Small synthesised one-shots for the friends build (2026-12-18), in the house style of
tools/make_pen_sounds.py: soft, short, warm, nothing that reads as a stock "game" blip.

    python3 -I tools/make_valley_sounds.py

Writes (44.1 kHz, 16 bit, mono, silence at both ends):
  world/forage_pick.wav  a wild-food bush picked: a leafy rustle and a little round "pip".
  world/buy_ching.wav    a purchase at the Market: two coins on a counter and a small bell.
  world/hoof_water_1-4.wav  a hoof into knee-deep water: a soft slosh and two or three bubbles.
  world/gate_latch.wav   a pen gate swinging shut: a wooden knock and a latch click.
"""
import os
import wave

import numpy as np

SR = 44100
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "audio", "world")


def env(t, tau):
    return np.exp(-t / tau)


def write(name, x, peak_db):
    x = np.concatenate([np.zeros(12), x, np.zeros(int(SR * 0.04))])
    x = x * (10 ** (peak_db / 20) / np.abs(x).max())
    path = os.path.join(ROOT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
    print(path)


def bandnoise(rng, n, lo, hi):
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    spec[(f < lo) | (f > hi)] = 0
    return np.fft.irfft(spec, n)


def tail_fade(x, frac=0.4):
    k = int(len(x) * frac)
    x[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    return x


def forage_pick():
    rng = np.random.default_rng(11)
    n = int(SR * 0.42)
    t = np.arange(n) / SR
    # Three quick leaf brushes, each a burst of band-passed noise.
    x = np.zeros(n)
    for at, g in ((0.0, 1.0), (0.045, 0.7), (0.09, 0.45)):
        s = int(at * SR)
        m = int(0.09 * SR)
        tt = np.arange(m) / SR
        burst = bandnoise(rng, m, 1800, 7000) * np.clip(tt / 0.004, 0, 1) * env(tt, 0.025)
        x[s:s + m] += g * burst
    # The pip: a round sine with a little upward bend, after the rustle.
    s = int(0.12 * SR)
    tt = t[: n - s]
    f = 880 * (1 + 0.25 * np.clip(tt / 0.04, 0, 1))
    pip = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(tt, 0.07) * np.clip(tt / 0.002, 0, 1)
    pip += 0.25 * np.sin(2 * np.pi * np.cumsum(f * 2) / SR) * env(tt, 0.03)
    x[s:] += 0.9 * pip
    return tail_fade(x)


def buy_ching():
    rng = np.random.default_rng(3)
    n = int(SR * 0.85)
    t = np.arange(n) / SR
    x = np.zeros(n)
    # Two coins set down: short inharmonic metal ticks.
    for at, base in ((0.0, 3100.0), (0.07, 3550.0)):
        s = int(at * SR)
        tt = t[: n - s]
        c = sum(a * np.sin(2 * np.pi * base * r * tt) * env(tt, d)
                for r, a, d in ((1.0, 1.0, 0.05), (1.47, 0.6, 0.035), (2.09, 0.4, 0.02)))
        c += 0.3 * rng.standard_normal(len(tt)) * env(tt, 0.0015)
        x[s:] += 0.55 * c
    # The little shop bell: a bright partial set ringing out.
    s = int(0.15 * SR)
    tt = t[: n - s]
    bell = sum(a * np.sin(2 * np.pi * 1568.0 * r * tt) * env(tt, d)
               for r, a, d in ((1.0, 1.0, 0.32), (2.76, 0.35, 0.12), (5.4, 0.15, 0.05)))
    x[s:] += 0.8 * bell * np.clip(tt / 0.002, 0, 1)
    return tail_fade(x, 0.5)


def gate_latch():
    rng = np.random.default_rng(5)
    n = int(SR * 0.4)
    t = np.arange(n) / SR
    # The leaf meets the post: a hollow wooden knock.
    knock = (np.sin(2 * np.pi * 190 * t) * env(t, 0.045) + 0.6 * np.sin(2 * np.pi * 410 * t) * env(t, 0.025)
             + 0.35 * bandnoise(rng, n, 300, 2500) * env(t, 0.006))
    x = knock * np.clip(t / 0.0015, 0, 1)
    # The latch drops a beat later: a small dry metal click.
    s = int(0.06 * SR)
    tt = t[: n - s]
    click = (np.sin(2 * np.pi * 2300 * tt) * env(tt, 0.008) + 0.5 * np.sin(2 * np.pi * 3900 * tt) * env(tt, 0.005)
             + 0.4 * rng.standard_normal(len(tt)) * env(tt, 0.001))
    x[s:] += 0.45 * click
    return tail_fade(x)


def hoof_water(take):
    rng = np.random.default_rng(40 + take)
    n = int(SR * 0.3)
    t = np.arange(n) / SR
    # The slosh: noise that opens bright and closes dull, no hard front edge.
    bright = bandnoise(rng, n, 900, 4200) * env(t, 0.035)
    dull = bandnoise(rng, n, 220, 1100) * env(t, 0.085)
    x = (0.5 * bright / np.abs(bright).max() + 0.8 * dull / np.abs(dull).max()) * np.clip(t / 0.008, 0, 1)
    # The bubbles: short sines that slide up in pitch as they close.
    for _ in range(2 + take % 2):
        s = int(rng.uniform(0.03, 0.14) * SR)
        m = int(0.07 * SR)
        tt = np.arange(m) / SR
        f = rng.uniform(380, 760)
        x[s:s + m] += 0.35 * np.sin(2 * np.pi * (f * tt + f * 3.0 * tt ** 2)) * np.clip(tt / 0.004, 0, 1) * env(tt, 0.02)
    return tail_fade(x)


if __name__ == "__main__":
    for k in (1, 2, 3, 4):
        write("hoof_water_%d.wav" % k, hoof_water(k), -6.0)
    write("forage_pick.wav", forage_pick(), -6.0)
    write("buy_ching.wav", buy_ching(), -6.0)
    write("gate_latch.wav", gate_latch(), -6.0)
