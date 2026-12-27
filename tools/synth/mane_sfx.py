#!/usr/bin/env python3
"""The big pony games (game/char_games/, 2026-12-25): a fairground bell, mud, a rope that goes.
All synthesized."""
import os
import wave
import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "../../game/assets/audio/scenes/mane")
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




def bell():
    x = t(1.9)
    y = np.zeros(len(x))
    for f, a, d in ((1046, .6, .8), (2093 * 1.004, .4, .55), (2790, .3, .4), (4180, .2, .22), (5570, .12, .12)):
        y += a * np.sin(2 * np.pi * f * x) * np.exp(-x / d) * (1 + .12 * np.sin(2 * np.pi * 5.5 * x))
    y += band(rng.standard_normal(len(x)), 3000, 9000) * np.exp(-x / .008) * .5
    save("bell", y, -5)


def dong():
    """The same bell with a head in it."""
    x = t(1.3)
    y = thud(1.3, 90, .1) * .8
    for f, a, d in ((392, .7, .35), (787, .4, .28), (1190, .22, .16), (2093, .12, .08)):
        y += a * np.sin(2 * np.pi * f * x * (1 + .01 * np.sin(2 * np.pi * 9 * x))) * np.exp(-x / d)
    save("dong", y, -4)


def mud():
    x = t(1.1)
    y = thud(1.1, 62, .11) * 1.1 + low(rng.standard_normal(len(x)), 1400) * np.exp(-x / .07) * 1.4
    for _ in range(16):
        d = int((.05 + rng.random() * .6) * SR)
        n = int(.07 * SR)
        z = np.arange(n) / SR
        f = 240 + 500 * rng.random()
        b = np.sin(2 * np.pi * (f * z + f * 4 * z * z)) * np.sin(np.pi * z / .07) ** 2 * (.12 + .2 * rng.random())
        y[d:d + n] += b[:len(y) - d]
    save("mud", y, -4)


def twang():
    x = t(.9)
    f = 180 + 420 * np.exp(-x / .05)
    p = 2 * np.pi * np.cumsum(f) / SR
    y = (np.sin(p) + .5 * np.sin(2 * p) + .25 * np.sin(3.01 * p)) * np.exp(-x / .22) * (1 + .5 * np.sin(2 * np.pi * 26 * x))
    y += band(rng.standard_normal(len(x)), 1500, 7000) * np.exp(-x / .012) * .9
    save("twang", y, -5)


def strain():
    x = t(.8)
    y = np.zeros(len(x))
    k = 0
    while k < len(x) - 900:
        n = 700
        z = np.arange(n) / SR
        y[k:k + n] += np.sin(2 * np.pi * (300 + 300 * k / len(x)) * z) * np.exp(-z / .004) * (.6 + .4 * rng.random())
        k += int(SR * (.03 - .017 * k / len(x)) * (.8 + .4 * rng.random()))
    save("strain", band(y, 200, 4000), -12)


for f in (bell, dong, mud, twang, strain):
    f()


def stare():
    """Everything holds its breath: a low string swelling, a heart under it, a shimmer coming up; and it lands."""
    x = t(3.4)
    up = np.clip(x / 2.2, 0, 1) ** 1.6 * np.where(x < 2.2, 1, np.exp(-(x - 2.2) / .5))
    y = sum(np.sin(2 * np.pi * f * x + .4 * np.sin(2 * np.pi * 5 * x)) / k for k, f in enumerate((73.4, 110.2, 146.8, 155.6, 220.4), 1)) * up * .5
    y += sum(np.sin(2 * np.pi * f * x) for f in (1174, 1244, 1760)) * up ** 3 * .1 * (1 + .6 * np.sin(2 * np.pi * 11 * x))
    for at in (.2, .5, 1.0, 1.3, 1.75, 2.0):
        k = int(at * SR)
        b = thud(.4, 52, .09) * .8
        y[k:k + len(b)] += b
    k = int(2.2 * SR)
    b = thud(1.1, 44, .3) * 1.6
    y[k:k + len(b)] += b[:len(y) - k]
    save("stare", y, -3)


def stone():
    x = t(1.0)
    y = np.zeros(len(x))
    for _ in range(40):
        d = int(rng.random() * .75 * SR)
        n = int(.05 * SR)
        z = np.arange(n) / SR
        y[d:d + n] += band(rng.standard_normal(n), 500, 3500) * np.exp(-z / .008) * (.3 + rng.random() * .7)
    save("stone", y + .4 * low(rng.standard_normal(len(x)), 220) * np.sin(np.pi * x) * 2, -8)


def squawk():
    """A hen, but much too big."""
    x = t(1.15)
    f = 210 + 260 * np.exp(-((x - .3) / .16) ** 2) + 40 * np.sin(2 * np.pi * 27 * x)
    p = 2 * np.pi * np.cumsum(f) / SR
    y = np.tanh(3 * (np.sin(p) + .6 * np.sin(2 * p + 1) + .4 * np.sin(3 * p))) * np.interp(x, [0, .06, .5, .8, 1.15], [0, 1, .9, .35, 0])
    y += band(rng.standard_normal(len(x)), 900, 4000) * np.interp(x, [0, .05, .6, 1.15], [0, .5, .3, 0])
    save("squawk", low(y, 5200), -7.2)


for f in (stare, stone, squawk):
    f()
