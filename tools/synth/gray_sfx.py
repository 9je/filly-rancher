#!/usr/bin/env python3
"""A patch of the valley losing its color (game/world/gray_valley.gd): a music box chord that sags and
runs down, and a long breath in. Synthesized. usage: python3 tools/synth/gray_sfx.py"""
import os
import sys

import numpy as np
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import scene_synth as S  # noqa: E402

SR = S.SR
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "gray")
rng = np.random.default_rng(3)
n = int(4.4 * SR)
t = np.arange(n) / SR
x = np.zeros(n)
for k, m in enumerate((88, 84, 79, 76, 72)):
    at = 0.14 * k
    u = np.clip(t - at, 0, None)
    f = S.midi_hz(m) * 2 ** (-(u / 3.2) ** 1.7 * (0.5 + 0.09 * k))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x += (t >= at) * (np.sin(ph) + 0.3 * np.sin(2.76 * ph) * np.exp(-u * 5)) * np.exp(-u / 1.1) * (1 - np.exp(-u * 400))
air = S.bandpass(rng.standard_normal(n), 250, 2600)
air *= np.sin(np.pi * np.clip(t / 4.1, 0, 1)) ** 2 / np.max(np.abs(air))
x = S.reverb(S.fade_tail(x / np.max(np.abs(x)) + 0.55 * air, 0.6), 2.0, 0.35)
os.makedirs(OUT, exist_ok=True)
wavfile.write(os.path.join(OUT, "color_drain.wav"), SR, (np.clip(S.peak_norm(x, -6), -1, 1) * 32767).astype(np.int16))
