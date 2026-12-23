#!/usr/bin/env python3
"""The beach (game/world/beach_tide.gd, beach_story.gd): its sounds, all synthesized.

usage: python3 tools/synth/beach_sfx.py  -> game/assets/audio/scenes/beach/*.wav

surf      24 s loop: three swells of different length, each a rush up the sand and a long hiss back
lap       8 s loop: small water talking at your hooves
roar      6 s loop: all of it, coming
bell      the buoy's bell; gull_1..3  gulls
splash, ride, shake    she is taken off her hooves, carried in, and shakes herself dry
dig_1..3, pull, tag    wet sand, what was in it, a card on a string
scuttle, snip          a crab going, a crab's opinion
pat_1..3, slump        sand patted firm; sand giving way
coin, sluice           the toll box, and the board going up into the stone
write                  a stick in wet sand
gulp, burst            the pipe swallows; the pipe gives it all back
"""
import os
import sys

import numpy as np
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import scene_synth as S  # noqa: E402

SR = S.SR
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "beach")
rng = np.random.default_rng(77)


def noise(n):
    return rng.standard_normal(int(n))


def unit(x):
    return x / (np.max(np.abs(x)) + 1e-9)


def mix(sec, parts):
    x = np.zeros(int(sec * SR))
    for at, y, g in parts:
        S.place(x, y, at, g)
    return x


def ring(n, lo, hi):
    """Noise that joins its own end, between two pitches."""
    f = np.fft.rfftfreq(n, 1 / SR)
    sp = np.fft.rfft(noise(n)) * np.exp(-((np.log2(np.maximum(f, 1)) - np.log2((lo * hi) ** .5)) / (np.log2(hi / lo) / 2)) ** 2)
    return unit(np.fft.irfft(sp, n))


def hump(n, at, rise, fall):
    """A swell on a loop: seconds up, seconds away."""
    t = (np.arange(n) / SR - at) % (n / SR)
    e = np.where(t < rise, np.sin(np.pi / 2 * t / rise) ** 2, np.exp(-(t - rise) / fall))
    return e


def surf():
    n = 24 * SR
    low, mid, hiss = ring(n, 60, 240), ring(n, 260, 1300), ring(n, 2200, 8500)
    x = .22 * low + .05 * mid + .03 * hiss
    for at, g in ((1.0, 1.0), (8.6, .75), (15.4, .9)):
        x += g * (.55 * low * hump(n, at, 2.2, 1.3) + .5 * mid * hump(n, at + .7, 1.5, 1.1) + .34 * hiss * hump(n, at + 1.7, .9, 1.9))
    return x, -7


def lap():
    n = 8 * SR
    x = .10 * ring(n, 500, 2400)
    r = np.random.default_rng(4)
    for at in np.sort(r.uniform(0, 7.6, 26)):
        k = int(r.uniform(.08, .2) * SR)
        t = np.arange(k) / SR
        f = r.uniform(300, 800)
        b = np.sin(2 * np.pi * (f + r.uniform(400, 1400) * t) * t) * np.sin(np.pi * np.arange(k) / k) ** 2
        np.add.at(x, (int(at * SR) + np.arange(k)) % n, b * r.uniform(.05, .22))
    return x, -13


def roar():
    n = 6 * SR
    t = np.arange(n) / n
    x = ring(n, 35, 130) * (.8 + .2 * np.sin(2 * np.pi * 5 * t)) + .55 * ring(n, 180, 900) + .3 * ring(n, 1800, 7000) * (.7 + .3 * np.sin(2 * np.pi * 3 * t + 1))
    return np.tanh(1.4 * unit(x)), -4


def bell():
    x = S.modal(392, 3.4, [.5, 1, 1.19, 1.5, 2.0, 2.74, 3.76], [.5, 1, .55, .3, .5, .25, .12], [1.5, 1.1, .9, .6, .5, .25, .12], noise_click=.05)
    return S.reverb(S.fade_tail(x, .8), 2.0, .25), -5


def gull(i):
    parts, t = [], 0.0
    for k in range([3, 2, 5][i]):
        d = [.34, .5, .17][i] * (1 - .05 * k)
        n = int(d * SR)
        u = np.arange(n) / n
        f = [1150, 980, 1300][i] * (1 + .35 * np.sin(np.pi * u ** .6)) * (1 - .22 * u)
        ph = 2 * np.pi * np.cumsum(f) / SR
        y = (np.sin(ph) + .5 * np.sin(2 * ph) + .28 * np.sin(3 * ph)) * (1 + .3 * np.sin(2 * np.pi * 62 * u * d)) * np.sin(np.pi * u) ** .7
        parts.append((t, y, .9 - .12 * k))
        t += d * 1.25
    return S.reverb(S.lowpass(mix(t + .5, parts), 4800), 2.2, .3), -13


def splash():
    n = int(1.3 * SR)
    t = np.arange(n) / SR
    x = unit(S.bandpass(noise(n), 300, 5200)) * np.clip(t / .015, 0, 1) * np.exp(-t / .22) + .7 * np.sin(2 * np.pi * (90 + 90 * np.exp(-t / .05)) * t) * np.exp(-t / .12)
    for at in (.18, .3, .42, .6):
        k = int(.12 * SR)
        s = np.arange(k) / SR
        S.place(x, np.sin(2 * np.pi * (500 + 2600 * s) * s) * np.exp(-s / .035), at, .25)
    return S.reverb(x, 1.0, .15), -3


def ride():
    n = int(3.4 * SR)
    t = np.arange(n) / SR
    e = np.clip(t / .5, 0, 1) * np.clip((3.4 - t) / 1.6, 0, 1)
    return (unit(S.bandpass(noise(n), 160, 1100)) + .5 * unit(S.bandpass(noise(n), 1800, 6500)) * (.6 + .4 * np.sin(2 * np.pi * 2.1 * t))) * e, -7


def shake():
    parts = []
    for k in range(9):
        n = int(.07 * SR)
        parts.append((.05 * k + .02, unit(S.bandpass(noise(n), 1400, 7000)) * np.sin(np.pi * np.arange(n) / n), .5 + .4 * (k % 2)))
    return S.reverb(mix(.8, parts), .7, .12), -10


def dig(i):
    n = int(.3 * SR)
    u = np.arange(n) / n
    x = unit(S.bandpass(noise(n), 350 + 60 * i, 2100)) * np.sin(np.pi * u ** .6) ** 1.6 * (1 + .4 * np.sign(np.sin(2 * np.pi * (34 + 5 * i) * u)))
    return S.fade_tail(x, .05), -8


def pull():
    n = int(.5 * SR)
    t = np.arange(n) / SR
    suck = unit(S.bandpass(noise(n), 200, 900)) * np.clip(t / .2, 0, 1) * (t < .24)
    k = int(.09 * SR)
    s = np.arange(k) / SR
    pop = np.sin(2 * np.pi * (260 + 3600 * s) * s) * np.exp(-s / .025)
    return S.reverb(mix(.8, [(0, suck, .4), (.23, pop, 1.0)]), .6, .12), -5


def tag():
    return S.reverb(mix(.7, [(0, S.woodblock(1500, .1), .5), (.05, S.glock(S.midi_hz(88), .5), .3), (.13, S.woodblock(1250, .1), .3)]), .9, .2), -10


def scuttle():
    r = np.random.default_rng(3)
    return mix(.6, [(at, S.woodblock(r.uniform(1300, 2100), .05), r.uniform(.4, 1)) for at in np.arange(0, .52, .037)]), -13


def snip():
    return mix(.3, [(0, S.woodblock(1900, .06), 1), (.09, S.woodblock(2300, .06), .8)]), -9


def pat(i):
    n = int(.22 * SR)
    t = np.arange(n) / SR
    return np.sin(2 * np.pi * (95 + 12 * i) * t) * np.exp(-t / .045) + .5 * unit(S.lowpass(noise(n), 1500)) * np.exp(-t / .03), -5


def slump():
    n = int(1.1 * SR)
    t = np.arange(n) / SR
    return unit(S.bandpass(noise(n), 140, 1700)) * np.clip(t / .15, 0, 1) * np.exp(-t / .3), -7


def coin():
    parts = [(.0, S.glock(S.midi_hz(93), .4), .7), (.16, S.woodblock(700, .1), .8), (.24, S.glock(S.midi_hz(88), .4), .4), (.33, S.woodblock(520, .1), .6), (.42, S.woodblock(420, .12), .5)]
    return S.reverb(mix(1.0, parts), .8, .15), -6


def sluice():
    n = int(2.6 * SR)
    t = np.arange(n) / SR
    creak = np.zeros(n)
    ph = 0.0
    r = np.random.default_rng(8)
    at = .1
    while at < 2.2:
        S.place(creak, S.woodblock(r.uniform(210, 330), .09), at, r.uniform(.5, 1))
        at += r.uniform(.045, .10)
    pour = unit(S.bandpass(noise(n), 300, 3000)) * np.clip((t - .3) / .8, 0, 1) * np.clip((2.6 - t) / .8, 0, 1)
    return S.reverb(creak + .45 * pour + mix(2.6, [(2.25, S.woodblock(150, .3), 1.6)]), 1.3, .22), -4


def write():
    n = int(.5 * SR)
    u = np.arange(n) / n
    return unit(S.bandpass(noise(n), 900, 3800)) * (np.sin(np.pi * u) ** .5) * (.55 + .45 * np.sin(2 * np.pi * 5 * u)), -16


def gulp():
    n = int(2.4 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for at, f in ((.0, 190), (.45, 150), (.8, 120), (1.3, 80)):
        k = int(.5 * SR)
        s = np.arange(k) / SR
        S.place(x, np.sin(2 * np.pi * (f + 160 * s) * s) * np.sin(np.pi * np.arange(k) / k) ** 1.4, at, 1)
    return S.reverb(x + .12 * unit(S.lowpass(noise(n), 500)) * np.exp(-t / .7), 2.4, .4), -4


def burst():
    n = int(3.2 * SR)
    t = np.arange(n) / SR
    x = 1.2 * np.sin(2 * np.pi * (38 + 60 * np.exp(-t / .12)) * t) * np.exp(-t / .7) + unit(S.bandpass(noise(n), 90, 2400)) * np.clip(t / .03, 0, 1) * np.exp(-t / 1.0)
    return S.reverb(np.tanh(1.5 * x), 2.6, .3), -2


def write_out(name, x, db):
    os.makedirs(OUT, exist_ok=True)
    x = S.peak_norm(np.asarray(x, float), db)
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    print("%-10s %5.2f s  rms %.1f dB" % (name, len(x) / SR, 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)))


for i in range(3):
    write_out("gull_%d" % (i + 1), *gull(i))
    write_out("dig_%d" % (i + 1), *dig(i))
    write_out("pat_%d" % (i + 1), *pat(i))
for f in (surf, lap, roar, bell, splash, ride, shake, pull, tag, scuttle, snip, slump, coin, sluice, write, gulp, burst):
    write_out(f.__name__, *f())
