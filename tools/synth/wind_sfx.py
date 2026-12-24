#!/usr/bin/env python3
"""Hurricane Fluttershy (game/world/hurricane.gd): a coach's whistle, a lake going up, a pipe, a drop. All synthesized.
usage: python3 tools/synth/wind_sfx.py   -> game/assets/audio/scenes/wind/"""
import os
import sys

import numpy as np
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import scene_synth as S  # noqa: E402

SR = S.SR
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "wind")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(16)


def save(name, x, db):
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (np.clip(S.peak_norm(np.asarray(x, float), db), -1, 1) * 32767).astype(np.int16))


def T(s):
    return np.arange(int(s * SR)) / SR


# Two blasts, the pea rattling in it.
x = np.zeros(int(0.95 * SR))
for at, d in ((0.0, 0.22), (0.3, 0.5)):
    u = T(d)
    pea = 0.55 + 0.45 * np.sin(2 * np.pi * 34 * u + 0.6 * np.sin(2 * np.pi * 7 * u))
    f = 2350 + 70 * np.sin(2 * np.pi * 34 * u)
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = (np.sin(ph) + 0.35 * np.sin(1.31 * ph) + 0.12 * np.sin(2 * ph)) * pea
    y += 0.25 * S.bandpass(rng.standard_normal(len(u)), 1800, 5200)
    S.place(x, y * np.clip(u / 0.012, 0, 1) * np.clip((d - u) / 0.05, 0, 1), at)
save("whistle", S.reverb(x, 0.8, 0.1), -9)
# The lake lets go of the ground, and goes: a deep suck, a roar that climbs, drops falling back.
u = T(5.2)
k = u / 5.2
low = S.lowpass(rng.standard_normal(len(u)), 180) * 5 * np.exp(-((u - 0.5) / 0.7) ** 2)
roar = S.bandpass(rng.standard_normal(len(u)), 200, 1600) * np.clip(u / 0.6, 0, 1) * np.exp(-np.clip(u - 2.4, 0, None) * 1.1) * 2
hiss = S.highpass(rng.standard_normal(len(u)), 2600) * np.sin(np.pi * np.clip(k * 1.1, 0, 1)) ** 2 * 0.5
rise = np.sin(2 * np.pi * np.cumsum(70 + 420 * k ** 2) / SR) * np.sin(np.pi * np.clip(k * 1.4, 0, 1)) * 0.5
x = low + roar + hiss + rise
for _ in range(40):
    at = 3.0 + 1.9 * rng.random()
    d = T(0.09)
    S.place(x, np.sin(2 * np.pi * np.cumsum(500 + rng.integers(0, 900) + 6000 * d) / SR) * np.exp(-d * 50), at, 0.35)
save("lift", S.fade_tail(x, 0.7), -3)
# A big pipe, struck by its own weight.
x = S.modal(118, 1.6, (1, 2.32, 3.9, 5.7, 8.1), (1, 0.7, 0.5, 0.3, 0.18), (0.6, 0.4, 0.28, 0.16, 0.1), noise_click=0.5)
y = np.zeros(int(1.9 * SR))
S.place(y, x, 0)
S.place(y, x, 0.17, 0.35)
save("clank", S.reverb(y, 1.0, 0.16), -5)
# One drop.
u = T(0.24)
save("drip", np.sin(2 * np.pi * np.cumsum(620 + 2600 * (u / 0.24) ** 1.5) / SR) * np.exp(-u * 17) * np.clip(u / 0.003, 0, 1), -8)
