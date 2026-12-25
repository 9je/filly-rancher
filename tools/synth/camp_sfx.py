#!/usr/bin/env python3
"""The Crusaders' camp, and the night about it (game/world/crusader_camp.gd, night_small.gd): a fire, a small tune on a box with
strings, a twig, a marshmallow, an owl, a bin. All synthesized.
usage: python3 tools/synth/camp_sfx.py   -> game/assets/audio/scenes/camp/"""
import os
import sys

import numpy as np
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import scene_synth as S  # noqa: E402

SR = S.SR
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "camp")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(66)


def T(d):
    return np.arange(int(d * SR)) / SR


def hiss(d, lo, hi):
    return S.bandpass(rng.standard_normal(int(d * SR)), lo, hi)


def put(x, y, at, g=1.0):
    a = int(at * SR)
    n = min(len(y), len(x) - a)
    if n > 0:
        x[a:a + n] += g * y[:n]


def save(name, x, db):
    x = np.clip(S.peak_norm(x, db), -1, 1)
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (x * 32767).astype(np.int16))
    print("CAMP_SFX", name, round(len(x) / SR, 2))


# The fire: a low breath and crackles, seven seconds, closed on itself.
D = 7.0
f = 1.0
x = np.zeros(int((D + f) * SR))
b = hiss(D + f, 90, 420)
sway = 1 + .4 * np.sin(2 * np.pi * T(D + f) * 2 / D) + .2 * np.sin(2 * np.pi * T(D + f) * 5 / D)
x += .16 * b / np.std(b) * sway[:len(b)] * .25
for k in range(95):
    d = rng.uniform(.004, .022)
    c = hiss(.05, rng.uniform(900, 2400), rng.uniform(3200, 8000)) * np.exp(-T(.05) / d)
    put(x, c / np.max(np.abs(c)), rng.uniform(0, D + f - .1), rng.uniform(.05, .5) ** 1.6)
n, m = int(D * SR), int(f * SR)
u = np.linspace(0, 1, m)
x[:m] = x[:m] * np.sqrt(u) + x[n:n + m] * np.sqrt(1 - u)
save("fire", x[:n], -10)

# Their tune: eight bars in three on four strings, a little out of time. Heard over the grass at night.
beat = .3
bars = [((60, 64, 67), 76), ((60, 64, 67), 72), ((65, 69, 72), 77), ((67, 71, 74), 74), ((60, 64, 67), 76), ((57, 60, 64), 72), ((67, 71, 74), 71), ((60, 64, 67), 72)]
second = [79, None, 81, 77, 79, 76, 74, None]
x = np.zeros(int((len(bars) * 3 * beat + 1.6) * SR))
for i, (ch, top) in enumerate(bars):
    t = i * 3 * beat
    put(x, S.pluck(S.midi_hz(ch[0] - 0), 1.1, .35, seed=i + 1), t, .8)
    for k in (1, 2):
        for q, m_ in enumerate(ch[1:]):
            put(x, S.pluck(S.midi_hz(m_), .5, .4, seed=20 + i + q), t + k * beat + q * .014 + rng.uniform(0, .015), .4)
    put(x, S.pluck(S.midi_hz(top), .9, .7, seed=40 + i), t + rng.uniform(0, .02), .9)
    if second[i]:
        put(x, S.pluck(S.midi_hz(second[i]), .7, .7, seed=60 + i), t + 2 * beat + rng.uniform(0, .02), .7)
save("tune", S.reverb(S.fade_tail(x, .5), .8, .15), -5)

# A twig, out there.
x = np.zeros(int(.9 * SR))
for at, g in ((0, 1), (.035, .6), (.31, .25)):
    c = hiss(.12, 700, 5200) * np.exp(-T(.12) / .011) + .6 * np.sin(2 * np.pi * 420 * T(.12)) * np.exp(-T(.12) / .016)
    put(x, c, at, g)
save("twig", S.reverb(S.fade_tail(x, .2), 1.4, .35), -4)

# Three small ponies at once, on slide whistles.
x = np.zeros(int(1.3 * SR))
for k, (f0, f1) in enumerate(((620, 1500), (760, 1900), (520, 1320))):
    d = .75
    t = T(d)
    q = f0 + (f1 - f0) * np.minimum(1, t / .22) + 45 * np.sin(2 * np.pi * (11 + k) * t)
    ph = 2 * np.pi * np.cumsum(q) / SR
    put(x, (np.sin(ph) + .3 * np.sin(2 * ph)) * np.minimum(1, t / .02) * np.minimum(1, (d - t) / .2), .03 * k, .5)
save("eek", S.reverb(S.fade_tail(x, .2), .8, .2), -6)

# The marshmallow: over the fire; caught; and out again with a breath.
t = T(2.4)
x = hiss(2.4, 3000, 9000) * (.5 + .5 * np.abs(np.sin(2 * np.pi * 7 * t) * np.sin(2 * np.pi * 2.3 * t)))
save("sizzle", S.fade_tail(x * np.minimum(1, t / .3), .5), -16)
t = T(.7)
save("whoof", S.fade_tail(hiss(.7, 120, 1400) * np.minimum(1, t / .05) * np.exp(-t / .2), .2), -6)
t = T(.55)
save("blow", S.fade_tail(hiss(.55, 700, 3800) * np.sin(np.pi * np.minimum(1, t / .5)) ** .6, .1), -11)

# The owl: hoo, hoo-hooo. Round, on an ocarina.
x = np.zeros(int(2.1 * SR))
for at, d, f0 in ((0, .26, 415), (.42, .2, 415), (.66, .62, 370)):
    t = T(d)
    q = f0 * (1 + .03 * np.sin(np.pi * t / d))
    ph = 2 * np.pi * np.cumsum(q) / SR
    put(x, (np.sin(ph) + .12 * np.sin(2 * ph)) * np.sin(np.pi * np.minimum(1, t / d)) ** .5, at)
save("who", S.reverb(S.fade_tail(x, .3), 1.6, .3), -6)
t = T(.5)
ph = 2 * np.pi * np.cumsum(400 * (1 + .25 * (t / .5) ** 2)) / SR
save("who_ask", S.reverb(S.fade_tail((np.sin(ph) + .12 * np.sin(2 * ph)) * np.sin(np.pi * t / .5) ** .5, .1), 1.4, .28), -6)

# The bin: something is in it.
for i in range(3):
    x = np.zeros(int(.8 * SR))
    for k in range(3 + i):
        s = rng.uniform(.8, 1.3)
        y = sum(a * np.sin(2 * np.pi * fr * s * T(.4)) * np.exp(-T(.4) / d) for fr, a, d in ((310, 1, .09), (742, .6, .07), (1290, .4, .05), (2210, .25, .03)))
        put(x, y, rng.uniform(0, .35), rng.uniform(.3, 1))
    save("bin_%d" % (i + 1), S.reverb(S.fade_tail(x, .2), .5, .15), -8)
x = np.zeros(int(.8 * SR))
for k in range(6):
    d = .07
    t = T(d)
    ph = 2 * np.pi * np.cumsum(1250 + 500 * np.sin(np.pi * t / d) + 130 * (k % 3)) / SR
    put(x, np.sign(np.sin(ph)) * .3 * np.sin(np.pi * t / d) + np.sin(ph) * np.sin(np.pi * t / d), k * .095)
save("chitter", S.fade_tail(S.lowpass(x, 5200), .1), -12)

# A light, into the jar.
x = S.glock(S.midi_hz(88), .9)
save("light", S.reverb(S.fade_tail(x, .3), .9, .25), -10)
