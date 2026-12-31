#!/usr/bin/env python3
"""The Magic Duel (game/world/duel_play.gd): three tunes and what red magic sounds like. All synthesized.

usage: python3 tools/synth/duel_sfx.py [name ...]   -> game/assets/audio/scenes/duel/

duel   16 bars of 4/4 at 152, C minor: a low march, bells over it, somepony very sure of herself; closes on itself
haul   16 bars of 2/4 at 144, G major: a bassoon that has been told to pull, and a xylophone that has not
sneak  8 bars of 4/4 at 126, E minor: on the tips of four hooves
"""
import os
import subprocess
import sys

import numpy as np
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import scene_synth as S  # noqa: E402

SR = S.SR
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "duel")
os.makedirs(OUT, exist_ok=True)
ONLY = sys.argv[1:]
rng = np.random.default_rng(35)


def T(d):
    return np.arange(int(d * SR)) / SR


def gliss(f, parts=((1, 1.0),)):
    ph = 2 * np.pi * np.cumsum(f) / SR
    return sum(g * np.sin(h * ph) for h, g in parts)


def hiss(d, lo, hi):
    return S.bandpass(rng.standard_normal(int(d * SR)), lo, hi)


def put(x, y, at, g=1.0):
    a = int(at * SR)
    n = min(len(y), len(x) - a)
    if n > 0:
        x[a:a + n] += g * y[:n]


def wrap(x, y, at, g=1.0):
    np.add.at(x, (int(at * SR) + np.arange(len(y))) % len(x), g * y)


def round_(x, room, wet):
    y = S.reverb(np.concatenate([x, x]), room, wet)
    return y[len(x):2 * len(x)]


def wav(name, x, db):
    if ONLY and name not in ONLY:
        return
    x = S.peak_norm(x(), db)
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    print("DUEL_SFX", name, round(len(x) / SR, 2))


def ogg(name, make, db):
    if ONLY and name not in ONLY:
        return
    wav(name, make, db)
    p = os.path.join(OUT, name)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p + ".wav", "-c:a", "libvorbis", "-q:a", "5", p + ".ogg"], check=True)
    os.remove(p + ".wav")


def thump(f0=58, up=90, tau=.1):
    t = T(.45)
    return np.sin(2 * np.pi * np.cumsum(f0 + up * np.exp(-t / .03)) / SR) * np.exp(-t / tau) + .4 * hiss(.45, 100, 1500) * np.exp(-t / .03)


def brass(m, d):
    """A small brass section: a buzz that opens as it is held."""
    t = T(d)
    f = S.midi_hz(m) * (1 + .004 * np.sin(2 * np.pi * 5.5 * t))
    e = np.clip(t / .03, 0, 1) * np.clip((d - t) / .06, 0, 1)
    y = gliss(f, tuple((h, 1 / h ** 1.15) for h in range(1, 9)))
    return S.lowpass(y, 2600) * e * .5


def duel():
    B = 60 / 152
    x = np.zeros(int(16 * 4 * B * SR))
    ch = ["C", "C", "Ab", "G", "C", "Eb", "F", "G", "Ab", "Bb", "C", "C", "Fm", "D", "G", "G"]
    low = {"C": 36, "Ab": 44, "G": 43, "Eb": 39, "F": 41, "Bb": 46, "Fm": 41, "D": 38}
    tri = {"C": (60, 63, 67), "Ab": (60, 63, 68), "G": (59, 62, 67), "Eb": (58, 63, 67), "F": (60, 65, 68), "Bb": (58, 62, 65), "Fm": (60, 65, 68), "D": (60, 62, 66)}
    tune = [(0, 72, 1.5), (1.5, 75, .5), (2, 79, 2), (4, 80, 1), (5, 79, 1), (6, 77, .5), (6.5, 75, .5), (7, 74, 1),
            (8, 75, 1.5), (9.5, 72, .5), (10, 68, 2), (12, 74, 1), (13, 71, 1), (14, 67, 2),
            (16, 72, 1.5), (17.5, 75, .5), (18, 79, 2), (20, 82, 1), (21, 79, 1), (22, 75, 2),
            (24, 84, 1.5), (25.5, 82, .5), (26, 80, 1), (27, 77, 1), (28, 79, 3),
            (32, 80, 1), (33, 84, 1), (34, 80, 1), (35, 75, 1), (36, 82, 1), (37, 86, 1), (38, 82, 1), (39, 77, 1), (40, 87, 1.5), (41.5, 86, .5), (42, 84, 2), (44, 79, 1), (45, 75, 1), (46, 72, 2),
            (48, 80, .5), (48.5, 77, .5), (49, 80, .5), (49.5, 84, .5), (50, 80, 1), (51, 77, 1), (52, 78, .5), (52.5, 74, .5), (53, 78, .5), (53.5, 81, .5), (54, 84, 2),
            (56, 83, 1), (57, 79, 1), (58, 83, 1), (59, 86, 1), (60, 79, 1), (61, 77, 1), (62, 74, 1), (63, 71, 1)]
    for at, m, d in tune:
        wrap(x, brass(m - 12, d * B * .95), at * B, .42)
        wrap(x, S.xylo(S.midi_hz(m + 12), .5), at * B, .30)
    for k, c in enumerate(ch):
        for j in range(8):
            at = (k * 4 + j * .5) * B
            wrap(x, brass(low[c] + (0 if j % 4 != 3 else 12), B * .42), at, .50 if j % 2 == 0 else .30)
            if j % 2:
                for m in tri[c]:
                    wrap(x, S.pluck(S.midi_hz(m), .2, .6, m) * S.env_ad(int(.2 * SR), .001, .06), at, .20)
        for j in (0, 2):
            wrap(x, thump(48, 70, .12), (k * 4 + j) * B, .55)
        for j in (1, 3, 3.5):
            wrap(x, hiss(.12, 900, 6000) * np.exp(-T(.12) / .03), (k * 4 + j) * B, .28)
    return round_(x, .5, .12)


def haul():
    B = 60 / 144
    x = np.zeros(int(16 * 2 * B * SR))
    ch = "G G D D G C D G E E A A D C D G".split()
    lo = {"G": 43, "D": 38, "C": 36, "E": 40, "A": 45}
    tr = {"G": (59, 62, 67), "D": (57, 60, 66), "C": (60, 64, 67), "E": (59, 64, 68), "A": (57, 61, 64)}
    mel = [67, 0, 71, 74, 79, 0, 74, 71, 72, 0, 69, 66, 62, 66, 69, 72, 71, 0, 74, 79, 83, 0, 79, 76, 78, 76, 74, 72, 71, 67, 67, 0,
           76, 0, 80, 83, 88, 0, 83, 80, 81, 0, 76, 73, 69, 73, 76, 79, 78, 0, 74, 78, 76, 0, 72, 76, 74, 78, 81, 84, 79, 0, 67, 0]
    for i, m in enumerate(mel):
        if m:
            wrap(x, S.xylo(S.midi_hz(m + 5 - 5), .28), i * .5 * B, .5)
    for k, c in enumerate(ch):
        # Heave. And a slide up to it.
        t = T(B * .9)
        f0 = S.midi_hz(lo[c])
        f = f0 * (1 - .16 * np.exp(-t / .07))
        wrap(x, S.lowpass(gliss(f, tuple((h, 1 / h) for h in range(1, 9))), 1500) * np.clip(t / .02, 0, 1) * np.clip((t[-1] - t) / .08, 0, 1), k * 2 * B, .34)
        wrap(x, S.bassoonish(S.midi_hz(lo[c] + 7), B * .5, k), (k * 2 + 1) * B, .45)
        for j in (.5, 1.5):
            for m in tr[c]:
                wrap(x, S.pluck(S.midi_hz(m), .15, .6, m) * S.env_ad(int(.15 * SR), .001, .05), (k * 2 + j) * B, .22)
        wrap(x, thump(52, 60, .08), k * 2 * B, .4)
        wrap(x, S.woodblock(900, .06), (k * 2 + 1) * B, .3)
    return round_(x, .4, .08)


def sneak():
    B = 60 / 126
    x = np.zeros(int(8 * 4 * B * SR))
    ba = [40, 47, 40, 47, 40, 46, 40, 46, 45, 52, 45, 52, 47, 54, 47, 51]
    for i, m in enumerate(ba):
        for j in range(2):
            wrap(x, S.pluck(S.midi_hz(m), .5, .5, i + j) * S.env_ad(int(.5 * SR), .001, .14), (i * 2 + j) * B, .7 if j == 0 else .4)
    mel = [(0, 64), (.5, 67), (1, 71), (1.5, 70), (2, 71), (4, 64), (4.5, 67), (5, 70), (5.5, 69), (6, 70), (8, 69), (8.5, 72), (9, 76), (9.5, 75), (10, 76), (12, 78), (12.5, 75), (13, 71), (14, 66),
           (16, 76), (16.5, 75), (17, 76), (17.5, 71), (18, 67), (20, 76), (20.5, 75), (21, 76), (21.5, 70), (22, 64), (24, 72), (24.5, 71), (25, 69), (25.5, 66), (26, 69), (28, 71), (29, 75), (30, 71), (31, 63)]
    for at, m in mel:
        wrap(x, S.xylo(S.midi_hz(m + 12), .22), at * B, .42)
        wrap(x, S.pluck(S.midi_hz(m), .2, .7, m) * S.env_ad(int(.2 * SR), .001, .07), at * B, .4)
    for k in range(32):
        wrap(x, S.highpass(rng.standard_normal(int(.05 * SR)), 6000) * np.exp(-T(.05) / .01), (k + .5) * B, .10)
    return round_(x, .4, .10)


def zap():
    t = T(.7)
    f = 1500 * np.exp(-t / .16) + 170
    y = np.sign(gliss(f)) * .4 + gliss(f * 1.5) * .4
    y = y * (1 + .6 * np.sin(2 * np.pi * 47 * t)) * np.exp(-t / .2) + .5 * hiss(.7, 1500, 7000) * np.exp(-t / .07)
    return S.reverb(S.lowpass(y, 6500), .4, .15)


def bat():
    t = T(.5)
    y = thump(120, 260, .07)[:len(t)]
    y = np.pad(y, (0, len(t) - len(y)))
    return y + .6 * gliss(420 + 900 * t / t[-1]) * np.exp(-t / .12) + .5 * S.woodblock(700, .5)[:len(t)]


def small():
    t = T(.9)
    u = t / t[-1]
    y = gliss(500 * 2 ** (2.2 * u) * (1 + .05 * np.sin(2 * np.pi * 13 * t)), ((1, 1), (2, .4), (3, .15)))
    return y * np.clip(t / .02, 0, 1) * (1 - u) ** .7


def dome():
    t = T(2.6)
    u = np.clip(t / 1.1, 0, 1)
    y = gliss(900 * 2 ** (-3.2 * u), ((1, 1), (2, .5), (3, .3))) * np.where(t < 1.1, .25 + .5 * u, np.exp(-(t - 1.1) / .2))
    x = y + .35 * S.bandpass(rng.standard_normal(len(t)), 300, 2500) * np.where(t < 1.1, u ** 2, np.exp(-(t - 1.1) / .3))
    put(x, thump(40, 80, .3), 1.1, 1.4)
    for h, g in ((311, .5), (467, .35), (839, .22), (1244, .15)):
        put(x, np.sin(2 * np.pi * h * T(1.5)) * np.exp(-T(1.5) / .5), 1.1, g)
    return S.reverb(x, .8, .3)


def ring():
    """A finger flick at a very big glass."""
    t = T(2.2)
    x = sum(g * np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, g, d in ((220, .7, .8), (347, .6, .7), (571, .45, .5), (846, .3, .35), (1370, .22, .22), (2210, .12, .12)))
    return S.reverb(x * (1 + .15 * np.sin(2 * np.pi * 5 * t)) + .4 * hiss(2.2, 1500, 6000) * np.exp(-t / .02), .7, .25)


def break_():
    x = np.zeros(int(1.3 * SR))
    put(x, hiss(.5, 1800, 9000) * np.exp(-T(.5) / .08), 0, 1.0)
    put(x, thump(70, 100, .1), 0, .8)
    for k in range(26):
        f = rng.uniform(1900, 6200)
        d = rng.uniform(.05, .2)
        put(x, np.sin(2 * np.pi * f * T(d)) * np.exp(-T(d) / (d / 4)), rng.uniform(0, .8) ** 1.6, rng.uniform(.1, .35))
    return S.reverb(x, .4, .15)


def poof():
    t = T(.9)
    y = S.lowpass(rng.standard_normal(len(t)), 1400) * np.clip(t / .03, 0, 1) * np.exp(-t / .22) * 2.4
    for k in range(9):
        put(y, S.xylo(S.midi_hz(84 + [0, 4, 7, 12, 16, 19, 24, 19, 24][k]), .25), .04 + .05 * k, .3)
    return y


def hum():
    """Two horns that will not give way. A loop."""
    n = 4 * SR
    t = np.arange(n) / SR
    y = sum(g * np.sin(2 * np.pi * f * t + p * np.sin(2 * np.pi * 6 * t)) for f, g, p in ((110, .6, .5), (165, .4, .6), (220.25, .4, .8), (330.5, .25, 1.0), (661, .14, 1.4)))
    c = S.bandpass(rng.standard_normal(n), 2500, 7000)
    y = y * (1 + .3 * np.sin(2 * np.pi * 12 * t)) + .10 * c * (np.sin(2 * np.pi * 9 * t) > .4)
    return y


def tickle():
    t = T(1.0)
    y = np.zeros(len(t))
    for k in range(14):
        put(y, S.xylo(S.midi_hz(88 + (k * 5) % 9), .12), k * .065, .5)
    return y + .15 * hiss(1.0, 3000, 8000) * (np.sin(2 * np.pi * 15 * t) > 0) * np.exp(-t / .4)


def drag():
    """Wood over grass, that ought to have had wheels. A loop."""
    n = 3 * SR
    t = np.arange(n) / SR
    y = S.bandpass(rng.standard_normal(n), 120, 900) * (.7 + .3 * np.sin(2 * np.pi * 3 * t) * np.sin(2 * np.pi * 7 * t))
    x = y.copy()
    for at, f in ((.4, 190), (1.3, 230), (2.2, 170)):
        d = T(.35)
        wrap(x, gliss(f * (1 + .25 * np.sin(np.pi * d / .35)), tuple((h, 1 / h) for h in range(1, 7))) * np.sin(np.pi * d / .35), at, .25)
    return x


def hm():
    x = np.zeros(int(1.2 * SR))
    for k, (m, d) in enumerate(((55, .22), (54, .6))):
        put(x, S.bassoonish(S.midi_hz(m), d, k), .02 + .3 * k, .9)
    return x


ogg("duel", duel, -3)
ogg("haul", haul, -3)
ogg("sneak", sneak, -3)
ogg("drag", drag, -9)
for n_, fn_, db_ in (("zap", zap, -3), ("bat", bat, -2), ("small", small, -7), ("dome", dome, -1), ("ring", ring, -3), ("break", break_, -2), ("poof", poof, -3), ("hum", hum, -9), ("tickle", tickle, -6), ("hm", hm, -5)):
    wav(n_, fn_, db_)
