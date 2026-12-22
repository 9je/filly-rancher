#!/usr/bin/env python3
"""Derpy's round (game/world/mail_round.gd), synthesized, no recordings: flap (a brass letter flap
falls shut), slide (an envelope through it), machine (what answers a letter, behind the wall: a
press comes down once), room (the same place, running, a loop), take (a letter pulled out of your
mouth), spit (a letter box changes its mind), slap (an envelope, on a face), inside (somepony walks
into the other side of the wall). Writes 44.1 kHz mono 16-bit WAVs to
game/assets/audio/scenes/mail/."""
import os
import wave
import numpy as np
from scipy.signal import butter, lfilter

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "audio", "scenes", "mail")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(21)


def t(s):
    return np.arange(int(SR * s)) / SR


def band(x, lo, hi):
    b, a = butter(2, [lo / (SR / 2), hi / (SR / 2)], btype="band")
    return lfilter(b, a, x)


def low(x, hi, n=3):
    b, a = butter(n, hi / (SR / 2))
    return lfilter(b, a, x)


def noise(s, lo, hi):
    return band(rng.standard_normal(int(SR * s)), lo, hi)


def put(x, s, at, g=1.0):
    i = int(SR * at)
    n = min(len(s), len(x) - i)
    x[i:i + n] += s[:n] * g


def write(name, x, peak, fade=.02):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    n = int(SR * fade)
    if n:
        x[-n:] *= np.linspace(1, 0, n)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    print("%-8s %.2f s" % (name, len(x) / SR))


def clank(f, d, s=.4):
    q = t(s)
    x = sum(g * np.sin(2 * np.pi * f * r * q) * np.exp(-q / (d * k)) for r, g, k in ((1, 1, 1), (2.32, .7, .6), (3.87, .45, .4), (5.9, .25, .25)))
    return x + noise(s, 1500, 9000) * np.exp(-q / .005) * .9


def thud(f, d, s=.5):
    q = t(s)
    return np.sin(2 * np.pi * (f * q + f * .35 * (1 - np.exp(-q / .03)) * .03)) * np.exp(-q / d) + noise(s, 80, 700) * np.exp(-q / .03) * .5


x = np.zeros(int(SR * .5))
put(x, clank(820, .05), 0, .9)
put(x, clank(910, .035), .095, .45)
put(x, clank(870, .03), .16, .2)
write("flap", x, .6)

q = t(.42)
write("slide", noise(.42, 1800, 8000) * np.sin(np.pi * np.clip(q / .42, 0, 1)) ** .7 * (1 + .5 * np.sin(2 * np.pi * 31 * q)), .32)

# Ka-chunk: something heavy, on rails, and one small bell at the end of it.
x = np.zeros(int(SR * .95))
put(x, noise(.22, 200, 1400) * np.linspace(.1, 1, int(SR * .22)), 0, .35)
put(x, thud(62, .16), .22, 1.0)
put(x, clank(240, .06), .225, .45)
put(x, clank(330, .04), .36, .22)
write("machine", low(x, 1100), .75)

# The room behind it: a slow press every second, a hum. Loops without a seam.
n = SR * 4
q = np.arange(n) / SR
x = .16 * np.sin(2 * np.pi * 50 * q) + .09 * np.sin(2 * np.pi * 100 * q) + .04 * np.sin(2 * np.pi * 150 * q)
buf = np.zeros(n)
for k in range(4):
    s = low(thud(58, .13) + .3 * clank(210, .05, .5), 800)
    i = k * SR
    buf[i:i + len(s)] += s * (.62 if k % 2 else .5)
h = np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * (np.exp(-np.fft.rfftfreq(n, 1 / SR) / 260)), n)
write("room", x + buf + h / np.max(np.abs(h)) * .1, .5, 0)

# Gone: a quick paper zip that goes up, and the flap.
q = t(.17)
x = np.zeros(int(SR * .55))
put(x, noise(.17, 2500, 11000) * (q / .17) ** 2, 0, 1.0)
put(x, clank(860, .045), .165, .55)
write("take", x, .6)

# Boing-ish: a tin door, a spring.
q = t(.45)
f = 210 + 260 * np.exp(-q / .07) + 22 * np.sin(2 * np.pi * 19 * q)
x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-q / .11)
x += clank(560, .03, .45) * .5
write("spit", x, .55)

# Flat paper, hard: a clap with no ring to it.
q = t(.22)
write("slap", noise(.22, 700, 6500) * np.exp(-q / .016) + noise(.22, 200, 900) * np.exp(-q / .03) * .8, .7)

# Bonk, from in there.
x = np.zeros(int(SR * .9))
put(x, thud(118, .09), 0, 1.0)
put(x, thud(82, .12), .012, .8)
put(x, thud(105, .05), .27, .22)
write("inside", low(x, 520), .85)
