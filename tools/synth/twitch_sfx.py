#!/usr/bin/env python3
"""Pinkie's twitchy tail (game/world/twitchy_tail.gd): a piano, an anvil and good china meeting a lawn, and
what goes by under it. All synthesized."""
import os
import wave
import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "../../game/assets/audio/scenes/pinkie")
rng = np.random.default_rng(7)


def t(s):
    return np.arange(int(s * SR)) / SR


def band(x, lo, hi):
    return sosfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), x)


def low(x, hi):
    return sosfilt(butter(3, hi, "low", fs=SR, output="sos"), x)


def thud(s, f=70, d=.12):
    x = t(s)
    return np.sin(2 * np.pi * (f * x + f * .06 * (1 - np.exp(-x * 30)))) * np.exp(-x / d)


def save(name, x, peak):
    x = x / np.max(np.abs(x)) * 10 ** (peak / 20)
    n = int(.02 * SR)
    x[-n:] *= np.linspace(1, 0, n)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print(name, round(len(x) / SR, 2))


def piano():
    x = t(2.6)
    y = thud(2.6, 60, .16) * 1.4 + band(rng.standard_normal(len(x)), 300, 3000) * np.exp(-x / .05) * .8
    for i, m in enumerate((28, 33, 40, 45, 46, 52, 57, 58, 64, 69, 75, 76)):
        f = 440 * 2 ** ((m - 69) / 12) * (1 + .006 * rng.standard_normal())
        d = int(rng.random() * .09 * SR)
        s = sum(np.sin(2 * np.pi * f * k * x * (1 + .0004 * k * k)) / k ** 1.3 * np.exp(-x * (1.3 + .5 * k)) for k in range(1, 7))
        y[d:] += .26 * s[:len(x) - d]
    save("tw_piano", y, -3)


def anvil():
    x = t(1.5)
    y = thud(1.5, 55, .14) * 1.2
    for f, a, d in ((1180, .5, .4), (2210, .35, .3), (3320, .22, .2), (4710, .12, .12)):
        y += a * np.sin(2 * np.pi * f * x) * np.exp(-x / d)
    save("tw_anvil", y, -5)


def china():
    x = t(1.1)
    y = band(rng.standard_normal(len(x)), 2500, 9000) * np.exp(-x / .03) * .6
    for _ in range(26):
        d = int((rng.random() ** 2) * .55 * SR)
        f = 1900 + 4200 * rng.random()
        s = np.sin(2 * np.pi * f * x) * np.exp(-x / (.02 + .05 * rng.random())) * (.1 + .25 * rng.random())
        y[d:] += s[:len(x) - d]
    save("tw_china", y, -6)


def under():
    """Something soft, a long way down, sliding by in a pipe; and the end of the pipe."""
    x = t(2.4)
    slide = low(band(rng.standard_normal(len(x)), 60, 420), 300)
    env = np.interp(x, [0, .15, 1.25, 1.42, 2.4], [0, .25, 1, 0, 0]) * (1 + .4 * np.sin(2 * np.pi * 7 * x))
    y = slide * env * 1.6
    k = int(1.45 * SR)
    b = thud(.95, 48, .15) + .35 * low(rng.standard_normal(int(.95 * SR)), 180) * np.exp(-t(.95) / .06) * 3
    y[k:k + len(b)] += b[:len(y) - k] * 1.3
    e = int(.16 * SR)
    y[e:] += .25 * y[:-e]
    save("tw_under", low(y, 420), -4)


def wiggle():
    x = t(.34)
    f = 520 + 260 * np.sin(2 * np.pi * 13 * x)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * x / .34) ** .7
    save("tw_wiggle", y + .3 * np.sin(4 * np.pi * np.cumsum(f) / SR) * np.exp(-x * 9), -9)


for f in (piano, anvil, china, under, wiggle):
    f()
