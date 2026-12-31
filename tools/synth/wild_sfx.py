#!/usr/bin/env python3
"""The hydra, the organ, the geode and the turtles (game/world/everfree_hydra.gd, everfree_organ.gd, caves_roll.gd,
beach_turtles.gd): their sounds, all synthesized. The tunes on the organ are ours.

usage: python3 tools/synth/wild_sfx.py  -> game/assets/audio/scenes/wild/*.wav

croak_1..3, blub, boing      frogs; a bubble of mud bursting; one big enough to throw you
snore, roar, squeak          four necks asleep; three heads awake; the small one, late
hiss, sneeze                 one on its way down; it has a cold
organ_dread, organ_stab      what comes up through the castle's floor; one chord of it, for a fright
organ_glad, organ_alone      the same tune with somepony at the keys; and with nopony
key_1..5                     one key, five notes
roll (loop), thud, split     a round rock coming after you; it lands; it is a geode
peep_1..3, tap               turtles; the inside of an egg
"""
import os
import sys

import numpy as np
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import scene_synth as S  # noqa: E402

SR = S.SR
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "wild")
rng = np.random.default_rng(1230)


def noise(n):
    return rng.standard_normal(int(n))


def unit(x):
    return x / (np.max(np.abs(x)) + 1e-9)


def sweep(f):
    return 2 * np.pi * np.cumsum(f) / SR


def saw(ph, k=14):
    return sum(np.sin(ph * i) / i for i in range(1, k + 1))


def croak(i):
    x = np.zeros(int(.7 * SR))
    for at, f, g in ((0, 150, .7), (.19, 205, 1)):
        n = int(.20 * SR)
        t = np.arange(n) / SR
        f0 = f * (1 + .15 * i) * (1 + .5 * t / .2)
        y = saw(sweep(f0), 10) * (.5 + .5 * np.sign(np.sin(2 * np.pi * (46 + 9 * i) * t))) * np.sin(np.pi * t / .2) ** .6
        S.place(x, unit(S.bandpass(y, 300, 2300)), at, g)
    return S.reverb(x, .7, .2), -6


def blub():
    n = int(.5 * SR)
    t = np.arange(n) / SR
    y = np.sin(sweep(120 + 420 * (t / .16).clip(0, 1) ** 2)) * np.sin(np.pi * (t / .18).clip(0, 1))
    return S.reverb(y + .25 * unit(S.lowpass(noise(n), 900)) * np.exp(-np.abs(t - .17) / .03), .5, .22), -7


def boing():
    n = int(1.1 * SR)
    t = np.arange(n) / SR
    f = 95 + 210 * (t / .5).clip(0, 1) + 22 * np.sin(2 * np.pi * 13 * t) * np.exp(-t / .5)
    y = (np.sin(sweep(f)) + .4 * np.sin(2 * sweep(f))) * np.exp(-t / .45) * (t / .01).clip(0, 1)
    return S.reverb(y, 1.0, .25), -4


def snore():
    n = int(2.6 * SR)
    t = np.arange(n) / SR
    e = np.sin(np.pi * (t / 1.3).clip(0, 1)) ** 1.5
    y = unit(S.bandpass(noise(n), 60, 420)) * (.45 + .55 * np.sin(2 * np.pi * 17 * t) ** 2) * e
    w = np.sin(sweep(260 - 90 * ((t - 1.4) / 1.0).clip(0, 1))) * np.sin(np.pi * ((t - 1.4) / 1.0).clip(0, 1)) * .25
    return S.reverb(y + w, 1.6, .3), -7


def roar():
    n = int(2.6 * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for k, (f, at) in enumerate(((74, 0), (92, .05), (110, .11))):
        s = (t - at).clip(0, None)
        g = f * (1 + .35 * np.sin(np.pi * (s / 1.9).clip(0, 1))) * (1 + .04 * S.lowpass(noise(n), 30) * 20)
        y = np.tanh(2.2 * saw(sweep(g), 12) * (.6 + .4 * np.sin(2 * np.pi * (31 + 4 * k) * t)))
        out += y * (s / .12).clip(0, 1) * ((2.2 - s) / .7).clip(0, 1)
    out = S.bandpass(out, 70, 1700) + .5 * unit(S.bandpass(noise(n), 300, 2600)) * np.sin(np.pi * (t / 2.2).clip(0, 1))
    return S.reverb(np.tanh(1.4 * unit(out)), 2.4, .32), -2


def squeak():
    n = int(.62 * SR)
    t = np.arange(n) / SR
    f = 520 + 380 * np.sin(np.pi * (t / .5).clip(0, 1)) + 30 * np.sin(2 * np.pi * 26 * t)
    y = np.tanh(1.4 * saw(sweep(f), 5)) * np.sin(np.pi * (t / .5).clip(0, 1)) ** .6
    return S.reverb(S.bandpass(y, 400, 5000), .9, .25), -6


def hiss():
    n = int(.9 * SR)
    t = np.arange(n) / SR
    y = unit(S.bandpass(noise(n), 1400, 6200)) * np.sin(np.pi * (t / .85).clip(0, 1)) ** 1.3 + .5 * np.sin(sweep(150 + 160 * t)) * np.sin(np.pi * (t / .85).clip(0, 1))
    return S.reverb(y, .8, .2), -8


def sneeze():
    n = int(1.9 * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for at in (.0, .30, .62):
        s = (t - at).clip(0, None)
        y += np.sin(sweep(170 + 130 * (s / .25).clip(0, 1))) * np.sin(np.pi * (s / .25).clip(0, 1)) * .5
    s = (t - 1.0).clip(0, None)
    y += (t > 1.0) * (unit(S.bandpass(noise(n), 200, 4200)) * 1.5 + np.sin(sweep(240 * np.exp(-s / .2) + 50))) * np.exp(-s / .18)
    return S.reverb(np.tanh(1.5 * y), 1.6, .3), -2


# --- the organ --------------------------------------------------------------------------------------------------

def pipe(f, secs, bright=1.0):
    n = int((secs + .12) * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for m, g in ((.5, .55), (1, 1), (2, .7 * bright), (3, .28 * bright), (4, .42 * bright), (6, .16 * bright), (8, .20 * bright)):
        if f * m < 9000:
            y += g * np.sin(2 * np.pi * f * m * t * (1 + .0006 * (m % 3)) + m) * (1 + .03 * np.sin(2 * np.pi * 5.6 * t))
    chiff = unit(S.bandpass(noise(n), f, min(f * 6, 9000))) * np.exp(-t / .03) * .35
    return (y / 3 + chiff) * (t / .025).clip(0, 1) * ((secs + .12 - t) / .12).clip(0, 1)


def song(parts, sec, bright=1.0, wet=.35, room=3.0):
    x = np.zeros(int(sec * SR))
    for at, dur, notes, g in parts:
        for m in notes:
            S.place(x, pipe(S.midi_hz(m), dur, bright), at, g / len(notes) ** .5)
    return S.reverb(x, room, wet)


def organ_dread():
    # A loop of 16 s: a chord held, a run that goes down the stairs, the next chord a step nearer.
    p = []
    for k, (root, third) in enumerate(((38, 41), (37, 40), (36, 39), (33, 37))):
        a = 4.0 * k
        p.append((a, 2.6, [root, root + 12, root + 19, third + 24], .9))
        for i, m in enumerate((74, 73, 74, 69, 65, 64, 65, 62)):
            p.append((a + 2.0 + .22 * i, .22, [m - k, m - k + 12], .55))
    x = song(p, 16.0, 1.2, .3, 2.0)
    return x, -7


def organ_stab():
    return song([(0, 1.5, [38, 45, 50, 53, 56, 62, 65, 68], 1.6)], 3.4, 1.4, .4), -2


TUNE = [(67, 1), (71, 1), (74, 1), (76, 1.5), (74, .5), (71, 1), (72, 1), (69, 1), (66, 1), (67, 2), (62, 1),
        (67, 1), (71, 1), (74, 1), (79, 1.5), (78, .5), (76, 1), (74, 1), (72, 1), (69, 1), (67, 3)]
BASS = [(43, [59, 62]), (43, [59, 62]), (45, [60, 66]), (43, [59, 62]), (43, [59, 62]), (48, [60, 64]), (38, [60, 66]), (43, [59, 62])]


def organ_glad():
    b = .30
    p, at = [], 0
    for m, d in TUNE:
        p.append((at * b, d * b * .8, [m, m + 12], .75))
        at += d
    for k, (r, c) in enumerate(BASS):
        p.append((k * 3 * b, .22, [r, r + 12], .7))
        for j in (1, 2):
            p.append(((k * 3 + j) * b, .16, c, .5))
    return song(p, 24 * b, 1.1, .16, 1.0), -6


def organ_alone():
    # The same tune, and nopony: slow, high up, no left hoof, and it stops one note before the end.
    b = .74
    p, at = [], 0
    for m, d in TUNE[:-1]:
        p.append((at * b, d * b * .92, [m + 12], .5))
        at += d
    return song(p, 19.0, .35, .5, 3.6), -11


def key(i):
    return song([(0, .5, [[62, 65, 69, 74, 77][i], [50, 53, 57, 62, 65][i]], .8)], 1.8, 1.0, .35, 1.8), -7


# --- the geode, the turtles -----------------------------------------------------------------------------------------

def roll():
    n = int(3.0 * SR)
    f = np.fft.rfftfreq(n, 1 / SR)
    sp = np.fft.rfft(noise(n)) * np.exp(-((np.log2(np.maximum(f, 1)) - np.log2(70)) / 1.1) ** 2)
    low = unit(np.fft.irfft(sp, n))
    t = np.arange(n) / SR
    bump = np.maximum(0, np.sin(2 * np.pi * (4 / 3) * t)) ** 8 + .6 * np.maximum(0, np.sin(2 * np.pi * (8 / 3) * t + 1.3)) ** 12
    sp2 = np.fft.rfft(noise(n)) * np.exp(-((np.log2(np.maximum(f, 1)) - np.log2(420)) / .9) ** 2)
    grit = unit(np.fft.irfft(sp2, n))
    return np.tanh(1.6 * low * (.7 + .6 * bump) + .35 * grit * (.4 + bump)), -5


def thud():
    n = int(1.5 * SR)
    t = np.arange(n) / SR
    y = np.sin(sweep(44 + 70 * np.exp(-t / .06))) * np.exp(-t / .28) + .5 * unit(S.lowpass(noise(n), 700)) * np.exp(-t / .12)
    return S.reverb(np.tanh(1.6 * y), 1.5, .25), -2


def split():
    n = int(2.4 * SR)
    x = np.zeros(n)
    k = int(.4 * SR)
    t = np.arange(k) / SR
    S.place(x, unit(S.bandpass(noise(k), 200, 5200)) * np.exp(-t / .05), 0, 1)
    for i, m in enumerate((74, 81, 86, 90, 93, 98)):
        S.place(x, S.glock(S.midi_hz(m), 1.2), .10 + .07 * i, .35)
    return S.reverb(x, 1.8, .3), -4


def peep(i):
    n = int(.24 * SR)
    t = np.arange(n) / SR
    f = (1500 + 260 * i) * (1 + .25 * np.sin(np.pi * t / .2))
    return S.reverb(np.sin(sweep(f)) * np.sin(np.pi * (t / .2).clip(0, 1)) ** 1.2, .4, .15), -11


def tap():
    x = np.zeros(int(.6 * SR))
    for at, f in ((0, 1300), (.12, 1450), (.30, 1250)):
        S.place(x, S.woodblock(f, .08), at, 1)
    return S.reverb(x, .4, .12), -10


def write_out(name, x, db):
    os.makedirs(OUT, exist_ok=True)
    x = S.peak_norm(np.asarray(x, float), db)
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    print("%-12s %5.2f s  rms %.1f dB" % (name, len(x) / SR, 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)))


for i in range(3):
    write_out("croak_%d" % (i + 1), *croak(i))
    write_out("peep_%d" % (i + 1), *peep(i))
for i in range(5):
    write_out("key_%d" % (i + 1), *key(i))
for f in (blub, boing, snore, roar, squeak, hiss, sneeze, organ_dread, organ_stab, organ_glad, organ_alone, roll, thud, split, tap):
    write_out(f.__name__, *f())
