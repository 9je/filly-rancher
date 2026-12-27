#!/usr/bin/env python3
"""Las Pegasus (game/world/las_pegasus.gd): its tunes and its sounds, all synthesized.

usage: python3 tools/synth/vegas_sfx.py  -> assets/audio/ambient/bed_vegas.ogg, assets/audio/scenes/vegas/*

lounge   16 bars of shuffle at 112, walking bass, brushes, a tremolo guitar and an organ: the hall
galop    16 bars at 152: the show
wild     16 bars at 168, all of it: the Yonder
burner ding hat hop win lose swoop grab splash gasp claps laugh chain clank rush flash psst buzz crash dark hum pop zap tick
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
OUT = os.path.join(AUDIO, "scenes", "vegas")
rng = np.random.default_rng(1977)


def noise(n):
    return rng.standard_normal(n)


def env(n, a, d):
    t = np.arange(n) / SR
    return np.clip(t / a, 0, 1) * np.exp(-np.maximum(t - a, 0) / d)


def add(x, y, at, g=1.0):
    """Into a loop: what hangs over the end comes in at the front."""
    i = int(at * SR)
    np.add.at(x, (i + np.arange(len(y))) % len(x), y * g)


def bass(m, sec):
    n = int((sec + .08) * SR)
    t = np.arange(n) / SR
    f = S.midi_hz(m)
    x = np.sin(2 * np.pi * f * t) + .5 * np.sin(4 * np.pi * f * t) * np.exp(-t / .12) + .22 * np.sin(6 * np.pi * f * t) * np.exp(-t / .06)
    return x * env(n, .006, sec * .8) * np.clip((sec + .08 - t) / .05, 0, 1)


def twang(m, sec, bright=.55):
    """A guitar with its tremolo on."""
    y = S.pluck(S.midi_hz(m), sec + .5, bright, int(m))
    t = np.arange(len(y)) / SR
    return y * (1 - .35 * (.5 + .5 * np.sin(2 * np.pi * 6.2 * t)))


def organ(m, sec):
    n = int((sec + .05) * SR)
    t = np.arange(n) / SR
    f = S.midi_hz(m)
    vib = 1 + .003 * np.sin(2 * np.pi * 6.4 * t)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    x = np.sin(ph) + .6 * np.sin(2 * ph) + .35 * np.sin(3 * ph) + .25 * np.sin(4 * ph) + .12 * np.sin(8 * ph)
    return x / 2.3 * np.clip(t / .008, 0, 1) * np.clip((sec + .05 - t) / .05, 0, 1)


def brass(m, sec, bright=2300):
    n = int((sec + .1) * SR)
    t = np.arange(n) / SR
    f = S.midi_hz(m)
    x = np.zeros(n)
    for d in (-.004, 0, .0045):
        ph = np.cumsum(f * (1 + d) * (1 - .03 * np.exp(-t / .03))) / SR + d * 50
        x += 2 * (ph % 1) - 1
    return S.lowpass(x, bright) / 3 * np.clip(t / .025, 0, 1) * (.75 + .25 * np.exp(-t / .1)) * np.clip((sec + .1 - t) / .1, 0, 1)


def kick():
    n = int(.22 * SR)
    t = np.arange(n) / SR
    return np.sin(2 * np.pi * np.cumsum(48 + 80 * np.exp(-t / .025)) / SR) * env(n, .002, .07)


def snare(soft=1.0):
    n = int(.2 * SR)
    return (S.bandpass(noise(n), 900, 7000) * env(n, .003 * (1 + 4 * soft), .06) * .7 + np.sin(2 * np.pi * 190 * np.arange(n) / SR) * env(n, .001, .03) * .4 * (1 - soft * .6))


def hat(sec=.05):
    n = int((sec * 4) * SR)
    return S.highpass(noise(n), 7000) * env(n, .001, sec)


def song(bpm, bars, chords, lead, shuffle, style):
    beat = 60.0 / bpm
    off = beat * (2 / 3 if shuffle else .5)
    x = np.zeros(int(bars * 4 * beat * SR))
    for b in range(bars):
        root, kind = chords[b % len(chords)]
        third = 3 if kind == "m" else 4
        tones = [0, third, 7, 9 if kind != "m" else 10]
        t0 = b * 4 * beat
        walk = [0, third, 7, tones[3]] if b % 2 == 0 else [12, tones[3], 7, third]
        nxt = chords[(b + 1) % len(chords)][0]
        if style == "galop":
            walk = [0, 7, 0, 7]
        for k in range(4):
            add(x, bass(36 + root + walk[k], beat * .9), t0 + k * beat, .55)
        add(x, bass(36 + nxt - 1, beat * .3), t0 + 3 * beat + off, .3)
        for k in range(4):
            add(x, hat(.05 if k % 2 else .025), t0 + k * beat, .11)
            add(x, hat(.02), t0 + k * beat + off, .08)
            if k % 2:
                add(x, snare(1.0 if style == "lounge" else .2), t0 + k * beat, .24 if style == "lounge" else .34)
            elif style != "lounge" or k == 0:
                add(x, kick(), t0 + k * beat, .5)
            if style == "galop":
                add(x, organ(60 + root + third, beat * .22), t0 + k * beat + off, .10)
                add(x, organ(60 + root + 7, beat * .22), t0 + k * beat + off, .10)
        if style == "lounge":
            for j, n_ in enumerate([0, third, 7, 9]):
                add(x, organ(60 + (root + n_) % 12, beat * 1.4), t0 + off, .045)
                add(x, organ(60 + (root + n_) % 12, beat * .5), t0 + 2 * beat + off, .05)
        if style == "wild":
            for n_ in (0, 7, 12):
                for k in range(8):
                    add(x, brass(48 + root + n_, beat * .3, 1500), t0 + k * beat / 2, .05)
    voice = {"lounge": twang, "galop": lambda m, s: brass(m, s, 3200) * .8, "wild": lambda m, s: brass(m, s, 3600)}[style]
    for at, m, sec in lead:
        # An offbeat is where the shuffle has it.
        whole = np.floor(at)
        t = (whole + (off / beat if at - whole > .4 else at - whole)) * beat
        add(x, voice(m, sec * beat), t, .34)
    n = int(.4 * SR)
    wet = S.reverb(np.concatenate([x[-n:], x]), .9, .14)[n:len(x) + n]
    return np.tanh(wet * 1.1)


def riff(cells, bars):
    """cells: one list of (beat, midi, long) a bar."""
    out = []
    for b in range(bars):
        for at, m, sec in cells[b % len(cells)]:
            out.append((b * 4 + at, m, sec))
    return out


C = 0
LOUNGE = [(9, ""), (9, ""), (6, "m"), (6, "m"), (2, ""), (2, ""), (4, ""), (4, ""), (9, ""), (1, "m"), (2, ""), (3, ""), (9, ""), (4, ""), (9, ""), (4, "")]
LOUNGE_LEAD = [[(0, 69, 1), (1, 73, .5), (1.5, 76, 1.5), (3.5, 78, .5)], [(0, 76, 2), (2.5, 73, .5), (3, 71, 1)], [(0, 69, 1), (1.5, 66, .5), (2, 69, 1), (3.5, 71, .5)], [(0, 73, 3)],
               [(0, 74, 1), (1, 78, .5), (1.5, 81, 1.5), (3.5, 78, .5)], [(0, 74, 1.5), (2, 73, .5), (2.5, 71, 1)], [(0, 71, .5), (.5, 74, .5), (1.5, 76, .5), (2, 80, 1.5)], [(0, 76, 2), (3, 75, .5), (3.5, 76, .5)],
               [(0, 81, 1), (1, 80, .5), (1.5, 78, 1), (3, 76, 1)], [(0, 73, 1.5), (2, 76, 1.5)], [(0, 78, 1), (1.5, 74, .5), (2, 71, 1.5)], [(0, 75, 1), (1.5, 78, .5), (2, 81, 1.5)],
               [(0, 76, 1), (1.5, 73, .5), (2, 69, 1)], [(0, 71, 1), (1, 73, .5), (1.5, 74, .5), (2, 71, 1)], [(0, 69, 1), (2, 57, .5), (2.5, 61, .5), (3, 64, .5), (3.5, 67, .5)], []]
GALOP = [(5, ""), (5, ""), (0, ""), (0, ""), (0, ""), (0, ""), (5, ""), (5, ""), (5, ""), (5, ""), (10, ""), (10, ""), (10, ""), (5, ""), (0, ""), (5, "")]
GALOP_LEAD = [[(0, 77, .5), (.5, 81, .5), (1, 84, .5), (1.5, 81, .5), (2, 77, 1), (3, 72, 1)], [(0, 77, .5), (.5, 76, .5), (1, 77, .5), (1.5, 79, .5), (2, 81, 2)],
              [(0, 79, .5), (.5, 82, .5), (1, 84, .5), (1.5, 82, .5), (2, 79, 1), (3, 76, 1)], [(0, 79, .5), (.5, 78, .5), (1, 79, .5), (1.5, 81, .5), (2, 82, 2)]]
WILD = [(4, "m"), (4, "m"), (0, ""), (2, ""), (4, "m"), (4, "m"), (0, ""), (11, "")]
WILD_LEAD = [[(0, 76, 1.5), (1.5, 79, 1), (2.5, 83, 1.5)], [(0, 81, .5), (.5, 79, .5), (1, 78, .5), (1.5, 76, 2)], [(0, 79, 1), (1, 83, 1), (2, 88, 2)], [(0, 86, 1.5), (1.5, 81, .5), (2, 78, 2)],
             [(0, 76, .5), (.5, 76, .5), (1, 79, .5), (1.5, 83, 2.5)], [(0, 81, .5), (.5, 83, .5), (1, 81, .5), (1.5, 79, 2)], [(0, 84, 1), (1, 83, 1), (2, 79, 2)], [(0, 78, 1), (1, 81, 1), (2, 83, 1), (3, 87, 1)]]


def burner():
    n = int(1.5 * SR)
    t = np.arange(n) / SR
    return (S.lowpass(noise(n), 700) * 1.6 + S.bandpass(noise(n), 900, 3000) * .3) * np.clip(t / .09, 0, 1) * np.clip((1.5 - t) / .5, 0, 1), -5


def ding():
    return S.glock(S.midi_hz(88), .9) + S.glock(S.midi_hz(95), .9) * .5, -8


def hat_():
    n = int(.18 * SR)
    return S.lowpass(noise(n), 900) * env(n, .002, .035) + S.woodblock(420, .18)[:n] * .3, -7


def hop():
    n = int(.34 * SR)
    t = np.arange(n) / SR
    return np.sin(2 * np.pi * np.cumsum(900 + 1900 * t / .34) / SR) * env(n, .01, .12) + S.highpass(noise(n), 6000) * env(n, .003, .05) * .3, -9


def chord(ms, gap, voice):
    x = np.zeros(int((len(ms) * gap + 1.0) * SR))
    for i, m in enumerate(ms):
        S.place(x, voice(m), i * gap)
    return x


def win():
    return chord([72, 76, 79, 84, 88], .09, lambda m: brass(m, .5) + S.glock(S.midi_hz(m + 12), .6)[:int(.6 * SR)] * .5), -6


def lose():
    return chord([63, 62, 61, 60], .22, lambda m: brass(m - 5, .26, 1300)), -8


def swoop():
    n = int(.7 * SR)
    t = np.arange(n) / SR
    x = noise(n)
    return S.bandpass(x, 250, 900) * np.sin(np.pi * t / .7) ** 2 + S.bandpass(x, 900, 2600) * np.sin(np.pi * t / .7) ** 6 * .7, -8


def grab():
    n = int(.2 * SR)
    return S.bandpass(noise(n), 300, 2500) * env(n, .001, .02) + S.woodblock(640, .2)[:n] * .7, -6


def splash():
    n = int(1.6 * SR)
    x = S.lowpass(noise(n), 2600) * env(n, .01, .28) * 1.4 + S.bandpass(noise(n), 2500, 8000) * env(n, .06, .4) * .5
    for k in range(26):
        f = rng.uniform(500, 1700)
        m = int(.06 * SR)
        t = np.arange(m) / SR
        S.place(x, np.sin(2 * np.pi * f * (t + 5 * t * t)) * env(m, .004, .02), rng.uniform(.15, 1.3), .2)
    return x, -3


def crowd(n, lo, hi, parts, sec, make):
    x = np.zeros(n)
    for _ in range(parts):
        S.place(x, make(rng.uniform(lo, hi)), rng.uniform(0, sec), rng.uniform(.3, 1))
    return x


def gasp():
    n = int(.9 * SR)
    t = np.arange(n) / SR
    return S.bandpass(noise(n), 700, 3400) * np.clip(t / .35, 0, 1) ** 2 * np.clip((.62 - t) / .08, 0, 1), -9


def claps():
    n = int(3.0 * SR)

    def one(f):
        m = int(.05 * SR)
        return S.bandpass(noise(m), f, f * 2.4) * env(m, .001, .012)
    x = crowd(n, 500, 1300, 420, 2.6, one)
    t = np.arange(n) / SR
    return x * np.clip(t / .15, 0, 1) * np.clip((3 - t) / 1.4, 0, 1), -6


def laugh():
    n = int(1.8 * SR)
    x = np.zeros(n)
    for p in range(14):
        f0 = rng.uniform(230, 620)
        t0 = rng.uniform(0, .4)
        for k in range(rng.integers(4, 8)):
            m = int(.11 * SR)
            t = np.arange(m) / SR
            y = np.sign(np.sin(2 * np.pi * np.cumsum(f0 * (1.15 - k * .05) * (1 - t)) / SR)) * np.sin(np.pi * t / .11)
            S.place(x, S.bandpass(y, 500, 2200), t0 + k * .15, .5)
    return x, -9


def chain():
    n = int(1.2 * SR)
    x = np.zeros(n)
    for k in range(8):
        add(x, S.woodblock(300 + 40 * (k % 2), .1), k * .15, .8)
    return x, -9


def clank():
    n = int(1.1 * SR)
    x = S.modal(210, 1.1, [1, 2.3, 3.9, 5.2], [1, .7, .5, .3], [.3, .2, .12, .08])[:n]
    x[:int(.03 * SR)] += noise(int(.03 * SR)) * .5
    return x, -3


def rush():
    n = int(3.0 * SR)
    t = np.arange(n) / SR
    f = np.fft.rfftfreq(n, 1 / SR)
    s = np.fft.rfft(noise(n)) * np.exp(-((np.log2(np.maximum(f, 1)) - 9.3) / 1.1) ** 2)
    x = np.fft.irfft(s, n)
    return x * (1 + .25 * np.sin(2 * np.pi * t * 2 / 3)), -7


def flash():
    n = int(.5 * SR)
    t = np.arange(n) / SR
    return S.highpass(noise(n), 2500) * env(n, .001, .05) + np.sin(2 * np.pi * np.cumsum(3000 + 9000 * t) / SR) * env(n, .05, .15) * .15, -6


def psst():
    n = int(.42 * SR)
    t = np.arange(n) / SR
    return S.bandpass(noise(n), 3800, 9000) * np.clip((t - .03) / .05, 0, 1) * np.clip((.42 - t) / .1, 0, 1) + S.lowpass(noise(n), 1500) * env(n, .001, .008), -11


def buzz():
    n = int(.4 * SR)
    t = np.arange(n) / SR
    x = np.sign(np.sin(2 * np.pi * 118 * t)) * .6 + noise(n) * .12
    return S.bandpass(x, 300, 3000) * np.clip(t / .01, 0, 1) * np.clip((.4 - t) / .05, 0, 1), -12


def crash():
    n = int(2.4 * SR)
    x = S.lowpass(noise(n), 260) * env(n, .004, .4) * 3 + S.bandpass(noise(n), 400, 4000) * env(n, .004, .16)
    for k in range(18):
        S.place(x, S.modal(rng.uniform(300, 1500), .5, [1, 2.7], [1, .4], [.12, .05]), rng.uniform(.05, 1.4), rng.uniform(.05, .3))
    return x, -1


def dark():
    n = int(2.6 * SR)
    t = np.arange(n) / SR
    f = 210 * np.exp(-t / .8) + 18
    ph = np.cumsum(f) / SR
    return S.lowpass(2 * (ph % 1) - 1, 1100) * np.clip(t / .01, 0, 1) * np.clip((2.6 - t) / .9, 0, 1), -5


def hum():
    n = int(2.0 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for k, a in ((60, 1), (120, .7), (180, .25), (240, .3), (360, .12), (720, .05)):
        x += a * np.sin(2 * np.pi * k * t + k)
    return x * (1 + .12 * np.sin(2 * np.pi * t * 1.5)), -12


def pop():
    n = int(.12 * SR)
    t = np.arange(n) / SR
    return np.sin(2 * np.pi * np.cumsum(420 + 700 * np.exp(-t / .012)) / SR) * env(n, .001, .025), -7


def zap():
    n = int(.5 * SR)
    t = np.arange(n) / SR
    g = (np.sin(2 * np.pi * 37 * t) + np.sin(2 * np.pi * 61 * t) > .3).astype(float)
    return S.bandpass(noise(n), 1500, 8000) * g * env(n, .002, .2) + np.sign(np.sin(2 * np.pi * 100 * t)) * g * env(n, .002, .15) * .3, -8


def tick():
    return S.woodblock(1500, .06), -10


def bed():
    """Air a long way down, a great many ponies a long way off, and now and then a bell of some machine."""
    sec = 24
    n = sec * SR
    t = np.arange(n) / SR
    f = np.fft.rfftfreq(n, 1 / SR)

    def band(lo, hi):
        s = np.fft.rfft(noise(n)) * ((f > lo) & (f < hi))
        y = np.fft.irfft(s, n)
        return y / np.std(y)
    x = .5 * band(80, 500) * (1 + .2 * np.sin(2 * np.pi * t / 12)) + .10 * band(500, 1700) * (1 + .4 * np.sin(2 * np.pi * t / 6))
    for k in range(16):
        add(x, S.glock(S.midi_hz(int(rng.choice([81, 84, 88, 91, 93]))), .8), rng.uniform(0, sec), rng.uniform(.05, .14))
    return x, -15.2


def write(name, x, db, folder=OUT):
    os.makedirs(folder, exist_ok=True)
    x = S.peak_norm(np.asarray(x, float), db)
    path = os.path.join(folder, name + ".wav")
    wavfile.write(path, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    print("%-10s %5.2f s  rms %.1f dB" % (name, len(x) / SR, 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)))
    return path


def ogg(path):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-c:a", "libvorbis", "-q:a", "5", path[:-4] + ".ogg"], check=True, stdin=subprocess.DEVNULL)
    os.remove(path)


ogg(write("lounge", song(112, 16, LOUNGE, riff(LOUNGE_LEAD, 16), True, "lounge"), -5))
ogg(write("galop", song(152, 16, GALOP, riff(GALOP_LEAD, 16), False, "galop"), -4))
ogg(write("wild", song(168, 16, WILD, riff(WILD_LEAD, 16), False, "wild"), -3))
for fn in (burner, ding, hop, win, lose, swoop, grab, splash, gasp, claps, laugh, chain, clank, rush, flash, psst, buzz, crash, dark, hum, pop, zap, tick):
    write(fn.__name__, *fn())
write("hat", *hat_())
ogg(write("bed_vegas", *bed(), folder=os.path.join(AUDIO, "ambient")))
