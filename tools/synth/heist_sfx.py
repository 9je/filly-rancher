#!/usr/bin/env python3
"""The board in the barn (game/world/heist_board.gd): a small hammer on planks, a jar set down on wood.
Synthesized. usage: python3 tools/synth/heist_sfx.py"""
import os
import sys

import numpy as np
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import scene_synth as S  # noqa: E402

SR = S.SR
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "heist")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(8)


def modes(secs, parts):
    t = np.arange(int(secs * SR)) / SR
    return sum(a * np.sin(2 * np.pi * f * t + p) * np.exp(-t / d) for f, a, d, p in parts), t


def save(name, x, db):
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (np.clip(S.peak_norm(x, db), -1, 1) * 32767).astype(np.int16))


for k in range(3):
    s = 1 + 0.05 * (k - 1)
    x, t = modes(0.5, [(168 * s, 1.0, .06, 0), (331 * s, .7, .045, .4), (612 * s, .45, .03, 1), (1270 * s, .25, .016, 0)])
    nail = S.bandpass(rng.standard_normal(len(t)), 2200, 7000) * np.exp(-t / .006)
    x = x + 0.5 * nail / np.max(np.abs(nail))
    save("hammer_%d" % (k + 1), S.reverb(S.fade_tail(x, .1), .7, .22), -3)
x, t = modes(1.4, [(1490, .6, .34, 0), (2683, .4, .2, .5), (4120, .22, .1, 1), (190, .8, .035, 0)])
save("jar_down", S.reverb(S.fade_tail(x, .3), .9, .2), -6)
