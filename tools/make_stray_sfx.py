#!/usr/bin/env python3
"""Fluttershy's strays (game/world/strays.gd), synthesized, no recordings: jingle (the little bell
on a tag), knock (three polite knocks), creak (a door that has never been opened), groan (a house
making up its mind), slam (the whole front of it, flat on the grass), pop (a board out of its
hole), pat (a bunny landing on grass: soft, small, no pitch to it). Writes 44.1 kHz mono 16-bit WAVs to game/assets/audio/scenes/strays/."""
import os
import wave
import numpy as np
from scipy.signal import butter, lfilter

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "audio", "scenes", "strays")
rng = np.random.default_rng(11)


def t(s):
    return np.arange(int(SR * s)) / SR


def noise(s, lo, hi):
    b, a = butter(2, [lo / (SR / 2), hi / (SR / 2)], btype="band")
    return lfilter(b, a, rng.standard_normal(int(SR * s)))


def put(x, s, at, g=1.0):
    i = int(SR * at)
    n = min(len(s), len(x) - i)
    x[i:i + n] += s[:n] * g


def write(name, x, peak):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    n = int(SR * .02)
    x[-n:] *= np.linspace(1, 0, n)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


# A tiny brass bell, shaken: three quick strikes, each a little different.
def ting(f, d):
    q = t(.5)
    x = sum(g * np.sin(2 * np.pi * f * r * q) * np.exp(-q / (d * k)) for r, g, k in ((1, 1, 1), (2.76, .5, .5), (5.4, .22, .25)))
    x[:60] *= np.linspace(0, 1, 60)
    return x


x = np.zeros(int(SR * .75))
for at, f, g in ((0, 2350, .8), (.085, 2480, 1), (.19, 2300, .55)):
    put(x, ting(f, .12), at, g)
write("jingle", x, .45)


def thunk(f, d, s=.25):
    q = t(s)
    body = sum(g * np.sin(2 * np.pi * f * r * q) * np.exp(-q / (d * k)) for r, g, k in ((1, 1, 1), (1.6, .5, .7), (2.7, .3, .4)))
    return body + noise(s, 600, 4000) * np.exp(-q / .006) * .7


# Knock, knock, knock: soft, hollow (there is nothing behind it).
x = np.zeros(int(SR * 1.1))
for at, g in ((0, .8), (.26, 1), (.52, .7)):
    put(x, thunk(190, .06), at, g)
write("knock", x, .65)


# Wood on wood, slipping and catching: a pulse train through a few resonances.
def squeal(s, f0, f1, rate0, rate1, wob):
    q = t(s)
    k = q / s
    rate = rate0 + (rate1 - rate0) * k + wob * np.sin(2 * np.pi * 1.7 * q)
    ph = np.cumsum(rate) / SR
    pulse = np.diff(np.floor(ph), prepend=0) * (1 + .4 * rng.standard_normal(len(q)))
    y = np.zeros(len(q))
    for m, g in ((1, 1), (2.1, .6), (3.4, .35)):
        f = f0 * m
        b, a = butter(2, [f * .93 / (SR / 2), min(f1 * m * 1.07, 20000) / (SR / 2)], btype="band")
        y += lfilter(b, a, pulse) * g
    return y * np.sin(np.pi * np.clip(k, 0, 1)) ** .5


x = squeal(1.5, 520, 760, 38, 95, 14)
write("creak", x, .5)
x = np.zeros(int(SR * 1.9))
put(x, squeal(1.8, 150, 240, 14, 46, 6), 0)
put(x, squeal(1.1, 380, 520, 20, 70, 9), .7, .5)
write("groan", x, .6)

# Down it comes: a gust pushed out from under it, a great flat slap, boards settling.
x = np.zeros(int(SR * 2.4))
q = t(.5)
put(x, noise(.5, 120, 900) * (q / .5) ** 2, 0, .5)
q = t(.9)
slap = np.sin(2 * np.pi * (52 + 40 * np.exp(-q / .03)) * q) * np.exp(-q / .2) * 1.6
slap += noise(.9, 90, 2600) * np.exp(-q / .07) * 1.3 + noise(.9, 2000, 8000) * np.exp(-q / .02) * .8
put(x, slap, .48)
for at, g, f in ((.8, .28, 240), (.93, .2, 300), (1.12, .16, 210), (1.5, .1, 330)):
    put(x, thunk(f, .04), at, g)
q = t(1.6)
put(x, noise(1.6, 300, 1500) * np.exp(-q / .4), .55, .22)
write("slam", x, .9)

# A board out of its hole.
q = t(.2)
x = np.sin(2 * np.pi * np.cumsum(260 + 500 * q / .2) / SR) * np.exp(-q / .05) + thunk(320, .03, .2) * .5
write("pop", x, .5)

# Two little feet on grass: a breath of low noise, and the blades it bends.
q = t(.13)
x = noise(.13, 90, 420) * (1 - np.exp(-q / .003)) * np.exp(-q / .022)
x /= np.max(np.abs(x))
g = noise(.13, 1400, 4200) * (1 - np.exp(-q / .008)) * np.exp(-q / .03)
x += .3 * g / np.max(np.abs(g))
write("pat", x, .3)
print("STRAY_SFX_OK")
