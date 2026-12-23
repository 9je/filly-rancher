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
# The Mayor's keys: small bright rings, a few at once.
n = int(.9 * SR)
x = np.zeros(n)
for k in range(9):
    at = rng.uniform(0, .32) if k else 0
    f = rng.uniform(2600, 6200)
    t = np.clip(np.arange(n) / SR - at, 0, None)
    x += (np.arange(n) / SR >= at) * rng.uniform(.4, 1) * (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 1.51 * t)) * np.exp(-t / rng.uniform(.03, .11))
save("keys", S.reverb(S.fade_tail(x, .2), .5, .15), -8)
# Her, humming to herself: a little waltz through a closed mouth. Eight bars, loops.
notes = [(67, 1), (72, 1), (76, 1), (74, 2), (72, 1), (69, 1), (72, 1), (69, 1), (67, 3), (67, 1), (72, 1), (76, 1), (79, 2), (76, 1), (74, 1), (71, 1), (74, 1), (72, 3)]
beat = .36
total = sum(b for _, b in notes) * beat
n = int(total * SR)
f = np.zeros(n)
a = np.zeros(n)
i = 0
for m, b in notes:
    j = min(n, i + int(b * beat * SR))
    f[i:j] = S.midi_hz(m)
    u = np.linspace(0, 1, j - i)
    a[i:j] = np.minimum(1, np.minimum(u * 12, (1 - u) * 7)) * .9 + .1
    i = j
k = int(.05 * SR)
f = np.convolve(np.pad(f, k, mode="edge"), np.ones(k) / k, mode="same")[k:-k]
t = np.arange(n) / SR
ph = 2 * np.pi * np.cumsum(f * (1 + .006 * np.sin(2 * np.pi * 5.3 * t))) / SR
x = (np.sin(ph) + .42 * np.sin(2 * ph) + .12 * np.sin(3 * ph) + .05 * np.sin(4 * ph)) * a
air = S.bandpass(rng.standard_normal(n), 300, 1500)
save("hum", x + .03 * a * air / np.max(np.abs(air)), -10)
