#!/usr/bin/env python3
"""The parasprites (game/world/swarm.gd): a polka march of our own, for a band you wear, one layer for each
instrument, and the noises of what follows it. All synthesized.

usage: python3 tools/synth/swarm_sfx.py   -> game/assets/audio/scenes/swarm/

march_*  sixteen bars of 2/4 at 120, C major, 16.000 s, each layer closes on itself and lies on the others.
         The last bar is Sunny Acres' five notes (acres_tune.py), landing on the first beat. Nopony says so.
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
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "swarm")
os.makedirs(OUT, exist_ok=True)
E8 = 0.25          # an eighth
BARS = 16
N = int(BARS * 4 * E8 * SR)
rng = np.random.default_rng(11)

_ = None
TUNE = [76, 79, 76, 72, 76, _, 79, _, 77, 81, 77, 74, 77, _, 71, _,
        74, 77, 76, 74, 71, 74, 79, 77, 76, 75, 76, 79, 72, _, 0, 0,
        81, 84, 81, 77, 81, _, 84, _, 79, 84, 79, 76, 79, _, 76, _,
        78, 81, 78, 74, 79, 77, 74, 71, 72, 76, 72, _, 79, 76, 81, 79]
CH = "C C G G G G C C F F C C D G C T".split()
CHORD = {"C": (60, 64, 67), "G": (59, 62, 65), "F": (60, 65, 69), "D": (60, 62, 66), "T": (60, 64, 67)}
BASS = {"C": (36, 43), "G": (43, 38), "F": (41, 36), "D": (38, 45), "T": (43, 43)}


def ring(x, y, at, g):
    """Into the loop, its tail round the end and in at the front."""
    a = int(at * SR)
    np.add.at(x, (a + np.arange(len(y))) % N, g * y)


def notes(seq):
    """[start eighth, length, midi]; None holds, 0 rests."""
    out = []
    for i, m in enumerate(seq):
        if m is None:
            out[-1][1] += 1
        elif m:
            out.append([i, 1, m])
    return out


def reed(f, dur, detune, parts, bright, vib=0.0, seed=1):
    t = np.arange(int((dur + 0.06) * SR)) / SR
    r = np.random.default_rng(seed)
    y = np.zeros(len(t))
    for c in detune:
        ph = 2 * np.pi * f * 2 ** (c / 1200) * t + vib * np.sin(2 * np.pi * 5.6 * t) * np.clip(t * 5, 0, 1)
        for h in range(1, parts):
            if f * h > 9000:
                break
            y += np.sin(h * ph + r.random() * 6) * (1.0 if h % 2 else 0.55) / h ** bright
    e = np.clip(t / 0.018, 0, 1) * np.clip((dur + 0.05 - t) / 0.05, 0, 1)
    return y * e


def harmonica():
    x = np.zeros(N)
    for i, n, m in notes(TUNE):
        d = n * E8 * 0.9
        ring(x, reed(S.midi_hz(m), d, (-4, 5), 14, 0.95, 0.5, i), i * E8, 0.5)
        c = CHORD[CH[i // 4]]
        below = max([p + 12 * o for p in c for o in range(3) if p + 12 * o < m - 2])
        ring(x, reed(S.midi_hz(below), d, (-4, 5), 12, 1.05, 0.5, i + 99), i * E8, 0.26)
    return S.highpass(x, 350)


def banjo():
    x = np.zeros(N)
    roll = (0, 2, 1, 3, 0, 2, 1, 2)
    for b, c in enumerate(CH):
        p = CHORD[c]
        strings = (p[0], p[1], p[2], 79 if c != "D" else 78)
        for k, s in enumerate(roll):
            f = S.midi_hz(strings[s])
            y = S.pluck(f, 0.34, 0.95, b * 8 + k)
            y = S.bandpass(y, 260, 5200) * S.env_ad(len(y), 0.001, 0.11)
            ring(x, y, (b * 4 + k * 0.5) * E8 + 0.004 * (k % 2), 1.0 if k in (0, 3, 6) else 0.6)
    return x


def accordion():
    x = np.zeros(N)
    for b, c in enumerate(CH):
        for k in (1, 3):
            for m in CHORD[c]:
                ring(x, reed(S.midi_hz(m), 0.16, (-9, 0, 11), 16, 1.0, 0, m + k), (b * 4 + k) * E8, 0.34)
    # And a voice of its own that climbs about under the tune.
    line = [64, _, 67, _, 72, _, 71, _, 71, _, 69, _, 67, _, 65, _, 65, _, 62, _, 67, _, 71, _, 72, _, 71, _, 67, 64, 67, _,
            69, _, 72, _, 77, _, 76, _, 76, _, 72, _, 67, _, 72, _, 74, _, 72, _, 71, _, 74, _, 76, _, 72, _, 67, 64, 69, 67]
    for i, n, m in notes(line):
        ring(x, reed(S.midi_hz(m), n * E8 * 0.95, (-9, 0, 11), 14, 1.15, 0.2, m), i * E8, 0.3)
    return S.lowpass(x, 5200)


def tuba():
    x = np.zeros(N)
    seq = []
    for b, c in enumerate(CH):
        lo, hi = BASS[c]
        nx = BASS[CH[(b + 1) % BARS]][0]
        seq += [(b * 4, 1.6, lo), (b * 4 + 2, 1.5, hi)]
        if b % 4 == 3 and b != 15:
            seq[-1] = (b * 4 + 2, 0.8, hi)
            seq.append((b * 4 + 3, 0.8, nx + (2 if nx < hi else -1)))
    # Under the last bar: the five notes, two octaves down.
    seq = [s for s in seq if s[0] < 60] + [(60 + i, 0.85, m - 36) for i, m in enumerate((79, 76, 81, 79))]
    for at, n, m in seq:
        d = n * E8
        t = np.arange(int((d + 0.09) * SR)) / SR
        f = S.midi_hz(m) * (1 - 0.05 * np.exp(-t / 0.02))
        ph = 2 * np.pi * np.cumsum(f) / SR
        y = np.zeros(len(t))
        for h in range(1, 13):
            fh = S.midi_hz(m) * h
            y += np.sin(h * ph) * (0.25 + np.exp(-((fh - 260) / 210) ** 2)) / h ** 0.5 * np.exp(-h * 0.13 * (1 - np.clip(t / 0.05, 0, 1)))
        e = np.clip(t / 0.028, 0, 1) * np.clip((d + 0.08 - t) / 0.08, 0, 1) * (0.75 + 0.25 * np.exp(-t / 0.1))
        ring(x, y * e + 0.05 * S.lowpass(rng.standard_normal(len(t)), 900) * np.exp(-t / 0.03), at * E8, 1.0)
    return x


def boom(big=1.0):
    t = np.arange(int(0.55 * SR)) / SR
    f = 52 + 70 * np.exp(-t / 0.03)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (0.16 * big))
    return y + 0.3 * S.lowpass(rng.standard_normal(len(t)), 1400) * np.exp(-t / 0.012)


def clash(d=0.12):
    t = np.arange(int(0.5 * SR)) / SR
    y = S.highpass(rng.standard_normal(len(t)), 4200)
    for f in (3140, 4270, 5630, 7210):
        y += 0.5 * np.sin(2 * np.pi * f * t + rng.random())
    return y * np.exp(-t / d) * np.clip(t / 0.001, 0, 1)


def drum():
    x = np.zeros(N)
    for i in range(BARS * 4):
        if i % 2 == 0:
            ring(x, boom(), i * E8, 1.0)
        else:
            ring(x, clash(0.045), i * E8, 0.24)
    for i in (28, 29, 30, 31, 60, 61, 62, 63):
        ring(x, boom(0.5), (i + 0.5) * E8, 0.4)
    ring(x, clash(0.2), 0.0, 0.3)
    ring(x, clash(0.2), 32 * E8, 0.3)
    return x


def band(x):
    """A little street round it, wrapped too."""
    y = S.reverb(np.concatenate([x, x]), 0.5, 0.1)[:2 * N]
    return y[N:2 * N] if len(y) >= 2 * N else x


def wav(name, x, db):
    x = S.peak_norm(x, db)
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    print("SWARM_SFX", name, round(len(x) / SR, 3))


def ogg(name, x, db):
    wav(name, x, db)
    p = os.path.join(OUT, name)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p + ".wav", "-c:a", "libvorbis", "-q:a", "5", p + ".ogg"], check=True)
    os.remove(p + ".wav")


def chirp(f0, f1, d, wob=0.0):
    t = np.arange(int(d * SR)) / SR
    f = f0 + (f1 - f0) * (t / d) ** 0.7 + wob * np.sin(2 * np.pi * 31 * t)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return (np.sin(ph) + 0.22 * np.sin(2 * ph)) * np.sin(np.pi * t / d) ** 0.6


layers = {"harmonica": (harmonica(), -9), "banjo": (banjo(), -3.5), "accordion": (accordion(), -8), "drum": (drum(), -4), "tuba": (tuba(), -9)}
mix = np.zeros(N)
for k, (x, db) in layers.items():
    x = band(x)
    ogg("march_" + k, x, db)
    mix += S.peak_norm(x, db)
if "--mix" in sys.argv:
    wav("../../../../../scratch_swarm/mix", np.concatenate([mix, mix]), -2)

# hic: a husk splits, and there is another. Up, a catch, and a pop.
x = np.zeros(int(0.5 * SR))
S.place(x, chirp(900, 1500, 0.09), 0.0, 0.7)
S.place(x, chirp(620, 480, 0.05, 60), 0.12, 0.9)
S.place(x, chirp(500, 2300, 0.07), 0.2, 1.0)
S.place(x, S.woodblock(1500, 0.05), 0.2, 0.5)
wav("hic", x, -5)

# Hundreds of small husks, humming in their sleep: closes on itself in 4 s.
M = 4 * SR
t = np.arange(M) / SR
x = np.zeros(M)
for k in range(26):
    f = rng.integers(130 * 4, 230 * 4) / 4
    x += np.sin(2 * np.pi * f * t + 5 * rng.random()) * (0.6 + 0.4 * np.sin(2 * np.pi * rng.integers(1, 9) / 4 * t + k)) * 0.05
for k in range(150):
    y = chirp(rng.uniform(1100, 2600), rng.uniform(1300, 3000), rng.uniform(0.04, 0.12), rng.uniform(0, 90))
    np.add.at(x, (int(rng.random() * M) + np.arange(len(y))) % M, y * rng.uniform(0.05, 0.22))
wavfile.write(os.path.join(OUT, "buzz.wav"), SR, (S.peak_norm(x, -9) * 32767).astype(np.int16))
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", OUT + "/buzz.wav", "-c:a", "libvorbis", "-q:a", "4", OUT + "/buzz.ogg"], check=True)
os.remove(OUT + "/buzz.wav")

# Munch: a run of small dry bites.
x = np.zeros(int(1.0 * SR))
for k in range(11):
    n = int(0.05 * SR)
    y = S.bandpass(rng.standard_normal(n), 700, 3600) * S.env_ad(n, 0.002, 0.012)
    S.place(x, y, 0.02 + 0.08 * k + rng.uniform(0, 0.02), rng.uniform(0.6, 1.0))
wav("munch", x, -6)

# On the beat: the big drum, and its cymbal. Off it: a wet honk.
x = np.zeros(int(0.7 * SR))
S.place(x, boom(1.4), 0, 1.0)
S.place(x, clash(0.1), 0, 0.2)
wav("boom", x, -3)
t = np.arange(int(0.36 * SR)) / SR
f = 118 * (1 - 0.35 * t / 0.36) + 6 * np.sin(2 * np.pi * 23 * t)
ph = 2 * np.pi * np.cumsum(f) / SR
x = sum(np.sin(h * ph) / h ** 0.6 for h in range(1, 14)) * np.exp(-t / 0.16) * np.clip(t / 0.012, 0, 1)
wav("honk", x, -9)

# Shaken off: a handful of squeaks, up and away.
x = np.zeros(int(0.6 * SR))
for k in range(8):
    S.place(x, chirp(rng.uniform(900, 1500), rng.uniform(2200, 3400), 0.12), 0.035 * k + rng.uniform(0, 0.02), 0.6)
wav("shaken", x, -8)

# The unicorn's idea.
x = np.zeros(int(1.3 * SR))
t = np.arange(int(1.0 * SR)) / SR
z = np.sin(2 * np.pi * np.cumsum(700 + 900 * t + 60 * np.sin(2 * np.pi * 9 * t)) / SR) * np.sin(np.pi * t) * 0.6
S.place(x, z, 0, 0.5)
for k, m in enumerate((84, 88, 91, 96, 100)):
    S.place(x, S.glock(S.midi_hz(m), 0.7), 0.5 + 0.05 * k, 0.4)
wav("spell", x, -8)

# Somepony hums it, mouth shut: the first two bars, going home.
x = np.zeros(int(3.4 * SR))
at = 0.0
for m, n in ((64, 1), (67, 1), (64, 1), (60, 1), (64, 2), (67, 2)):
    d = n * 0.3
    t = np.arange(int((d + 0.05) * SR)) / SR
    ph = 2 * np.pi * S.midi_hz(m) * t + 0.35 * np.sin(2 * np.pi * 5 * t)
    y = (np.sin(ph) + 0.4 * np.sin(2 * ph) + 0.12 * np.sin(3 * ph)) * np.clip(t / 0.04, 0, 1) * np.clip((d + 0.05 - t) / 0.07, 0, 1)
    S.place(x, y, at, 0.8)
    at += d
wav("hum", S.fade_tail(S.lowpass(x, 1600), 0.3), -10)

# The gate: two leaves, a bar, and then nothing.
x = np.zeros(int(2.4 * SR))
t = np.arange(int(1.3 * SR)) / SR
x[:len(t)] += 0.18 * S.bandpass(np.sign(np.sin(2 * np.pi * np.cumsum(46 + 14 * np.sin(2 * np.pi * 0.8 * t)) / SR)), 300, 1500) * np.sin(np.pi * t / 1.3)
S.place(x, boom(0.8), 1.3, 1.0)
S.place(x, S.woodblock(420, 0.2), 1.3, 0.7)
S.place(x, S.woodblock(260, 0.2), 1.62, 0.8)
wav("gate", S.fade_tail(S.reverb(x, 1.0, 0.2), 0.4), -4)
