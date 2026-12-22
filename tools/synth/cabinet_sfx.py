#!/usr/bin/env python3
"""Trixie's vanishing cabinet (game/world/vanishing_cabinet.gd): its sounds, all synthesized.

usage: python3 tools/synth/cabinet_sfx.py     -> game/assets/audio/scenes/cabinet/*.wav

hum      a loop: the thing behind the panel, two low tones beating, a thin glass ring on top
drain    what the cabinet does: a glass chord sliding down and away
fill     a jar filling: glugs that climb
roll     a snare roll that swells into a tap
tada     a small brass band's "ta-da"
rocket   up it goes, and pops
burst    boards, glass, and the color coming back: the chord sliding up
stomps   a dozen ponies' hooves on grass, the way they clap
"""
import os
import sys

import numpy as np
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import scene_synth as S  # noqa: E402

SR = S.SR
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "cabinet")
rng = np.random.default_rng(31)


def noise(n):
    return rng.standard_normal(n)


def hum():
    # Whole numbers of cycles in four seconds, so it loops without a seam.
    t = np.arange(4 * SR) / SR
    x = np.sin(2 * np.pi * 55 * t) + 0.7 * np.sin(2 * np.pi * 55.75 * t) + 0.4 * np.sin(2 * np.pi * 110.5 * t)
    x += 0.10 * np.sin(2 * np.pi * 880 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.5 * t))
    x += 0.07 * np.sin(2 * np.pi * 1318.5 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.75 * t))
    return x, -14


def slide(sec, up):
    t = S.t_axis(sec)
    u = t / sec
    k = (2.0 ** (u ** 1.6 * 1.6)) if up else (2.0 ** (-(u ** 1.4) * 1.8))
    x = np.zeros(len(t))
    for i, m in enumerate((72, 76, 79, 84)):
        f = S.midi_hz(m) * (0.5 if up else 1.0) * k * (1 + 0.004 * np.sin(2 * np.pi * (5 + i) * t))
        x += np.sin(2 * np.pi * np.cumsum(f) / SR + i) * (0.9 ** i)
        x += 0.25 * np.sin(2 * np.pi * np.cumsum(f * 2.76) / SR)
    env = np.clip(t / 0.05, 0, 1) * np.clip((sec - t) / (0.5 if up else 0.7), 0, 1)
    return x * env


def drain():
    x = slide(1.9, False)
    n = S.bandpass(noise(len(x)), 300, 1800) * np.linspace(0.1, 0.9, len(x)) * np.clip((len(x) - np.arange(len(x))) / (0.25 * SR), 0, 1)
    return S.reverb(x + n, 1.0, 0.2), -8


def fill():
    tr = np.zeros(int(1.5 * SR))
    for k in range(9):
        f0 = 260 * 1.09 ** k
        t = S.t_axis(0.13)
        f = f0 * (1 + 0.7 * t / 0.13)
        S.place(tr, np.sin(2 * np.pi * np.cumsum(f) / SR) * S.env_ad(len(t), 0.006, 0.04), 0.03 + k * 0.125 + rng.uniform(-0.02, 0.02), 0.9)
    S.place(tr, S.glock(S.midi_hz(91), 0.9)[: int(0.3 * SR)], 1.18, 0.35)
    return tr, -9


def roll():
    sec = 2.0
    tr = np.zeros(int((sec + 0.35) * SR))
    at = 0.0
    while at < sec:
        k = at / sec
        hit = S.bandpass(noise(int(0.05 * SR)), 900, 6500) * np.exp(-np.arange(int(0.05 * SR)) / (0.013 * SR))
        S.place(tr, hit, at, 0.2 + 0.7 * k ** 1.5)
        at += 0.043 + rng.uniform(-0.003, 0.003)
    t = S.t_axis(0.3)
    tap = S.bandpass(noise(len(t)), 500, 7000) * np.exp(-t / 0.05) + np.sin(2 * np.pi * 180 * t) * np.exp(-t / 0.06)
    S.place(tr, tap, sec, 1.3)
    return np.tanh(3.0 * tr / np.max(np.abs(tr))), -10


def horn(m, sec):
    t = S.t_axis(sec)
    f = S.midi_hz(m) * (1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.2) / 0.2, 0, 1)) * (1 - 0.05 * np.exp(-t / 0.02))
    ph = 2 * np.pi * np.cumsum(f) / SR
    br = np.clip(t / 0.05, 0, 1) * (0.7 + 0.3 * np.exp(-t / 0.25))
    x = sum(np.sin(ph * h) * (br ** h) / h ** 0.9 for h in range(1, 9))
    return x * np.clip(t / 0.015, 0, 1) * np.clip((sec - t) / 0.12, 0, 1)


def tada():
    tr = np.zeros(int(1.7 * SR))
    for m in (60, 64, 67):
        S.place(tr, horn(m, 0.16), 0.0, 0.5)
    for m in (60, 65, 69, 72):
        S.place(tr, horn(m, 1.05), 0.21, 0.5)
    return S.reverb(S.lowpass(tr, 4200), 1.1, 0.2), -9


def rocket():
    t = S.t_axis(0.95)
    f = 500 + 1500 * (t / 0.95) ** 0.7 + 40 * np.sin(2 * np.pi * 17 * t)
    up = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.35 + S.highpass(noise(len(t)), 2500) * 0.18
    up *= np.clip(t / 0.05, 0, 1) * np.clip((0.95 - t) / 0.1, 0, 1)
    tr = np.zeros(int(2.4 * SR))
    S.place(tr, up, 0.0, 0.6)
    t = S.t_axis(0.5)
    S.place(tr, S.lowpass(noise(len(t)), 1400) * np.exp(-t / 0.07) + np.sin(2 * np.pi * 80 * t) * np.exp(-t / 0.12), 1.0, 1.0)
    for k in range(26):
        q = S.highpass(noise(int(0.02 * SR)), 3000) * np.exp(-np.arange(int(0.02 * SR)) / (0.004 * SR))
        S.place(tr, q, 1.15 + rng.uniform(0, 0.9), rng.uniform(0.1, 0.4))
    return S.reverb(tr, 1.2, 0.2), -7


def burst():
    tr = np.zeros(int(2.9 * SR))
    t = S.t_axis(0.5)
    S.place(tr, S.bandpass(noise(len(t)), 150, 3500) * np.exp(-t / 0.06) + 1.2 * np.sin(2 * np.pi * 70 * t) * np.exp(-t / 0.12), 0.0, 1.0)
    for k in range(6):
        S.place(tr, S.woodblock(320 + rng.uniform(0, 500), 0.14), 0.05 + rng.uniform(0, 0.45), 0.55)
    for k in range(14):
        S.place(tr, S.glock(2400 + rng.uniform(0, 3200), 0.35), 0.04 + rng.uniform(0, 0.5) ** 1.3, 0.13)
    S.place(tr, slide(2.1, True), 0.25, 0.28)
    return S.reverb(tr, 1.3, 0.2), -5


def stomps():
    tr = np.zeros(int(2.4 * SR))
    for beat in range(6):
        for k in range(9):
            t = S.t_axis(0.12)
            f = rng.uniform(75, 130)
            h = np.sin(2 * np.pi * f * t) * np.exp(-t / 0.03) + S.lowpass(noise(len(t)), 900) * np.exp(-t / 0.018) * 0.7
            S.place(tr, h, 0.02 + beat * 0.36 + abs(rng.normal(0, 0.045)), rng.uniform(0.3, 0.9) * (1 - beat * 0.08))
    return tr, -8


os.makedirs(OUT, exist_ok=True)
for name in ("hum", "drain", "fill", "roll", "tada", "rocket", "burst", "stomps"):
    x, db = globals()[name]()
    x = np.asarray(x, dtype=float)
    if name != "hum":
        n = int(0.01 * SR)
        x[-n:] *= np.linspace(1, 0, n)
    x = x / np.max(np.abs(x)) * 10 ** (db / 20)
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (x * 32767).astype(np.int16))
    print("%-8s %.2f s  rms %.1f dB" % (name, len(x) / SR, 20 * np.log10(np.sqrt(np.mean(x ** 2)))))
