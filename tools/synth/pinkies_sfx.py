#!/usr/bin/env python3
"""Too many Pinkies (game/world/pinkie_day.gd): springs, horns, what falls over, a wall that dries, and two tunes.
All synthesized.

usage: python3 tools/synth/pinkies_sfx.py [name ...]   -> game/assets/audio/scenes/pinkies/

romp   24 bars of 2/4 at 152, G major: a chase for a tack piano, a tuba and a slide whistle; closes on itself
clock  a loop of 8 s: a clock, a held breath, two notes that will not make up their minds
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
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "pinkies")
os.makedirs(OUT, exist_ok=True)
ONLY = sys.argv[1:]
rng = np.random.default_rng(18)


def T(d):
    return np.arange(int(d * SR)) / SR


def gliss(f, parts=((1, 1.0),)):
    """`f` a curve in Hz."""
    ph = 2 * np.pi * np.cumsum(f) / SR
    return sum(g * np.sin(h * ph) for h, g in parts)


def hiss(d, lo, hi):
    return S.bandpass(rng.standard_normal(int(d * SR)), lo, hi)


def put(x, y, at, g=1.0):
    a = int(at * SR)
    n = min(len(y), len(x) - a)
    if n > 0:
        x[a:a + n] += g * y[:n]


def wav(name, make, db):
    if ONLY and name not in ONLY:
        return
    x = S.peak_norm(make(), db)
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    print("PINKIES_SFX", name, round(len(x) / SR, 2))


def ogg(name, make, db):
    if ONLY and name not in ONLY:
        return
    wav(name, make, db)
    p = os.path.join(OUT, name)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p + ".wav", "-c:a", "libvorbis", "-q:a", "5", p + ".ogg"], check=True)
    os.remove(p + ".wav")


def boing():
    t = T(0.42)
    f = 190 + 330 * (t / 0.42) ** 0.6 + 46 * np.sin(2 * np.pi * 21 * t) * np.exp(-t / 0.16)
    return gliss(f, ((1, 1), (2, 0.5), (3, 0.28), (5, 0.1))) * np.exp(-t / 0.13) * np.clip(t / 0.003, 0, 1)


def honk():
    x = np.zeros(int(0.75 * SR))
    for at, d, a in ((0.0, 0.16, 300), (0.2, 0.42, 392)):
        t = T(d)
        f = a * (1 + 0.05 * np.exp(-t / 0.02)) - 40 * np.clip((t - d + 0.08) / 0.08, 0, 1)
        y = gliss(f, tuple((h, 1.0 / h ** 0.45) for h in range(1, 14)))
        y = S.bandpass(y, 350, 4200) * np.clip(t / 0.01, 0, 1) * np.clip((d - t) / 0.03, 0, 1)
        put(x, y, at)
    return x


def thump():
    t = T(0.4)
    return np.sin(2 * np.pi * np.cumsum(58 + 90 * np.exp(-t / 0.03)) / SR) * np.exp(-t / 0.1) + 0.4 * hiss(0.4, 100, 1500) * np.exp(-t / 0.03)


def crash():
    x = np.zeros(int(1.7 * SR))
    put(x, thump(), 0.0, 1.0)
    for k in range(16):
        at = 0.02 + 0.6 * rng.random() ** 1.6
        put(x, S.woodblock(rng.uniform(280, 1100), rng.uniform(0.04, 0.12)), at, rng.uniform(0.3, 0.8))
    for k in range(18):
        at = 0.35 + 0.9 * rng.random()
        t = T(0.09)
        put(x, np.sin(2 * np.pi * np.cumsum(rng.uniform(160, 300) + 200 * np.exp(-t / 0.01)) / SR) * np.exp(-t / 0.025), at, rng.uniform(0.15, 0.4))
    put(x, hiss(0.8, 300, 3500) * np.exp(-T(0.8) / 0.18), 0.0, 0.25)
    return S.fade_tail(x, 0.2)


def bonk():
    t = T(0.3)
    y = gliss(240 + 260 * np.exp(-t / 0.035), ((1, 1), (2.76, 0.4), (5.4, 0.14))) * np.exp(-t / 0.06)
    put(y, S.woodblock(820, 0.05), 0.0, 0.7)
    return y


def clang():
    t = T(1.6)
    y = sum(g * np.sin(2 * np.pi * f * t + f) * np.exp(-t / d) for f, g, d in ((172, 1, 0.7), (311, 0.7, 0.5), (467, 0.5, 0.4), (742, 0.35, 0.25), (1130, 0.25, 0.14)))
    put(y, hiss(0.05, 400, 5000) * np.exp(-T(0.05) / 0.01), 0, 0.5)
    return S.fade_tail(y, 0.4)


def gulp():
    x = np.zeros(int(0.5 * SR))
    t = T(0.16)
    put(x, gliss(420 - 260 * t / 0.16, ((1, 1), (2, 0.3))) * np.sin(np.pi * t / 0.16), 0.0)
    t = T(0.2)
    put(x, gliss(150 + 560 * (t / 0.2) ** 2, ((1, 1), (2, 0.3))) * np.sin(np.pi * t / 0.2) ** 0.7, 0.17)
    return x


def pins():
    x = np.zeros(int(1.1 * SR))
    put(x, thump(), 0.0, 0.7)
    for k in range(14):
        put(x, S.woodblock(rng.uniform(600, 1500), rng.uniform(0.05, 0.1)), 0.02 + 0.32 * rng.random() ** 1.5, rng.uniform(0.4, 0.9))
    for k in range(5):
        put(x, boing(), 0.18 + 0.1 * k, 0.28)
    return S.fade_tail(x, 0.2)


def cart():
    d = 3.4
    t = T(d)
    x = hiss(d, 60, 420) * (0.6 + 0.4 * np.sin(2 * np.pi * 7 * t)) * 0.8
    for k in range(34):
        put(x, S.woodblock(rng.uniform(240, 520), 0.06), 0.02 + 0.1 * k + 0.02 * rng.random(), rng.uniform(0.2, 0.7))
    for k in range(9):
        q = T(0.16)
        put(x, gliss(1250 + 260 * np.sin(np.pi * q / 0.16)) * np.sin(np.pi * q / 0.16), 0.2 + 0.36 * k, 0.12)
    return x * np.clip(t / 0.4, 0, 1) * np.clip((d - t) / 0.5, 0, 1)


def cannon():
    x = np.zeros(int(1.2 * SR))
    put(x, thump(), 0, 1.3)
    t = T(0.7)
    put(x, hiss(0.7, 150, 2600) * np.exp(-t / 0.12), 0, 0.5)
    t = T(0.6)
    put(x, gliss(500 + 1300 * t / 0.6) * np.sin(np.pi * t / 0.6) ** 0.5, 0.06, 0.2)
    for k in range(12):
        put(x, S.glock(S.midi_hz(rng.choice([91, 95, 98, 103])), 0.3), 0.2 + 0.7 * rng.random(), 0.07)
    return S.fade_tail(x, 0.2)


def toy(curve, d, vib=0.0, rate=9.0):
    """A squeeze toy's voice: a reed in a rubber box. `curve` of 0..1 in Hz."""
    t = T(d)
    f = curve(t / d) * (1 + vib * np.sin(2 * np.pi * rate * t))
    y = gliss(f, tuple((h, 1.0 / h ** 1.1) for h in range(1, 8)))
    y = S.bandpass(y, 500, 3600)
    return y * np.clip(t / 0.02, 0, 1) * np.clip((d - t) / 0.05, 0, 1)


def whee():
    return toy(lambda u: 620 + 760 * np.sin(np.pi * u ** 0.8), 0.62, 0.02, 12)


def giggle():
    x = np.zeros(int(0.8 * SR))
    for k in range(6):
        put(x, toy(lambda u, k=k: (980 - 45 * k) * (1.12 - 0.3 * u), 0.085), 0.02 + 0.115 * k, 1 - 0.09 * k)
    return x


def ooh():
    return toy(lambda u: 560 + 260 * u ** 0.6, 0.34, 0.01) * 0.9


def eep():
    x = np.zeros(int(0.7 * SR))
    put(x, toy(lambda u: 900 + 500 * u, 0.12), 0)
    put(x, toy(lambda u: 800 - 260 * u, 0.4, 0.05, 11), 0.18, 0.8)
    return x


def whistle():
    t = T(1.7)
    f = 1500 + 420 * np.sin(2 * np.pi * 1.4 * t) + 160 * np.sin(2 * np.pi * 7 * t)
    return (gliss(f) + 0.05 * hiss(1.7, 1200, 4000)) * np.sin(np.pi * t / 1.7) ** 0.5


def tick():
    return S.woodblock(1500, 0.04)


def inflate():
    x = np.zeros(int(0.95 * SR))
    t = T(0.5)
    y = hiss(0.5, 700, 4200) * (0.3 + t) * 1.2 + 0.5 * gliss(170 + 520 * (t / 0.5) ** 2, ((1, 1), (2, 0.6), (3, 0.4), (4, 0.2)))
    put(x, y * np.clip(t / 0.05, 0, 1) * np.clip((0.5 - t) / 0.02, 0, 1), 0)
    for k in range(3):
        q = T(0.07)
        put(x, gliss(760 + 240 * k + 380 * q / 0.07, ((1, 1), (2, 0.5), (3, 0.3))) * np.sin(np.pi * q / 0.07), 0.55 + 0.11 * k, 0.4)
    return x


def hush():
    # Everything stops: one breath in, and the air of the place.
    x = np.zeros(int(1.6 * SR))
    t = T(0.32)
    put(x, hiss(0.32, 500, 5200) * (t / 0.32) ** 2, 0.0, 1.0)
    t = T(1.2)
    put(x, hiss(1.2, 200, 700) * np.sin(np.pi * t / 1.2), 0.34, 0.12)
    return x


def fun():
    # Two dozen squeeze toys, one word.
    x = np.zeros(int(1.1 * SR))
    for k in range(24):
        a = rng.uniform(0.86, 1.25)
        put(x, toy(lambda u, a=a: a * (520 + 480 * u ** 0.7), rng.uniform(0.42, 0.6), 0.015, 8), 0.05 * rng.random(), rng.uniform(0.5, 1))
    return S.reverb(x, 0.5, 0.12)[:len(x)]


def aww():
    x = np.zeros(int(1.6 * SR))
    for k in range(24):
        a = rng.uniform(0.8, 1.2)
        put(x, toy(lambda u, a=a: a * (700 - 330 * u), rng.uniform(1.0, 1.3), 0.02, 6), 0.08 * rng.random(), rng.uniform(0.5, 1))
    return S.reverb(x, 0.7, 0.16)[:len(x)]


NOTES = (79, 76, 81, 79, 84)


def acres():
    # Their five notes, from a tent: a cheap steam organ.
    x = np.zeros(int(2.6 * SR))
    for m, at in zip(NOTES, (0.0, 0.17, 0.34, 0.6, 0.86)):
        d = 0.9 if m == 84 else 0.2
        t = T(d)
        y = sum(np.sin(2 * np.pi * S.midi_hz(m) * h * (1 + c) * t) / h for h in (1, 2, 4) for c in (-0.003, 0.004))
        y = y + 0.12 * hiss(d, 1500, 5000)
        put(x, y * np.clip(t / 0.02, 0, 1) * np.clip((d - t) / 0.06, 0, 1), at, 0.5)
    for m in (60, 64, 67):
        t = T(0.9)
        put(x, np.sin(2 * np.pi * S.midi_hz(m) * t) * np.clip((0.9 - t) / 0.1, 0, 1) * np.clip(t / 0.02, 0, 1), 0.86, 0.3)
    return S.fade_tail(S.reverb(x, 0.9, 0.2), 0.4)


def drip():
    x = np.zeros(int(2.2 * SR))
    for at, a in ((0.1, 620), (0.85, 560), (1.7, 660)):
        t = T(0.16)
        put(x, gliss(a + 900 * (t / 0.16) ** 2) * np.exp(-t / 0.035), at)
    return S.fade_tail(S.reverb(x, 1.6, 0.3)[:len(x)], 0.3)


def dry():
    # Paint, tightening. Then one breath that isn't the room's.
    d = 6.6
    t = T(d)
    x = hiss(d, 90, 320) * 0.18 * np.sin(np.pi * t / d) ** 0.5
    for k in range(150):
        at = 0.2 + 2.9 * rng.random() ** 0.8
        put(x, hiss(0.012, 1500, 7000) * np.exp(-T(0.012) / 0.003), at, rng.uniform(0.08, 0.4))
    q = T(0.9)
    put(x, hiss(0.9, 380, 1500) * np.sin(np.pi * q / 0.9) ** 2, 3.15, 0.35)
    q = T(1.3)
    put(x, hiss(1.3, 300, 900) * np.sin(np.pi * q / 1.3) ** 2, 4.6, 0.26)
    g = T(2.6)
    put(x, (np.sin(2 * np.pi * 196 * g) + 0.6 * np.sin(2 * np.pi * 207.6 * g)) * np.sin(np.pi * g / 2.6) ** 1.5, 3.6, 0.10)
    return S.fade_tail(S.reverb(x, 1.8, 0.25)[:len(x)], 0.8)


def low():
    d = 3.2
    t = T(d)
    y = sum(g * np.sin(2 * np.pi * f * t + f) for f, g in ((65.4, 1), (98.0, 0.5), (103.8, 0.3), (196, 0.14), (311, 0.06)))
    return y * np.sin(np.pi * np.clip(t / d, 0, 1)) ** 1.4


def tie():
    x = np.zeros(int(0.9 * SR))
    for k in range(4):
        q = T(0.09)
        put(x, hiss(0.09, 900, 5000) * np.sin(np.pi * q / 0.09), 0.05 + 0.17 * k, 0.5)
        put(x, S.glock(S.midi_hz(91 + 2 * k), 0.4), 0.12 + 0.17 * k, 0.3)
    return x


def one_pop(a=1.0):
    t = T(0.16)
    return (hiss(0.16, 500, 7000) * np.exp(-t / 0.012) + 0.8 * np.sin(2 * np.pi * np.cumsum(a * (260 + 420 * np.exp(-t / 0.01))) / SR) * np.exp(-t / 0.03))


def pops():
    # Behind a wall and behind a door, evenly. Twenty-three of them.
    x = np.zeros(int(6.0 * SR))
    for k in range(23):
        put(x, one_pop(0.8 + 0.01 * (k % 3)), 0.6 + 0.19 * k, 1.0)
    x = S.lowpass(x, 620)
    t = T(6.0)
    x += 0.05 * (np.sin(2 * np.pi * 55 * t) + 0.4 * np.sin(2 * np.pi * 110 * t)) * np.clip(t / 0.8, 0, 1) * np.clip((5.6 - t) / 0.4, 0, 1)
    return S.fade_tail(S.reverb(x, 1.2, 0.25)[:len(x)], 0.3)


def whee_all():
    x = np.zeros(int(3.0 * SR))
    for k in range(23):
        a = rng.uniform(0.8, 1.2)
        put(x, toy(lambda u, a=a: a * (520 + 700 * u ** 1.4), rng.uniform(1.3, 2.0), 0.02, 7), 0.6 * rng.random(), rng.uniform(0.4, 1))
    return S.reverb(x, 0.8, 0.15)[:len(x)] * np.clip((3.0 - T(3.0)) / 0.8, 0, 1)


BEAT = 60 / 152


def romp():
    bars = 24
    n = int(bars * 2 * BEAT * SR)
    x = np.zeros(n)

    def ring(y, beat, g):
        a = int(beat * BEAT * SR)
        np.add.at(x, (a + np.arange(len(y))) % n, g * y)
    ch = "G G D D D D G G G G C C D D G G E E A A D D D D".split()
    tri = {"G": (55, 59, 62), "D": (57, 60, 62), "C": (55, 60, 64), "E": (56, 59, 62), "A": (57, 61, 64)}
    bass = {"G": (43, 38), "D": (38, 45), "C": (36, 43), "E": (40, 47), "A": (45, 40)}
    # Eighths, four to the bar's beat pair: run, run, skip.
    tune = [74, 79, 83, 79, 86, 83, 79, 0, 81, 78, 74, 78, 84, 81, 78, 0, 72, 74, 78, 81, 84, 83, 81, 78, 83, 79, 74, 71, 67, 0, 74, 0,
            74, 79, 83, 79, 86, 83, 79, 83, 84, 88, 84, 79, 76, 79, 84, 0, 86, 84, 81, 78, 74, 78, 81, 84, 79, 83, 79, 74, 67, 0, 79, 0,
            80, 83, 88, 83, 80, 83, 76, 0, 81, 85, 88, 85, 81, 76, 81, 0, 78, 81, 86, 81, 90, 86, 81, 78, 86, 84, 83, 81, 80, 79, 78, 75]
    for i, m in enumerate(tune):
        if m:
            for c in (-6, 6):
                f = S.midi_hz(m) * 2 ** (c / 1200)
                ring(S.pluck(f, 0.34, 0.8, i + c + 9) * S.env_ad(int(0.34 * SR), 0.001, 0.12), i * 0.5, 0.5)
            ring(S.marimba(S.midi_hz(m), 0.25), i * 0.5, 0.35)
    for b, c in enumerate(ch):
        for k in (0, 1):
            t = T(0.26)
            f = S.midi_hz(bass[c][k])
            y = sum(np.sin(2 * np.pi * f * h * t) / h ** 0.8 for h in range(1, 8)) * np.clip(t / 0.02, 0, 1) * np.exp(-t / 0.12)
            ring(y, b * 2 + k, 0.55)
            for m in tri[c]:
                ring(S.pluck(S.midi_hz(m), 0.16, 0.6, m) * S.env_ad(int(0.16 * SR), 0.001, 0.05), b * 2 + k + 0.5, 0.28)
            ring(S.highpass(rng.standard_normal(int(0.05 * SR)), 5000) * np.exp(-T(0.05) / 0.012), b * 2 + k + 0.5, 0.16)
        if b % 8 == 7:
            t = T(0.7)
            ring(gliss(500 + 900 * t / 0.7) * np.sin(np.pi * t / 0.7), b * 2 + 0.3, 0.2)
    y = S.reverb(np.concatenate([x, x]), 0.4, 0.08)
    return y[n:2 * n]


def clock():
    n = 8 * SR
    t = np.arange(n) / SR
    x = np.zeros(n)

    def ring(y, at, g):
        np.add.at(x, (int(at * SR) + np.arange(len(y))) % n, g * y)
    for k in range(16):
        ring(S.woodblock(1150 if k % 2 == 0 else 880, 0.05), k * 0.5, 0.5)
    for k, m in enumerate((55, 56, 55, 58, 55, 56, 55, 54)):
        ring(S.pluck(S.midi_hz(m), 0.8, 0.35, m) * S.env_ad(int(0.8 * SR), 0.002, 0.3), k * 1.0 + 0.25, 0.8)
    for at, m in ((3.75, 91), (7.25, 90)):
        ring(S.glock(S.midi_hz(m), 0.6), at, 0.1)
    x += 0.05 * (np.sin(2 * np.pi * 98 * t) + np.sin(2 * np.pi * 103.75 * t)) * (0.6 + 0.4 * np.sin(2 * np.pi * t / 4))
    y = S.reverb(np.concatenate([x, x]), 0.8, 0.12)
    return y[n:2 * n]


ogg("romp", romp, -6)
ogg("clock", clock, -8)
for name, db in dict(boing=-9, honk=-6, thump=-5, crash=-4, bonk=-6, clang=-8, gulp=-7, pins=-5, cart=-7, cannon=-4, whee=-9, giggle=-9, ooh=-11, whistle=-13,
                     tick=-12, eep=-9, inflate=-8, hush=-9, fun=-6, acres=-9, aww=-8, drip=-10, dry=-10, low=-9, tie=-10, pops=-9, whee_all=-8, pop=-6).items():
    wav(name, globals()["one_pop" if name == "pop" else name], db)
