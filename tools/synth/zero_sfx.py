#!/usr/bin/env python3
"""The doll everypony wants (game/world/want_it.gd) and the see-saw (game/world/see_saw.gd): two tunes, a spell that
works, one that does not, a fight, and what it sounds like to hit a sun. All synthesized.

usage: python3 tools/synth/zero_sfx.py [name ...]   -> game/assets/audio/scenes/zero/

run    32 bars of 2/4 at 176, D minor, a galop: xylophone and bassoon chasing one another; closes on itself
tick   a loop of 6 s: a clock, a second clock that is a little ahead of it, and a nerve
saw    a loop of 16 bars of 3/4 at 132, F major: bassoon and pizzicato, half asleep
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
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "zero")
os.makedirs(OUT, exist_ok=True)
ONLY = sys.argv[1:]
rng = np.random.default_rng(29)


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
    """What rings over the end rings into the beginning."""
    y = S.reverb(np.concatenate([x, x]), room, wet)
    return y[len(x):2 * len(x)]


def wav(name, x, db):
    if ONLY and name not in ONLY:
        return
    x = S.peak_norm(x(), db)
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    print("ZERO_SFX", name, round(len(x) / SR, 2))


def ogg(name, make, db):
    if ONLY and name not in ONLY:
        return
    wav(name, make, db)
    p = os.path.join(OUT, name)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p + ".wav", "-c:a", "libvorbis", "-q:a", "5", p + ".ogg"], check=True)
    os.remove(p + ".wav")


def thump(f0=58, up=90, tau=.1):
    t = T(0.45)
    return np.sin(2 * np.pi * np.cumsum(f0 + up * np.exp(-t / 0.03)) / SR) * np.exp(-t / tau) + 0.4 * hiss(0.45, 100, 1500) * np.exp(-t / 0.03)


def toy(f0, f1, d, wob=.03):
    """A small mouth: three bands of a bright buzz."""
    t = T(d)
    u = t / d
    f = f0 + (f1 - f0) * u ** .7
    y = gliss(f * (1 + wob * np.sin(2 * np.pi * 7 * t)), tuple((h, 1 / h) for h in range(1, 12)))
    y = S.bandpass(y, 700, 1300) + .7 * S.bandpass(y, 2100, 3300)
    return y * np.clip(t / .015, 0, 1) * np.clip((d - t) / .06, 0, 1)


BEAT = 60 / 176


def run():
    bars = 32
    x = np.zeros(int(bars * 2 * BEAT * SR))
    ch = "D D A A D D G A D D A A B B A A F F C C F F D D G G D D E E A A".split()
    tri = {"D": (50, 57, 62, 65), "A": (45, 57, 61, 64), "G": (43, 58, 62, 67), "B": (46, 58, 62, 65), "F": (41, 57, 60, 65), "C": (48, 55, 60, 64), "E": (40, 56, 62, 65)}
    a = [74, 77, 81, 77, 86, 81, 77, 81, 73, 76, 81, 76, 85, 81, 76, 81, 74, 77, 81, 86, 89, 86, 81, 77, 79, 82, 86, 82, 81, 85, 88, 85,
         86, 0, 86, 85, 86, 81, 77, 74, 85, 0, 85, 83, 85, 81, 76, 73, 82, 86, 89, 86, 82, 86, 77, 82, 81, 80, 81, 82, 81, 79, 77, 76]
    b = [77, 81, 84, 81, 89, 84, 81, 84, 76, 79, 84, 79, 88, 84, 79, 84, 77, 81, 84, 89, 93, 89, 84, 81, 74, 77, 81, 86, 81, 77, 74, 0,
         79, 82, 86, 82, 91, 86, 82, 79, 81, 77, 74, 77, 81, 86, 89, 86, 80, 82, 83, 82, 80, 76, 74, 71, 73, 76, 81, 85, 88, 85, 81, 76]
    for i, m in enumerate(a + b):
        if m:
            wrap(x, S.xylo(S.midi_hz(m), .3), i * .5 * BEAT, .55)
            if i % 4 == 0:
                wrap(x, S.pluck(S.midi_hz(m - 12), .3, .7, i) * S.env_ad(int(.3 * SR), .001, .1), i * .5 * BEAT, .4)
    for k, c in enumerate(ch):
        t0 = tri[c]
        for j in (0, 1):
            wrap(x, S.bassoonish(S.midi_hz(t0[0] + (0 if j == 0 else 7 if t0[0] < 46 else -5)), BEAT * .8, k), (k * 2 + j) * BEAT, .5)
            for m in t0[1:]:
                wrap(x, S.pluck(S.midi_hz(m), .15, .6, m) * S.env_ad(int(.15 * SR), .001, .05), (k * 2 + j + .5) * BEAT, .24)
            wrap(x, S.highpass(rng.standard_normal(int(.05 * SR)), 5200) * np.exp(-T(.05) / .012), (k * 2 + j + .5) * BEAT, .15)
        wrap(x, thump(50, 60, .07), k * 2 * BEAT, .28)
        if k % 8 == 7:
            t = T(BEAT * 2)
            wrap(x, S.xylo(S.midi_hz(93), .3), k * 2 * BEAT, .2)
            wrap(x, gliss(300 + 1100 * (t / t[-1]) ** 1.5) * np.sin(np.pi * t / t[-1]), k * 2 * BEAT, .13)
    return round_(x, .4, .08)


def tick():
    x = np.zeros(6 * SR)
    t = np.arange(6 * SR) / SR
    for k in range(12):
        wrap(x, S.woodblock(1250 if k % 2 == 0 else 930, .06), k * .5, .7)
    for k in range(13):
        wrap(x, S.woodblock(1750, .04), k * 6 / 13, .22)
    for k, m in enumerate((86, 87, 86, 87, 86, 87, 86, 87, 86, 87, 86, 90)):
        y = S.pluck(S.midi_hz(m), .3, .5, k) * S.env_ad(int(.3 * SR), .001, .07)
        wrap(x, y, k * .5 + .25, .22)
    x += .05 * np.sin(2 * np.pi * 1174.7 * t) * (.5 + .5 * np.sin(2 * np.pi * t * 4))
    return round_(x, .5, .1)


def spell():
    x = np.zeros(int(2.2 * SR))
    t = T(1.4)
    put(x, gliss(260 + 900 * (t / 1.4) ** 2, ((1, 1), (2.01, .5), (3.02, .3))) * (t / 1.4) * np.clip((1.4 - t) / .1, 0, 1), 0, .5)
    for k, m in enumerate((74, 78, 81, 86, 90, 93, 98)):
        put(x, S.glock(S.midi_hz(m), 1.0), .15 + .13 * k, .35)
    # And then it is love.
    for k, m in enumerate((69, 74, 78, 81)):
        put(x, S.pluck(S.midi_hz(m), 1.0, .5, m), 1.2 + .03 * k, .7)
    return S.fade_tail(S.reverb(x, 1.2, .25)[:len(x)], .3)


def zap():
    x = np.zeros(int(2.0 * SR))
    t = T(.5)
    put(x, gliss(1900 * np.exp(-t / .16) + 120, ((1, 1), (2, .5), (3, .4), (5, .2))) * np.exp(-t / .2), 0, .8)
    put(x, hiss(1.4, 200, 6000) * np.exp(-T(1.4) / .3), .08, .9)
    put(x, thump(38, 120, .3), .08, 1.2)
    for k in range(9):
        put(x, S.glock(S.midi_hz(98 - 3 * k + 5 * (k % 2)), .7), .25 + .09 * k, .16)
    return S.fade_tail(S.reverb(x, 1.0, .2)[:len(x)], .3)


def wrong():
    x = np.zeros(int(2.3 * SR))
    t = T(.35)
    put(x, gliss(1500 * np.exp(-t / .2) + 200, ((1, 1), (2, .5), (3, .4))) * np.exp(-t / .15), 0, .6)
    t = T(1.3)
    u = t / 1.3
    put(x, gliss(70 + 130 * u ** 2 + 6 * np.sin(2 * np.pi * 9 * t), ((1, 1), (2, .6), (3, .4), (4, .2))) * np.clip(t / .05, 0, 1) * np.clip((1.3 - t) / .05, 0, 1), .2, .8)
    for k, m in enumerate((67, 66, 65)):
        put(x, S.bassoonish(S.midi_hz(m - 12), .22 if k < 2 else .6, k), 1.3 + .22 * k, .5)
    return S.fade_tail(x, .1)


def brawl():
    """Four seconds of it, and round again: hooves, thumps, a pan."""
    x = np.zeros(4 * SR)
    for k in range(34):
        a = 4 * rng.random()
        wrap(x, thump(rng.uniform(60, 130), 80, .05), a, rng.uniform(.2, .6))
    for k in range(9):
        wrap(x, S.woodblock(rng.uniform(300, 900), .1), 4 * rng.random(), rng.uniform(.15, .4))
    for k in range(7):
        f = rng.uniform(500, 900)
        wrap(x, toy(f, f * rng.uniform(.7, 1.6), rng.uniform(.1, .25)), 4 * rng.random(), rng.uniform(.12, .3))
    for k in range(3):
        wrap(x, S.modal(rng.uniform(420, 700), .5, (1, 2.7, 5.1), (1, .5, .3), (.2, .1, .06)), .5 + 1.3 * k, .22)
    t = np.arange(4 * SR) / SR
    x += .35 * S.bandpass(rng.standard_normal(4 * SR), 90, 700) * (.6 + .4 * np.sin(2 * np.pi * t * 2.5))
    return round_(x, .3, .06)


def want():
    x = np.zeros(int(.75 * SR))
    put(x, toy(620, 1050, .22), 0, .8)
    put(x, toy(1100, 760, .42, .05), .24, 1)
    return x


def dizzy():
    x = np.zeros(int(2.4 * SR))
    for k in range(7):
        t = T(.16)
        f = 2300 + 500 * np.sin(np.pi * t / .16) + 150 * (k % 3)
        put(x, gliss(f) * np.sin(np.pi * t / .16), .1 + .3 * k, .4 - .04 * k)
        put(x, gliss(f * 1.2) * np.sin(np.pi * t / .16), .22 + .3 * k, .2)
    return S.reverb(x, .5, .12)[:len(x)]


def heads():
    """All of them, at once: one swish, one click."""
    x = np.zeros(int(.9 * SR))
    t = T(.18)
    put(x, hiss(.18, 600, 4000) * np.sin(np.pi * t / .18) ** 2, 0, .5)
    put(x, S.woodblock(520, .1), .16, .8)
    put(x, S.woodblock(260, .2), .165, .7)
    return S.reverb(x, .8, .25)[:len(x)]


def creak():
    d = .9
    t = T(d)
    p = np.cumsum(30 + 26 * np.sin(np.pi * t / d)) / SR
    y = np.where(np.diff(np.floor(p), prepend=0) > 0, 1.0, 0.0)
    y = np.convolve(y, S.modal(410, .08, (1, 2.3, 3.7), (1, .6, .4), (.015, .01, .008)))[:len(t)]
    return y * np.sin(np.pi * t / d) ** .5


def splat():
    x = np.zeros(int(1.1 * SR))
    put(x, thump(70, 160, .09), 0, 1)
    put(x, hiss(.25, 200, 2600) * np.exp(-T(.25) / .05), 0, .6)
    t = T(.5)
    put(x, gliss(200 + 60 * np.sin(2 * np.pi * 11 * t) * np.exp(-t / .2), ((1, 1), (2, .4))) * np.exp(-t / .16), .12, .4)
    return x


def launch():
    x = np.zeros(int(1.9 * SR))
    put(x, thump(60, 120, .12), 0, 1)
    t = T(.7)
    put(x, gliss(150 + 380 * (t / .7) ** .5 + 60 * np.sin(2 * np.pi * 17 * t) * np.exp(-t / .2), ((1, 1), (2, .5), (3, .3))) * np.exp(-t / .22), .03, .7)
    t = T(1.6)
    put(x, S.slide_whistle(1.5, 520, 2300), .12, .5)
    put(x, hiss(1.6, 500, 5000) * np.sin(np.pi * np.clip(t / 1.6, 0, 1)) ** 2, .1, .25)
    return x


def sun():
    """A filly at sixty miles an hour and a tin sun two meters across."""
    x = np.zeros(int(3.4 * SR))
    put(x, thump(46, 150, .2), 0, 1.2)
    put(x, S.modal(98, 3.2, (1, 1.51, 2.32, 3.1, 4.4, 5.9), (1, .8, .7, .5, .35, .25), (1.3, 1.0, .7, .5, .3, .2)), 0, .9)
    t = T(2.6)
    put(x, S.modal(97.2, 2.6, (1, 1.5, 2.3), (1, .6, .4), (1.2, .9, .6)) * (1 + .9 * np.sin(2 * np.pi * 9 * t * np.exp(-t / 3))), .02, .4)
    for k, a in enumerate((.9, 1.3, 1.62, 1.86, 2.02, 2.13)):
        put(x, S.modal(1500 - 60 * k, .2, (1, 2.4), (1, .5), (.05, .03)), a, .3 - .03 * k)
    return S.fade_tail(S.reverb(x, 1.0, .15)[:len(x)], .4)


def inside():
    """What is behind it: a room with a wheel turning in it."""
    d = 5.0
    t = T(d)
    x = sum(g * np.sin(2 * np.pi * f * t + f) for f, g in ((55, 1), (55.6, .7), (110.4, .3), (164, .12)))
    x *= np.clip(t / .5, 0, 1) * np.clip((d - t) / .5, 0, 1)
    for k in range(9):
        put(x, S.lowpass(S.modal(300, .4, (1, 2.2, 3.9), (1, .5, .3), (.1, .06, .04)), 1200), .3 + .52 * k, .5)
    return S.reverb(x, 1.6, .3)[:len(x)]


def plaster():
    x = np.zeros(int(1.2 * SR))
    t = T(.32)
    put(x, hiss(.32, 900, 7000) * (.4 + .6 * t / .32), 0, .6)
    for a in (.5, .72):
        put(x, S.lowpass(thump(110, 60, .05), 900), a, .9)
    return x


def saw():
    b3 = 60 / 132
    bars = 16
    x = np.zeros(int(bars * 3 * b3 * SR))
    ch = "F F C C F F C F B B F F G G C C".split()
    tri = {"F": (41, 57, 60), "C": (48, 55, 58), "B": (46, 58, 62), "G": (43, 59, 62)}
    tune = [(0, 65, 2), (2, 69, 1), (3, 72, 2), (5, 69, 1), (6, 67, 2), (8, 70, 1), (9, 64, 3), (12, 65, 2), (14, 69, 1), (15, 72, 2), (17, 77, 1), (18, 76, 1), (19, 72, 1), (20, 67, 1), (21, 65, 3),
            (24, 74, 2), (26, 70, 1), (27, 74, 1), (28, 77, 1), (29, 74, 1), (30, 72, 2), (32, 69, 1), (33, 65, 3), (36, 71, 2), (38, 67, 1), (39, 71, 1), (40, 74, 1), (41, 77, 1), (42, 76, 2), (44, 74, 1), (45, 70, 3)]
    for at, m, n in tune:
        wrap(x, S.bassoonish(S.midi_hz(m - 12), n * b3 * .95, m), at * b3, .6)
    for k, c in enumerate(ch):
        for j, m in enumerate(tri[c]):
            wrap(x, S.pluck(S.midi_hz(m), .5, .45, m + j) * S.env_ad(int(.5 * SR), .002, .16), (k * 3 + j) * b3, .7 if j == 0 else .4)
    return round_(x, .5, .1)


ogg("run", run, -6)
ogg("tick", tick, -9)
ogg("brawl", brawl, -9)
ogg("saw", saw, -8)
for name, db in dict(spell=-6, zap=-4, wrong=-6, want=-9, dizzy=-13, heads=-6, creak=-10, splat=-5, launch=-5, sun=-3, inside=-9, plaster=-8).items():
    wav(name, globals()[name], db)
