#!/usr/bin/env python3
"""Dragonshy (game/world/dragon_play.gd, dragonshy.gd): two tunes, his snore, his roar, his smoke, a mountain coming down. All synthesized.

usage: python3 tools/synth/dragon_sfx.py [name ...]   -> game/assets/audio/scenes/dragon/

climb  16 bars of 4/4 at 116, D minor: plucked, on the tips of the hooves, and something large asleep under it
rage   16 bars of 4/4 at 160, D minor: low brass in fifths, drums; closes on itself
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
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "dragon")
os.makedirs(OUT, exist_ok=True)
ONLY = sys.argv[1:]
rng = np.random.default_rng(17)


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
    t = T(d)
    f = S.midi_hz(m)
    env = np.minimum(1, t / .03) * np.minimum(1, (d - t) / .06)
    return S.lowpass(sum(np.sin(2 * np.pi * f * h * t) / h for h in range(1, 10)), 900 + 5 * f) * env


def growl(d, f0, f1, rough=27, wide=.5):
    """A throat as big as a barn: a low tone, broken up, through a mouth."""
    t = T(d)
    f = np.linspace(f0, f1, len(t)) * (1 + .03 * np.sin(2 * np.pi * 5.1 * t))
    x = gliss(f, tuple((h, 1 / h ** .8) for h in range(1, 14))) * (1 - wide + wide * np.sin(2 * np.pi * rough * t + 2 * np.sin(2 * np.pi * 3 * t)))
    return S.bandpass(x, 45, 900) + .5 * S.bandpass(x, 500, 1500)


def climb():
    b = 60 / 116
    x = np.zeros(int(64 * b * SR))
    line = [62, 65, 69, 65, 62, 65, 70, 69, 60, 64, 67, 64, 60, 64, 69, 67]
    for bar in range(16):
        shift = (0, 0, -2, 0)[bar // 4]
        for k in range(8):
            if bar % 4 == 3 and k > 4:
                continue
            wrap(x, S.pluck(S.midi_hz(line[(k + 8 * (bar % 2)) % 16] + shift), .5, .6, k + bar), (bar * 4 + k * .5) * b, .5)
        wrap(x, brass(38 + shift, 1.9 * b), bar * 4 * b, .12)
        if bar % 2:
            wrap(x, S.woodblock(700), (bar * 4 + 3.5) * b, .25)
        if bar >= 8:
            wrap(x, S.xylo(S.midi_hz((74, 77, 76, 73)[bar % 4] + shift), .5), (bar * 4 + 2) * b, .35)
    return round_(x, 1.1, .2)


def rage():
    b = 60 / 160
    x = np.zeros(int(64 * b * SR))
    roots = [38, 38, 41, 41, 36, 36, 38, 37, 38, 38, 43, 43, 41, 40, 38, 37]
    tune = [62, 0, 62, 65, 69, 0, 67, 65, 64, 0, 64, 67, 70, 69, 67, 64]
    for bar in range(16):
        for k in range(8):
            at = (bar * 4 + k * .5) * b
            if k in (0, 3, 6):
                wrap(x, brass(roots[bar], .42 * b * 1.6) + brass(roots[bar] + 7, .42 * b * 1.6), at, .30)
            wrap(x, S.shaker(.07, k), at, .10)
            if k in (0, 3, 4):
                wrap(x, thump(48, 80, .12), at, .8)
            if k in (2, 6):
                wrap(x, hiss(.14, 400, 5000) * np.exp(-T(.14) / .04), at, .35)
            n = tune[(k + 8 * (bar % 2)) % 16]
            if n and bar % 8 != 7:
                wrap(x, brass(n + (12 if bar >= 8 else 0), .5 * b), at, .20)
    return round_(x, .8, .14)


def snore():
    """In, and out. A loop: 1.9 s in, 2.3 s out (dragon_play.gd IN and OUT)."""
    n = int(4.2 * SR)
    x = np.zeros(n)
    t = T(1.8)
    put(x, growl(1.8, 66, 84, 19, .8) * np.sin(np.pi * t / 1.8) ** .6, .02, .7)
    put(x, S.bandpass(rng.standard_normal(len(t)), 300, 1400) * np.sin(np.pi * t / 1.8), .02, .10)
    t = T(2.2)
    put(x, S.bandpass(rng.standard_normal(len(t)), 90, 800) * np.minimum(1, t / .12) * np.exp(-t / 1.0), 1.9, .55)
    put(x, growl(2.2, 52, 40, 11, .6) * np.minimum(1, t / .1) * np.exp(-t / .9), 1.9, .4)
    return x


def roar():
    t = T(2.4)
    f = np.interp(t, [0, .25, 1.4, 2.4], [70, 150, 120, 48])
    x = gliss(f, tuple((h, 1 / h ** .6) for h in range(1, 18))) * (.6 + .4 * np.sin(2 * np.pi * 31 * t + 3 * np.sin(2 * np.pi * 4 * t)))
    x = S.bandpass(x, 60, 2600) + .5 * S.bandpass(rng.standard_normal(len(t)), 200, 3000)
    return S.reverb(x * np.minimum(1, t / .06) * np.minimum(1, (2.4 - t) / .9), 1.6, .3)


def growl_():
    t = T(1.1)
    return growl(1.1, 58, 74, 24, .7) * np.sin(np.pi * t / 1.1) ** .5


def breath():
    t = T(1.5)
    return S.bandpass(rng.standard_normal(len(t)), 80, 1300) * np.minimum(1, t / .1) * np.minimum(1, (1.5 - t) / .7) + .5 * growl(1.5, 50, 62, 33, .5) * np.sin(np.pi * t / 1.5)


def rocks():
    """The mountain coming down: a loop."""
    n = 4 * SR
    x = S.lowpass(rng.standard_normal(n), 140) * 3.0
    for k in range(34):
        wrap(x, thump(42 + rng.uniform(0, 40), 60, .09) * rng.uniform(.3, 1), rng.uniform(0, 3.9), .9)
    return x


def crack():
    x = np.zeros(int(.9 * SR))
    for k in range(7):
        put(x, hiss(.09, 700, 5000) * np.exp(-T(.09) / .012), .05 * k + rng.uniform(0, .02), 1 - .1 * k)
    put(x, thump(50, 60, .16), .05, .8)
    return x


def boom():
    x = np.zeros(int(1.4 * SR))
    put(x, thump(40, 110, .22), 0, 1.2)
    put(x, S.lowpass(rng.standard_normal(int(1.3 * SR)), 420) * np.exp(-T(1.3) / .32), .01, 1.4)
    return x


def flap():
    t = T(.7)
    return S.bandpass(rng.standard_normal(len(t)), 70, 700) * np.sin(np.pi * t / .7) ** 2


def whip():
    t = T(.45)
    return S.bandpass(rng.standard_normal(len(t)), 300, 2600) * np.sin(np.pi * t / .45) ** 3


def tear():
    x = np.zeros(int(1.0 * SR))
    put(x, gliss(np.linspace(900, 320, int(.25 * SR))) * np.exp(-T(.25) / .1), 0, .5)
    put(x, S.glock(S.midi_hz(76), .7), .2, .5)
    put(x, hiss(.35, 900, 5000) * np.exp(-T(.35) / .08), .2, .5)
    return x


def yip():
    """What is left of the roar."""
    t = T(.5)
    return gliss(np.interp(t, [0, .12, .5], [330, 520, 210]), ((1, 1), (2, .4), (3, .2))) * np.sin(np.pi * t / .5) ** .7


def squeak():
    """A rubber chicken."""
    t = T(.36)
    return gliss(np.interp(t, [0, .1, .2, .36], [700, 1350, 900, 1250]), ((1, 1), (2, .5), (3, .4), (4, .2))) * np.sin(np.pi * t / .36) ** .5


def beat(m):
    return S.xylo(S.midi_hz(m), .4) + .5 * S.woodblock(900, .1)[:0].sum()


ogg("climb", climb, -4)
ogg("rage", rage, -4)
ogg("snore", snore, -4)
ogg("rocks", rocks, -8)
for n_, fn_, db_ in (("roar", roar, -4), ("growl", growl_, -7), ("breath", breath, -6), ("crack", crack, -4), ("boom", boom, -3), ("flap", flap, -7), ("whip", whip, -7), ("tear", tear, -7), ("yip", yip, -7),
                     ("squeak", squeak, -9), ("hop", lambda: beat(74), -6), ("skip", lambda: beat(78), -6), ("jump", lambda: beat(81), -6)):
    wav(n_, fn_, db_)
