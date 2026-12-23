#!/usr/bin/env python3
"""Trixie's evening shows (game/world/trixie_show.gd): a sheet of tin for thunder."""
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt
import os
R = 44100
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/audio/scenes/")
rng = np.random.default_rng(4)


def save(name, x, peak=.7):
    x = x / np.max(np.abs(x)) * peak
    n = int(.01 * R)
    x[-n:] *= np.linspace(1, 0, n)
    wavfile.write(D + "show/" + name + ".wav", R, (x * 32767).astype(np.int16))


def lp(x, f, n=4):
    return sosfilt(butter(n, f, "low", fs=R, output="sos"), x)


# The sheet: noise through the tin's own notes, each bent up and down by the shaking.
t = np.arange(int(2.1 * R)) / R
shake = np.sin(2 * np.pi * 5.2 * t) * np.exp(-t * .9)
x = np.zeros_like(t)
for f, a in ((62, 1.), (97, .9), (141, .7), (203, .5), (288, .32), (411, .2), (590, .12)):
    ph = 2 * np.pi * np.cumsum(f * (1 + .16 * shake)) / R
    x += a * np.sin(ph + 1.8 * lp(rng.standard_normal(t.size), 30) * 12) * np.exp(-t * (1.1 + f / 400))
x *= .55 + .45 * np.abs(np.sin(2 * np.pi * 5.2 * t))
x += .5 * lp(rng.standard_normal(t.size), 900) * np.exp(-t * 2.2) * (.4 + .6 * np.abs(shake))
x *= np.minimum(1, t / .012)
save("thunder", x, .75)
