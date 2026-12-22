#!/usr/bin/env python3
"""Maud's tunnel (game/world/job_hole.gd): a hoof on stone, solid or hollow, a kick, a stone giving way,
earth trickling down, steps overhead. Synthesized. usage: python3 tools/synth/dig_sfx.py"""
import os
import sys

import numpy as np
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import scene_synth as S  # noqa: E402

SR = S.SR
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "heist")
rng = np.random.default_rng(31)


def save(name, x, db):
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (np.clip(S.peak_norm(x, db), -1, 1) * 32767).astype(np.int16))


def hit(secs, parts, click=.3, lo=900, hi=4500, tau=.008):
    t = np.arange(int(secs * SR)) / SR
    x = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, a, d in parts)
    c = S.bandpass(rng.standard_normal(len(t)), lo, hi) * np.exp(-t / tau)
    return x / np.max(np.abs(x)) + click * c / np.max(np.abs(c))


def at(total, bits):
    x = np.zeros(int(total * SR))
    for s, g, b in bits:
        i = int(s * SR)
        n = min(len(b), len(x) - i)
        x[i:i + n] += g * b[:n]
    return x


solid = hit(.3, [(210, 1, .03), (540, .5, .014), (1130, .3, .008)], .6)
save("knock_1", S.fade_tail(solid, .1), -5)
# Thinner stone speaks lower and longer, and the dark behind it answers.
half = hit(.7, [(176, 1, .1), (398, .5, .06), (820, .2, .02)], .35)
save("knock_2", S.reverb(S.fade_tail(half, .2), .6, .2), -5)
thin = hit(1.2, [(118, 1, .26), (262, .75, .2), (431, .35, .12)], .25)
save("knock_3", S.reverb(at(1.6, [(0, 1, thin), (.24, .4, thin), (.46, .17, thin)]), 1.3, .4), -4)
kick = hit(.5, [(74, 1, .09), (150, .8, .05), (390, .4, .02)], .8, 500, 3200, .02)
save("kick", S.reverb(S.fade_tail(kick, .15), .5, .16), -2)
bits = [(0, 1, kick)]
for k in range(16):
    s = rng.uniform(.85, 1.9)
    bits.append((.06 + .75 * rng.random() ** 1.5, rng.uniform(.12, .5), hit(.2, [(190 * s, 1, .025), (470 * s, .6, .015)], .7)))
save("giving", S.reverb(at(1.5, bits), .8, .22), -2)
n = int(1.7 * SR)
t = np.arange(n) / SR
grit = S.bandpass(rng.standard_normal(n), 1400, 6500) * (rng.random(n) < .02).astype(float)
grit = np.convolve(grit, np.exp(-np.arange(200) / 40), mode="same") + .12 * S.bandpass(rng.standard_normal(n), 900, 3600)
save("trickle", S.fade_tail(grit * np.minimum(1, t / .04) * np.exp(-t / .5), .3), -13)
# Heavy hooves on boards, heard from under them.
step = S.lowpass(hit(.35, [(88, 1, .06), (176, .4, .03)], .3, 300, 900, .02), 620)
save("overhead", S.reverb(at(2.6, [(.42 * k + (.09 if k % 2 else 0), .75 + .05 * k, step) for k in range(6)]), .6, .2), -6)
