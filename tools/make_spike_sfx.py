#!/usr/bin/env python3
"""Spike's hiccups (game/world/spike_hoard.gd), synthesized, no recordings: burp (a cartoon bubble
coming up and popping), puff (a stove pipe clears its throat), creak (a cord with a lot of pull on
it), tug (the other end takes up the slack: a low thrum, small bells), jingle (name tags on a cord),
slack (a cord falls on grass), couch (a couch lands). Writes 44.1 kHz mono 16-bit WAVs to
game/assets/audio/scenes/spike/."""
import os
import wave
import numpy as np
from scipy.signal import butter, lfilter

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "audio", "scenes", "spike")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(6)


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


# Up from the bottom, wobbling, and a cork.
q = t(.3)
x = np.zeros(int(SR * .75))
put(x, sweep(110 + 240 * (q / .3) ** 2 + 30 * np.sin(2 * np.pi * 24 * q), np.sin(np.pi * q / .3) ** .6 * (1 + .5 * np.sin(2 * np.pi * 24 * q))), 0, .7)
q = t(.09)
put(x, sweep(300 + 900 * q / .09, np.exp(-q / .03)), .29, 1.0)
q = t(.4)
put(x, noise(.4, 300, 2600) * np.exp(-q / .1), .3, .8)
write("burp", x, .6)

q = t(.9)
x = np.sin(2 * np.pi * (70 - 25 * q) * q) * np.exp(-q / .12) + noise(.9, 120, 900) * np.minimum(q / .04, 1) * np.exp(-q / .22) * 1.4
write("puff", x, .65)

q = t(.8)
grain = (np.sin(2 * np.pi * np.cumsum(17 + 16 * q) / SR) > .86) * 1.0
x = lfilter(*butter(2, [380 / (SR / 2), 1500 / (SR / 2)], btype="band"), grain * rng.uniform(.6, 1, len(q))) * np.sin(np.pi * q / .8) ** .5
write("creak", x, .4)

q = t(1.1)
x = (np.sin(2 * np.pi * (58 + 12 * np.exp(-q / .05)) * q) + .5 * np.sin(2 * np.pi * 116 * q) + .25 * np.sin(2 * np.pi * 174.6 * q)) * np.exp(-q / .26)
put(x, noise(.1, 200, 1200) * np.exp(-t(.1) / .02), 0, .8)
put(x, jingle(9, .16), .03, .16)
write("tug", x, .8)
write("jingle", jingle(8, .22), .35)

x = np.zeros(int(SR * .7))
put(x, noise(.2, 200, 1800) * np.exp(-t(.2) / .05), 0, 1.0)
put(x, noise(.25, 300, 2600) * np.exp(-t(.25) / .07), .09, .5)
put(x, jingle(10, .2), .05, .25)
write("slack", x, .5)

q = t(.8)
x = np.sin(2 * np.pi * (52 + 40 * np.exp(-q / .03)) * q) * np.exp(-q / .16) + noise(.8, 90, 600) * np.exp(-q / .06) * .7
for i, f in enumerate((210, 262, 180)):
    put(x, sweep(f + 40 * np.sin(2 * np.pi * 13 * t(.4)), np.exp(-t(.4) / .12)), .1 + .05 * i, .16)
write("couch", x, .85)
