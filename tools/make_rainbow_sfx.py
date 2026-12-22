#!/usr/bin/env python3
"""Rainbow Dash's practice (game/world/rainbow_run.gd), synthesized, no recordings: boing (a cloud
gives and springs back), pop (a cloud comes apart), herd (hooves by the hundred, far off; loops),
hush (all of them stopping at once), touch (a hoof on a rainbow), pulse (the rainbow takes a breath
and pushes). Writes 44.1 kHz mono 16-bit WAVs to game/assets/audio/scenes/rainbow/."""
import os
import wave
import numpy as np
from scipy.signal import butter, lfilter

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "audio", "scenes", "rainbow")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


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
    print("%-8s %.2f s" % (name, len(x) / SR))


def sweep(f, amp):
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * amp


def bell(f, d, s=.35):
    q = t(s)
    return sum(g * np.sin(2 * np.pi * f * r * q) * np.exp(-q / (d * k)) for r, g, k in ((1, 1, 1), (2.76, .5, .5), (5.4, .25, .3)))


def jingle(n, spread, s=.6):
    x = np.zeros(int(SR * s))
    for _ in range(n):
        put(x, bell(rng.uniform(2300, 4200), .05), rng.uniform(0, spread), rng.uniform(.3, 1))
    return x


q = t(.55)
x = sweep(170 + 210 * (1 - np.exp(-q / .09)) + 22 * np.sin(2 * np.pi * 11 * q) * np.exp(-q / .15), np.exp(-q / .16))
x += noise(.55, 200, 1400) * np.exp(-q / .05) * .8
write("boing", x, .5)

q = t(.4)
write("pop", noise(.4, 300, 3200) * np.exp(-q / .06) + np.sin(2 * np.pi * (240 - 200 * q) * q) * np.exp(-q / .05), .45)

# Four seconds, end to end: hooves on something that is not ground.
n = int(SR * 4)
x = np.zeros(n)
for _ in range(46):
    beat = 4 / rng.integers(7, 11)
    at, f, g = rng.uniform(0, beat), rng.uniform(70, 150), rng.uniform(.2, 1)
    q = t(.16)
    hit = (np.sin(2 * np.pi * f * q) + .25 * np.sin(2 * np.pi * f * 3.1 * q)) * np.exp(-q / .035) * g
    while at < 4:
        for k, h in ((0, .7), (.11, .8), (.2, 1)):
            i = (int(SR * (at + k)) + np.arange(len(hit))) % n
            x[i] += hit * h
        at += beat
x = x / np.max(np.abs(x)) * .5
with wave.open(os.path.join(OUT, "herd.wav"), "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((x * 32767).astype(np.int16).tobytes())

q = t(1.6)
x = noise(1.6, 80, 700) * np.exp(-q / .12) + np.sin(2 * np.pi * (64 - 14 * q) * q) * np.exp(-q / .4)
put(x, bell(1320, .5, 1.2), .3, .12)
write("hush", x, .7)

q = t(1.8)
x = np.zeros(len(q))
for i, f in enumerate((523.3, 659.3, 784, 987.8, 1174.7)):
    put(x, bell(f, .45, 1.2), .07 * i, .5)
write("touch", x, .4)

q = t(2.4)
x = noise(2.4, 60, 500) * np.sin(np.pi * np.minimum(q / 1.5, 1)) ** 2 + np.sin(2 * np.pi * (48 + 26 * q) * q) * np.sin(np.pi * q / 2.4) ** 2 * .8
write("pulse", x, .7)
