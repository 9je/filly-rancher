#!/usr/bin/env python3
"""The crystal caves (game/world/crystal_caves.gd): their sounds, all synthesized.

usage: python3 tools/synth/caves_sfx.py  -> assets/audio/ambient/bed_crystal_caves.ogg, scenes/caves/*.wav

bed_crystal_caves  48 s loop: a room of stone breathing, drips with long tails, far glass tones
beam      a held note of light, loops
wake_1..5 a crystal waking: five notes of one scale, so a chain of them is a tune
lean      a hoof on stone and the gem turning in its cup
grow_1..4 a stone of the bridge
gate      seven blades folding back, a chord opening
heart     all of it at once: the scale run up into one great soft chord
tick      something behind the glass, one fingernail
glass     a glass filling with somepony
bite_1..3 Spike and a wall
fall      air, and nothing
cart      small iron wheels going away
clack     two pebbles, twice, in a big dark room (Marble)
clack_in  the same from behind glass: it rings after (the one who does Marble)
patter    small hooves trotting off
shatter   the big glass, and what is left of it on the floor
stone     a lump of roof
usage: --only a,b writes just those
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
AUDIO = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio")
OUT = os.path.join(AUDIO, "scenes", "caves")
rng = np.random.default_rng(41)
# A flat, C, E flat, G, B flat: soft, and it never quite lands.
SCALE = [68, 72, 75, 79, 82]


def noise(n):
    return rng.standard_normal(n)


def pad(x, sec):
    return np.concatenate([x, np.zeros(int(sec * SR))])


def bowl(f, sec, bright=1.0, seed=2):
    """A struck glass bowl: beating pairs of partials, slow to go."""
    r = np.random.default_rng(seed)
    t = S.t_axis(sec)
    x = np.zeros(len(t))
    for k, (ratio, a, tau) in enumerate(((1, 1.0, 1.0), (2.76, .42, .55), (5.4, .2, .28), (8.9, .09, .14))):
        for d in (-1, 1):
            x += a * (bright if k else 1) * np.sin(2 * np.pi * (f * ratio + d * r.uniform(.3, 1.1)) * t + r.uniform(0, 6)) * np.exp(-t / (tau * sec * .3))
    return x * np.clip(t / .004, 0, 1)


def mix(sec, parts):
    x = np.zeros(int(sec * SR))
    for at, y, g in parts:
        S.place(x, y, at, g)
    return x


def wake(i):
    f = S.midi_hz(SCALE[i])
    x = mix(2.4, [(0, bowl(f, 2.2, .8, i), 1), (.07, bowl(f * 2, 1.6, .6, i + 9), .4), (.15, bowl(f * 3, 1.1, .5, i + 20), .18)])
    return S.reverb(S.fade_tail(x, .5), 2.2, .35), -6


def lean():
    f = S.bandpass(noise(int(.5 * SR)), 500, 2600) * np.sin(np.linspace(0, np.pi, int(.5 * SR))) ** 2
    return S.reverb(mix(.9, [(0, S.woodblock(420, .1), .8), (.05, f / np.max(np.abs(f)), .35), (.3, bowl(S.midi_hz(80), .5, .5), .25)]), 1.4, .3), -10


def grow(i):
    f = S.midi_hz(SCALE[(i * 2) % 5] - 12)
    n = int(.22 * SR)
    crack = S.highpass(noise(n), 1800) * np.exp(-np.arange(n) / SR / .025)
    return S.reverb(mix(.9, [(0, crack, .35), (.02, bowl(f, .8, .7, i), 1), (.05, S.xylo(f * 4, .3), .3)]), 1.5, .3), -7


def gate():
    parts = []
    for k in range(7):
        parts.append((.35 + .09 * k, bowl(S.midi_hz(SCALE[k % 5] - 12 + 12 * (k // 5)), 2.0, .7, k), .5))
        n = int(.3 * SR)
        parts.append((.35 + .09 * k, S.bandpass(noise(n), 700, 4000) * np.exp(-np.arange(n) / SR / .05), .25))
    n = int(1.2 * SR)
    parts.append((.2, S.lowpass(noise(n), 160) * np.sin(np.linspace(0, np.pi, n)) * 6, 1.0))
    return S.reverb(S.fade_tail(mix(3.4, parts), .8), 2.6, .35), -5


def heart():
    parts = []
    for k in range(15):
        parts.append((.1 + .13 * k, bowl(S.midi_hz(SCALE[k % 5] - 24 + 12 * (k // 5)), 3.0, .8, k), .35 + .03 * k))
    t = S.t_axis(7.0)
    swell = np.zeros(len(t))
    for m in (44, 51, 56, 60, 63, 67, 72, 75, 79):
        for d in (-.6, .5):
            swell += np.sin(2 * np.pi * (S.midi_hz(m) + d) * t + rng.uniform(0, 6)) / (1 + (m - 44) / 14)
    swell *= np.clip((t - 1.2) / 1.6, 0, 1) ** 1.5 * np.clip((7.0 - t) / 3.2, 0, 1) ** 1.3
    parts.append((0, swell / np.max(np.abs(swell)), 1.5))
    parts.append((2.4, bowl(S.midi_hz(44), 4.5, .8), 1.0))
    return S.reverb(S.fade_tail(mix(8.0, parts), 1.5), 3.2, .4), -4


def beam():
    """Whole cycles only, so it loops."""
    sec = 4.0
    t = S.t_axis(sec)
    x = np.zeros(len(t))
    for f, a in ((207.5, 1), (208.0, .8), (311.25, .5), (415.0, .4), (622.5, .22), (830.25, .12)):
        f = round(f * sec) / sec
        x += a * np.sin(2 * np.pi * f * t) * (1 + .25 * np.sin(2 * np.pi * round(f / 90) / sec * t))
    return x, -14


def tick():
    return S.reverb(mix(.8, [(0, bowl(2637, .3, .9, 5), 1), (.004, S.woodblock(1900, .05), .5), (.13, bowl(2489, .3, .9, 6), .5)]), 1.8, .4), -8


def glass():
    t = S.t_axis(3.2)
    x = np.zeros(len(t))
    for m, a in ((80, 1), (84, .7), (87, .6), (92, .4)):
        f = S.midi_hz(m)
        x += a * np.sin(2 * np.pi * f * t * (1 + .0006 * np.sin(2 * np.pi * 5 * t))) * (.7 + .3 * np.sin(2 * np.pi * rng.uniform(.6, 1.6) * t))
    x *= np.sin(np.linspace(0, np.pi, len(t))) ** 1.4
    return S.reverb(x, 2.6, .45), -10


def bite(i):
    r = np.random.default_rng(i + 60)
    x = np.zeros(int(.6 * SR))
    for k in range(9):
        n = int(r.uniform(.012, .05) * SR)
        c = S.bandpass(r.standard_normal(max(n, 600)), 900, 6500) * np.exp(-np.arange(max(n, 600)) / SR / .012)
        S.place(x, c, .04 * k * r.uniform(.6, 1.2) + (.16 if k > 4 else 0), r.uniform(.4, 1))
        S.place(x, S.xylo(r.uniform(1200, 2800), .12), .04 * k, .4)
    return S.reverb(x, .8, .2), -5


def fall():
    n = int(1.1 * SR)
    t = np.arange(n) / SR
    x = S.bandpass(noise(n), 250, 1400) * np.clip(t / .3, 0, 1) * np.clip((1.1 - t) / .5, 0, 1)
    return S.reverb(x / np.max(np.abs(x)), 2.0, .4), -10


def cart():
    parts = []
    t = 0.0
    for k in range(20):
        parts += [(t, S.woodblock(330, .08), .9 * .93 ** k), (t + .09, S.woodblock(290, .08), .7 * .93 ** k)]
        t += .34 * .955 ** k
    n = int(3.8 * SR)
    squeal = S.bandpass(noise(n), 300, 900) * np.linspace(1, .1, n)
    parts.append((0, squeal / np.max(np.abs(squeal)), .3))
    return S.reverb(S.fade_tail(mix(4.0, parts), 1.2), 1.8, .3), -7


def clack():
    parts = []
    for k, at in enumerate((0, .17)):
        n = int(.05 * SR)
        parts += [(at, S.woodblock(1350 + 160 * k, .07), 1), (at + .003, S.woodblock(2450, .04), .5), (at, S.highpass(noise(n), 2500) * np.exp(-np.arange(n) / SR / .006), .25)]
    return S.reverb(mix(.6, parts), 1.3, .22), -4


def clack_in():
    x, _db = clack()
    ring = mix(len(x) / SR + .9, [(0, x, .6), (.02, bowl(2093, 1.3, .8, 3), .55), (.19, bowl(2217, 1.3, .8, 4), .5)])
    return S.reverb(ring, 2.0, .35), -4


def patter():
    parts = []
    t = 0.0
    for k in range(11):
        parts.append((t, S.woodblock(520 if k % 2 else 460, .05), .9 * .84 ** k))
        t += .13 if k % 2 else .15
    return S.reverb(mix(2.2, parts), 1.6, .35), -7


def shatter():
    r = np.random.default_rng(8)
    x = np.zeros(int(3.4 * SR))
    n = int(.5 * SR)
    S.place(x, S.highpass(noise(n), 1500) * np.exp(-np.arange(n) / SR / .05), 0, .9)
    S.place(x, S.lowpass(noise(n), 300) * np.exp(-np.arange(n) / SR / .06) * 4, 0, .8)
    for k in range(46):
        at = .02 + 1.5 * r.uniform(0, 1) ** 2.2
        S.place(x, bowl(r.uniform(1400, 5200), r.uniform(.25, .8), .9, k), at, .32 * (1 - at / 2.2))
    S.place(x, bowl(S.midi_hz(56), 3.0, .5, 7), .02, .5)
    return S.reverb(S.fade_tail(x, .9), 2.4, .3), -3


def stone():
    n = int(.6 * SR)
    t = np.arange(n) / SR
    x = S.lowpass(noise(n), 240) * np.exp(-t / .07) * 5 + .4 * S.bandpass(noise(n), 500, 2600) * np.exp(-t / .1)
    return S.reverb(x / np.max(np.abs(x)), 1.2, .25), -5


def bed():
    sec = 48
    n = sec * SR

    def band(lo, hi):
        f = np.fft.rfftfreq(n, 1 / SR)
        sp = np.fft.rfft(noise(n)) * np.exp(-((np.log2(np.maximum(f, 1)) - np.log2((lo * hi) ** .5)) / (np.log2(hi / lo) / 2)) ** 2)
        y = np.fft.irfft(sp, n)
        return y / np.max(np.abs(y))
    t = np.arange(n) / SR
    w = 2 * np.pi / sec
    x = .55 * band(50, 170) * (.7 + .3 * np.sin(2 * w * t)) + .1 * band(500, 1500) * (.5 + .5 * np.sin(3 * w * t + 1))
    far = np.zeros(n)

    def put(y, at, g):
        np.add.at(far, (int(at * SR) + np.arange(len(y))) % n, y * g)
    r = np.random.default_rng(12)
    for at in np.sort(r.uniform(0, sec, 19)):
        k = int(.11 * SR)
        s = np.arange(k) / SR
        f0 = r.uniform(650, 1500)
        put(S.reverb(pad(np.sin(2 * np.pi * (f0 + 3000 * s) * s) * np.exp(-s / .02), .1), 2.8, .55), at, r.uniform(.05, .16))
    # Far tones, one note and then its neighbor, as if something in there were being tried.
    for at, i in ((4, 0), (11, 2), (12.2, 3), (21, 1), (29, 4), (30.4, 2), (39, 0), (44, 3)):
        put(S.reverb(pad(bowl(S.midi_hz(SCALE[i] - 12), 3.2, .3, i), .5), 3.0, .6), at, .055)
    return x + far, -13


def write(name, x, db, folder=OUT):
    os.makedirs(folder, exist_ok=True)
    x = S.peak_norm(np.asarray(x, float), db)
    path = os.path.join(folder, name + ".wav")
    wavfile.write(path, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    print("%-18s %5.2f s  rms %.1f dB" % (name, len(x) / SR, 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)))
    return path


NEW = {f.__name__: f for f in (clack, clack_in, patter, shatter, stone)}
if "--only" in sys.argv:
    for k in sys.argv[sys.argv.index("--only") + 1].split(","):
        write(k, *NEW[k]())
    sys.exit()
for i in range(5):
    write("wake_%d" % (i + 1), *wake(i))
for i in range(4):
    write("grow_%d" % (i + 1), *grow(i))
for i in range(3):
    write("bite_%d" % (i + 1), *bite(i))
for f in (lean, gate, heart, beam, tick, glass, fall, cart, clack, clack_in, patter, shatter, stone):
    write(f.__name__, *f())
p = write("bed_crystal_caves", *bed(), folder="/tmp")
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", p, "-c:a", "libvorbis", "-q:a", "4",
                os.path.join(AUDIO, "ambient", "bed_crystal_caves.ogg")], check=True)
os.remove(p)
