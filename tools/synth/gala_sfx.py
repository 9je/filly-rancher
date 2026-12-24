#!/usr/bin/env python3
"""Canterlot (game/world/canterlot.gd): the gala's waltz and its sounds, all synthesized.

usage: python3 tools/synth/gala_sfx.py  -> assets/audio/ambient/bed_gala.ogg, assets/audio/scenes/gala/*.wav

waltz        48 bars of three at 100 to the minute (1.8 s a bar), in D. The orchestra holds its breath in
             bars 12, 28 and 40, where the prince laughs (gala_dance.gd LAUGHS)
waltz_far    the same through a wall, loops
copy_*       the five manners as notes: up, down, left, right, laugh
scratch      an orchestra losing its place;  hush  a room breathing in
fanfare      four horns: everypony down
claps        a great many hooves on marble, politely
dab  jar  shine  pop  slide  flap  cuckoo  swing  flump  sew  tug  wobble  plop  coach  bell  grace  moon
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
OUT = os.path.join(AUDIO, "scenes", "gala")
rng = np.random.default_rng(77)
BEAT = 0.6
BAR = 3 * BEAT


def noise(n):
    return rng.standard_normal(n)


def mix(sec, parts):
    x = np.zeros(int(sec * SR))
    for at, y, g in parts:
        S.place(x, y, at, g)
    return x


def strings(m, sec, bright=2600, attack=.09, seed=0):
    r = np.random.default_rng(int(m * 7 + seed))
    n = int((sec + .18) * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    f = S.midi_hz(m)
    for k in range(5):
        d = 1 + r.uniform(-.0035, .0035)
        vib = .004 * np.sin(2 * np.pi * r.uniform(5.0, 6.0) * t + r.uniform(0, 6)) * np.clip(t / .3, 0, 1)
        ph = np.cumsum(f * d * (1 + vib)) / SR + r.uniform()
        x += 2 * (ph % 1) - 1
    x = S.lowpass(x, bright) * np.clip(t / attack, 0, 1) * np.clip((sec + .18 - t) / .18, 0, 1)
    return x / 5


def horn(m, sec, bright=1500):
    n = int((sec + .1) * SR)
    t = np.arange(n) / SR
    f = S.midi_hz(m)
    x = sum(np.sin(2 * np.pi * f * k * t) * a for k, a in ((1, 1), (2, .8), (3, .6), (4, .38), (5, .22), (6, .12)))
    x = S.lowpass(x, bright + 1500 * .5)
    return x * np.clip(t / .03, 0, 1) * (.75 + .25 * np.exp(-t / .12)) * np.clip((sec + .1 - t) / .1, 0, 1) / 2.4


# --- the waltz ---------------------------------------------------------------------------------
CH = {"D": (50, [62, 66, 69]), "A": (45, [61, 64, 69]), "A7": (45, [61, 64, 67]), "G": (43, [62, 67, 71]), "Em": (40, [64, 67, 71]),
      "Bm": (47, [62, 66, 71]), "F#": (42, [61, 66, 70]), "E7": (40, [62, 68, 71]), "Gm": (43, [62, 67, 70]), "-": (0, [])}
A = ["D", "D", "A7", "A7", "Em", "A7", "D", "A7"]
A2 = ["D", "D", "G", "Gm", "D", "A7", "D", "D"]
B = ["Bm", "Bm", "F#", "F#", "G", "D", "E7", "A7"]
BARS = ["D", "A7", "D", "A7"] + A + A2 + B + A + A2 + ["D", "A7", "D", "D"]
# A tune: (beats from the bar line, midi, beats long)
TA = {0: [(0, 78, 2), (2, 81, 1)], 1: [(0, 86, 2), (2, 85, .5), (2.5, 83, .5)], 2: [(0, 81, 2), (2, 79, 1)], 3: [(0, 76, 3)],
      4: [(0, 76, 2), (2, 79, 1)], 5: [(0, 85, 2), (2, 83, .5), (2.5, 81, .5)], 6: [(0, 78, 3)], 7: [(0, 81, 1), (1, 79, 1), (2, 76, 1)]}
TA2 = {0: [(0, 78, 2), (2, 81, 1)], 1: [(0, 86, 2), (2, 90, 1)], 2: [(0, 91, 1.5), (1.5, 90, .5), (2, 88, 1)], 3: [(0, 86, 2), (2, 82, 1)],
       4: [(0, 81, 1), (1, 78, 1), (2, 81, 1)], 5: [(0, 79, 1), (1, 76, 1), (2, 73, 1)], 6: [(0, 74, 3)], 7: [(0, 74, 1)]}
TB = {0: [(0, 74, 1), (1, 73, 1), (2, 74, 1)], 1: [(0, 78, 3)], 2: [(0, 76, 1), (1, 74, 1), (2, 76, 1)], 3: [(0, 73, 3)],
      4: [(0, 71, 1), (1, 74, 1), (2, 79, 1)], 5: [(0, 78, 2), (2, 74, 1)], 6: [(0, 80, 1), (1, 76, 1), (2, 71, 1)], 7: [(0, 73, 1), (1, 76, 1), (2, 79, 1)]}
LAUGHS = (11, 27, 39)


def waltz():
    sec = len(BARS) * BAR + 2.5
    low, mid, top = np.zeros(int(sec * SR)), np.zeros(int(sec * SR)), np.zeros(int(sec * SR))
    for b, c in enumerate(BARS):
        t = b * BAR
        root, ch = CH[c]
        if b in LAUGHS:
            # Everypony stops; a bassoon does the prince.
            for k in range(5):
                S.place(mid, S.bassoonish(S.midi_hz(57 - (k % 2) * 3), .16), t + .25 + k * .21, .9)
            continue
        last = b >= len(BARS) - 1
        S.place(low, S.pluck(S.midi_hz(root), 1.1, .35, b), t, 1.25)
        S.place(low, strings(root, BAR * .5, 700, .03), t, .55)
        if not last:
            for k in (1, 2):
                for m in ch:
                    S.place(mid, strings(m, .24, 1900, .02, k), t + k * BEAT, .34)
                    S.place(mid, S.pluck(S.midi_hz(m), .5, .4, m), t + k * BEAT, .20)
        else:
            for m in [50, 62, 66, 69, 74, 78, 86]:
                S.place(mid, strings(m, 1.5, 2600, .03), t, .5)
        if b % 4 == 0:
            S.place(low, S.lowpass(noise(int(.35 * SR)) * np.exp(-np.arange(int(.35 * SR)) / SR / .09), 150) * 3, t, .8)
    sec_at = [(4, TA, 0), (12, TA2, 0), (20, TB, 0), (28, TA, 1), (36, TA2, 1)]
    for start, tune, second in sec_at:
        for b, notes in tune.items():
            if start + b in LAUGHS:
                continue
            for q, m, l in notes:
                at = (start + b) * BAR + q * BEAT
                S.place(top, strings(m, l * BEAT, 3600, .06), at, .95)
                S.place(top, strings(m - 12, l * BEAT, 2600, .06, 3), at, .45)
                if second or start == 20:
                    S.place(top, S.glock(S.midi_hz(m + 12), .9), at, .16)
    for k, m in enumerate([69, 74, 78, 81, 78, 74, 73, 76, 81, 85, 81, 79]):
        S.place(top, S.glock(S.midi_hz(m + 12), .9), 0 * BAR + k * BEAT, .22)
    for k, m in enumerate([86, 90, 93, 85, 88, 91, 86, 81, 78, 74]):
        S.place(top, strings(m, .5, 3600, .04), 44 * BAR + k * BEAT, .7)
    x = low * .9 + mid * .8 + top * .62
    return S.fade_tail(S.reverb(x, 1.9, .24), 1.2), -4


def far(x):
    n = int(48 * BAR * SR)
    y = S.lowpass(S.lowpass(x[:n], 620), 900)
    y[: len(x) - n] += S.lowpass(x[n:], 600)
    return S.reverb(y, 1.4, .3)[:n], -12


# --- manners ------------------------------------------------------------------------------------

def copy_note(k):
    ms = {"up": [81, 86], "down": [69, 62], "left": [74, 73], "right": [76, 78], "laugh": [81, 78, 81, 78, 74]}[k]
    d = .09 if k == "laugh" else .11
    p = []
    for i, m in enumerate(ms):
        p += [(i * d, S.glock(S.midi_hz(m + 12), .8), .5), (i * d, S.pluck(S.midi_hz(m), .6, .6, m), .9), (i * d, strings(m, .14, 3000, .015), .5)]
    return S.reverb(S.fade_tail(mix(1.1, p), .2), 1.1, .22), -7


def scratch():
    n = int(.9 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for m, d in ((74, -9), (71, -14), (66, -6), (62, -11), (57, 5)):
        f = S.midi_hz(m) * 2 ** (d * np.clip(t / .5, 0, 1) ** 1.6 / 12)
        ph = np.cumsum(f) / SR
        x += (2 * (ph % 1) - 1) * np.exp(-t / .28)
    r = S.bandpass(noise(n), 900, 3800) * np.exp(-((t - .06) / .05) ** 2)
    return S.reverb(mix(1.3, [(0, S.lowpass(x, 2800), .5), (0, r, 1.3), (.42, S.pluck(S.midi_hz(41), .8, .3), 1.2)]), 1.1, .25), -6


def hush():
    n = int(1.0 * SR)
    t = np.arange(n) / SR
    x = S.bandpass(noise(n), 700, 3200) * np.clip(t / .55, 0, 1) ** 2 * np.exp(-np.clip(t - .55, 0, 9) / .05)
    return S.reverb(x, 1.6, .3), -15


def fanfare():
    p = []
    for at, ms, l in ((0, (62, 66, 69), .14), (.18, (62, 66, 69), .14), (.36, (62, 66, 69), .14), (.54, (66, 69, 74), .42), (1.02, (69, 74, 78), .95)):
        for m in ms:
            p.append((at, horn(m, l), .6))
            p.append((at + .008, horn(m + .06, l), .4))
    return S.reverb(S.fade_tail(mix(2.6, p), .4), 2.0, .28), -4


def claps(sec=3.2, many=170, seed=5):
    r = np.random.default_rng(seed)
    x = np.zeros(int((sec + .4) * SR))
    for _ in range(many):
        at = r.beta(1.5, 2.0) * sec
        S.place(x, S.woodblock(r.uniform(330, 760), .1), at, r.uniform(.2, .7) * (1 - .6 * at / sec))
    return S.reverb(x, 1.8, .35), -7


def dab():
    n = int(.12 * SR)
    p = []
    for k in range(3):
        p.append((k * .13, S.bandpass(noise(n), 1500, 5000) * np.sin(np.linspace(0, np.pi, n)), .5))
    for k, m in enumerate((86, 90, 93, 98)):
        p.append((.12 + k * .06, S.glock(S.midi_hz(m), .9), .4))
    return S.reverb(mix(1.5, p), 1.6, .3), -9


def jar():
    return S.reverb(mix(1.2, [(0, S.modal(1850, .5, [1, 2.4, 4.1], [1, .4, .2], [.12, .06, .03]), .8), (.07, S.modal(2100, .8, [1, 2.7, 5.1], [1, .5, .2], [.3, .1, .05]), .6)]), 1.2, .2), -9


def shine():
    p = [(k * .045, S.glock(S.midi_hz(74 + [0, 4, 7, 12, 16, 19, 24][k]), 1.2), .5) for k in range(7)]
    return S.reverb(mix(2.0, p), 2.0, .35), -9


def pop():
    n = int(.12 * SR)
    t = np.arange(n) / SR
    return S.reverb(mix(.4, [(0, np.sin(2 * np.pi * (260 + 2400 * t) * t) * np.exp(-t / .03), 1), (0, noise(n) * np.exp(-t / .004), .4)]), .6, .12), -5


def slide():
    n = int(1.1 * SR)
    t = np.arange(n) / SR
    x = S.bandpass(noise(n), 400, 2200) * np.clip(t / .1, 0, 1) * np.clip((1.1 - t) / .15, 0, 1) * (.6 + .4 * np.sin(2 * np.pi * 11 * t))
    return S.reverb(mix(1.3, [(0, x / np.max(np.abs(x)), .6), (0, S.slide_whistle(1.0, 1500, 420), .7)]), .8, .15), -6


def flap():
    return S.reverb(mix(.8, [(0, S.woodblock(260, .2), 1), (.16, S.woodblock(230, .2), .6), (.29, S.woodblock(245, .2), .35), (.38, S.woodblock(238, .2), .2)]), .7, .15), -6


def cuckoo():
    p = []
    for i, m in enumerate((81, 77, 81, 77)):
        n = int(.24 * SR)
        t = np.arange(n) / SR
        y = (np.sin(2 * np.pi * S.midi_hz(m) * t) + .25 * np.sin(4 * np.pi * S.midi_hz(m) * t)) * np.clip(t / .02, 0, 1) * np.clip((.24 - t) / .06, 0, 1)
        p.append((i * .3 + (.12 if i > 1 else 0), y, .8))
        p.append((i * .3 + (.12 if i > 1 else 0), S.woodblock(700, .1), .4))
    return S.reverb(mix(1.7, p), 1.0, .2), -6


def swing():
    n = int(.8 * SR)
    t = np.arange(n) / SR
    f = 210 + 90 * np.sin(np.pi * t / .8) + 25 * np.sign(np.sin(2 * np.pi * 23 * t))
    x = (2 * ((np.cumsum(f) / SR) % 1) - 1) * np.sin(np.linspace(0, np.pi, n)) * .5
    return S.reverb(mix(1.2, [(0, S.bandpass(x, 300, 2400), 1), (.8, S.woodblock(180, .25), 1.2)]), .8, .18), -7


def flump():
    n = int(.6 * SR)
    t = np.arange(n) / SR
    x = S.lowpass(noise(n), 420) * np.exp(-t / .10) * 4 + np.sin(2 * np.pi * (110 - 70 * t) * t) * np.exp(-t / .09) * 2
    return S.reverb(mix(1.0, [(0, x, 1), (.02, S.bandpass(noise(n), 1200, 5000) * np.exp(-t / .16), .25)]), .7, .12), -4


def sew():
    p = []
    for k in range(26):
        p.append((k * .055, S.woodblock(1150 if k % 2 else 930, .05), .6))
    p.append((1.5, S.glock(S.midi_hz(93), 1.0), .6))
    return S.reverb(mix(2.4, p), .8, .15), -9


def tug():
    n = int(.5 * SR)
    t = np.arange(n) / SR
    x = S.bandpass(noise(n), 500, 3500) * np.sin(np.linspace(0, np.pi, n)) ** .6
    return S.reverb(mix(.8, [(0, x / np.max(np.abs(x)), .7), (.36, S.woodblock(520, .12), .8), (.42, S.woodblock(610, .12), .7)]), .7, .12), -7


def wobble():
    n = int(.5 * SR)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * (330 + 60 * np.sin(2 * np.pi * 9 * t)) * t) * np.exp(-t / .18)
    return S.reverb(mix(.7, [(0, x, .8), (0, S.modal(880, .4, [1, 1.52], [1, .4], [.1, .06]), .5)]), .6, .12), -10


def plop():
    n = int(.3 * SR)
    t = np.arange(n) / SR
    x = S.lowpass(noise(n), 1400) * np.exp(-t / .035) * 2 + np.sin(2 * np.pi * (190 - 260 * t) * t) * np.exp(-t / .06)
    return S.reverb(mix(.5, [(0, x, 1)]), .5, .1), -5


def coach():
    """Four hooves and four gold wheels on paving; 2.4 s, loops."""
    sec = 2.4
    x = np.zeros(int(sec * SR))
    for k in range(16):
        for f, o in ((520, 0), (430, .055)):
            y = S.woodblock(f + (k % 4) * 18, .1)
            i = int((k * .15 + o) * SR)
            np.add.at(x, (i + np.arange(len(y))) % len(x), y * (.6 if k % 2 else .8))
    f = np.fft.rfftfreq(len(x), 1 / SR)
    r = np.fft.irfft(np.fft.rfft(noise(len(x))) * np.exp(-((np.log2(np.maximum(f, 1)) - 7.6) / 1.1) ** 2), len(x))
    x += r / np.max(np.abs(r)) * .4
    for at in (.3, 1.5):
        y = S.glock(S.midi_hz(98), .5)
        np.add.at(x, (int(at * SR) + np.arange(len(y))) % len(x), y * .12)
    return x, -10


def bell():
    return S.reverb(mix(3.5, [(0, S.modal(S.midi_hz(74), 3.2, [1, 2.0, 2.4, 3.0, 4.5], [1, .6, .4, .3, .15], [1.4, .8, .6, .4, .2]), 1)]), 2.2, .3), -8


def grace():
    """What is round Celestia: one chord, all the way up, that never quite gets anywhere."""
    sec = 14.0
    t = S.t_axis(sec)
    x = np.zeros(len(t))
    r = np.random.default_rng(3)
    for m, a, inn in ((38, .9, 0), (50, .8, 0), (57, .7, .5), (62, .7, 1), (66, .55, 2), (69, .5, 3), (74, .45, 4), (78, .35, 5), (81, .28, 6), (88, .16, 7)):
        for d in (-.5, .4):
            x += a * np.sin(2 * np.pi * (S.midi_hz(m) + d) * t + r.uniform(0, 6)) * np.clip((t - inn * .35) / 1.6, 0, 1) * (.8 + .2 * np.sin(2 * np.pi * r.uniform(.1, .25) * t))
    x *= np.clip((sec - t) / 3.5, 0, 1)
    return S.reverb(x, 3.0, .4), -11


def moon():
    """Luna: two low notes and a cricket."""
    p = [(0, strings(50, 3.0, 700, .9), .8), (0, strings(53, 3.0, 700, 1.2), .6), (3.0, strings(48, 3.4, 700, .9), .8), (3.0, strings(55, 3.4, 700, 1.2), .5)]
    for k in range(9):
        n = int(.05 * SR)
        c = np.sin(2 * np.pi * 4300 * np.arange(n) / SR) * np.sin(np.linspace(0, np.pi, n))
        for j in range(3):
            p.append((.8 + k * .72 + j * .07, c, .05))
    return S.reverb(S.fade_tail(mix(7.4, p), 1.5), 2.6, .4), -11


def bed():
    """Evening on a mountain: the falls a long way down, crickets, a fountain."""
    sec = 40
    n = sec * SR
    f = np.fft.rfftfreq(n, 1 / SR)

    def band(lo, hi):
        y = np.fft.irfft(np.fft.rfft(noise(n)) * np.exp(-((np.log2(np.maximum(f, 1)) - np.log2((lo * hi) ** .5)) / (np.log2(hi / lo) / 2)) ** 2), n)
        return y / np.max(np.abs(y))
    t = np.arange(n) / SR
    w = 2 * np.pi / sec
    x = .7 * band(90, 420) * (.8 + .2 * np.sin(2 * w * t)) + .16 * band(1400, 5200) * (.7 + .3 * np.sin(5 * w * t))
    r = np.random.default_rng(8)
    for v in range(3):
        fr = r.uniform(3700, 4700)
        for k in range(int(sec / .8)):
            if r.random() < .3:
                continue
            for j in range(4):
                m = int(.035 * SR)
                y = np.sin(2 * np.pi * fr * np.arange(m) / SR) * np.sin(np.linspace(0, np.pi, m))
                np.add.at(x, (int((k * .8 + v * .27 + j * .055) * SR) + np.arange(m)) % n, y * .03)
    return x, -15


def write(name, x, db, folder=OUT):
    os.makedirs(folder, exist_ok=True)
    x = S.peak_norm(np.asarray(x, float), db)
    path = os.path.join(folder, name + ".wav")
    wavfile.write(path, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    print("%-18s %5.2f s  rms %.1f dB" % (name, len(x) / SR, 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)))
    return path


def ogg(path):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-c:a", "libvorbis", "-q:a", "5", path[:-4] + ".ogg"], check=True, stdin=subprocess.DEVNULL)
    os.remove(path)


w, db = waltz()
ogg(write("waltz", w, db))
ogg(write("waltz_far", *far(w)))
for k in ("up", "down", "left", "right", "laugh"):
    write("copy_" + k, *copy_note(k))
for fn in (scratch, hush, fanfare, claps, dab, jar, shine, pop, slide, flap, cuckoo, swing, flump, sew, tug, wobble, plop, coach, bell, grace, moon):
    write(fn.__name__, *fn())
ogg(write("bed_gala", *bed(), folder=os.path.join(AUDIO, "ambient")))
