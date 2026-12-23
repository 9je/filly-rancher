#!/usr/bin/env python3
"""The two other ways into the factory (game/world/sight_invited.gd, sight_broke_in.gd): all synthesized.

usage: python3 tools/synth/sight_sfx.py   -> game/assets/audio/scenes/sight/*

parade    26 s loop: a little town band, oom-pah, for a guest of honor. It is cut dead by the press.
fanfare   three trumpets and a cymbal
ticket    something gold coming down: a glockenspiel run
carpet    a carpet rolling out and flopping flat
lever     a ratchet, a big clunk, a bell
shove     a pony being pushed into a wall
crack     plaster giving, crumbs
burst     the wall goes, and a gust
chute     6 s loop: sliding on sheet metal
stamp     a big rubber stamp on a desk
hum       the Mayor humming to a jar, 6 bars (a loop)
hm        she stops: two notes, up
lamp_on, lamp_off   a big lamp's switch
caught    a squeaky horn
tagged    a tag on a ribbon, tied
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
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "sight")
rng = np.random.default_rng(41)


def noise(n):
    return rng.standard_normal(n)


def unit(x):
    return x / (np.max(np.abs(x)) + 1e-9)


def brass(m, sec, bright=1.0, vib=0.0):
    """A cornet: harmonics that open with the breath."""
    n = int(sec * SR)
    t = np.arange(n) / SR
    env = np.clip(t / 0.025, 0, 1) * np.clip((sec - t) / 0.06, 0, 1) * (0.82 + 0.18 * np.exp(-t * 9))
    f = S.midi_hz(m) * (1 - 0.012 * np.exp(-t * 60)) * (1 + vib * 0.006 * np.sin(2 * np.pi * 5.4 * t) * np.clip(t * 4 - 0.6, 0, 1))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.zeros(n)
    for k in range(1, 12):
        if S.midi_hz(m) * k > 9000:
            break
        x += np.sin(k * ph) * (0.75 / bright) ** (k - 1) * env ** (1 + 0.28 * (k - 1))
    return x


def tuba(m, sec):
    n = int(sec * SR)
    t = np.arange(n) / SR
    ph = 2 * np.pi * S.midi_hz(m) * t
    env = np.clip(t / 0.02, 0, 1) * np.exp(-t * 3.2) * np.clip((sec - t) / 0.05, 0, 1)
    return (np.sin(ph) + 0.55 * np.sin(2 * ph) + 0.28 * np.sin(3 * ph) + 0.12 * np.sin(4 * ph)) * env


def drum(sec=0.22, f=92.0):
    n = int(sec * SR)
    t = np.arange(n) / SR
    return np.sin(2 * np.pi * (f * t + 26 * (1 - np.exp(-t * 30)) / 30)) * np.exp(-t * 17)


def snare(sec=0.12):
    n = int(sec * SR)
    t = np.arange(n) / SR
    return (0.7 * unit(S.bandpass(noise(n), 1500, 8000)) + 0.4 * np.sin(2 * np.pi * 190 * t)) * np.exp(-t * 34)


def cymbal(sec=1.6):
    n = int(sec * SR)
    t = np.arange(n) / SR
    return unit(S.highpass(noise(n), 4200)) * np.exp(-t * 3.6) * np.clip(t / 0.004, 0, 1)


def put(track, clip, at, g=1.0, wrap=False):
    i = int(at * SR)
    if wrap:
        np.add.at(track, (i + np.arange(len(clip))) % len(track), clip * g)
    else:
        m = min(len(clip), len(track) - i)
        if m > 0:
            track[i:i + m] += clip[:m] * g


def parade():
    """Sixteen bars of two in F at 148: the tune a small town would play at anything."""
    q = 60 / 148.0
    bars = 32
    n = int(round(bars * 2 * q * SR))
    x = np.zeros(n)
    chords = ["F", "F", "C", "F", "Bb", "F", "G", "C", "F", "F", "C", "F", "Bb", "F", "C", "F",
              "Bb", "Bb", "F", "F", "C", "C", "F", "F", "Bb", "Bb", "F", "D", "G", "C", "F", "F"]
    root = {"F": 41, "C": 36, "Bb": 46, "G": 43, "D": 38}
    tri = {"F": (60, 65, 69), "C": (60, 64, 67), "Bb": (62, 65, 70), "G": (59, 62, 67), "D": (62, 66, 69)}
    for b, c in enumerate(chords):
        at = b * 2 * q
        put(x, tuba(root[c], q * 0.9), at, 0.62, True)
        put(x, tuba(root[c] + (7 if root[c] < 42 else -5), q * 0.8), at + q, 0.42, True)
        for m in tri[c]:
            for off in (0.5, 1.5):
                put(x, brass(m, q * 0.32, 0.72), at + off * q, 0.085, True)
        put(x, drum(), at, 0.55, True)
        for off in (0.5, 1.0, 1.5):
            put(x, snare(), at + off * q, 0.2 if off != 1.0 else 0.28, True)
        if b % 8 == 0:
            put(x, cymbal(), at, 0.24, True)
        if b % 8 == 7:
            for k in range(6):
                put(x, snare(), at + q + k * q / 6, 0.1 + 0.03 * k, True)
    tune = [(72, 1), (72, .5), (74, .5), (72, 1), (69, 1), (67, 1), (70, 1), (69, 2),
            (74, 1), (74, .5), (77, .5), (72, 1), (69, 1), (71, 1), (74, 1), (72, 2),
            (72, 1), (72, .5), (74, .5), (72, 1), (69, 1), (67, 1), (70, 1), (69, 2),
            (74, 1), (77, 1), (81, 1), (77, 1), (76, .5), (74, .5), (76, 1), (77, 2),
            (74, .5), (77, .5), (82, 1), (81, .5), (79, .5), (77, 1), (72, .5), (77, .5), (81, 1), (79, .5), (77, .5), (72, 1),
            (79, 1), (76, .5), (79, .5), (82, 1), (79, 1), (81, .5), (79, .5), (77, .5), (76, .5), (77, 2),
            (74, .5), (77, .5), (82, 1), (81, .5), (79, .5), (77, 1), (72, .5), (77, .5), (81, 1), (81, .5), (79, .5), (78, 1),
            (79, 1), (83, 1), (84, .5), (82, .5), (79, .5), (76, .5), (77, 1), (72, 1), (77, 1), (0, 1)]
    at = 0.0
    for m, d in tune:
        if m:
            put(x, brass(m, d * q * 0.88, 1.0, 1.0 if d >= 1 else 0.0), at, 0.27, True)
            put(x, brass(m - (3 if (m - 4) % 12 in (1, 3, 6, 8, 10) else 4), d * q * 0.88, 0.8), at, 0.13, True)
            put(x, S.glock(S.midi_hz(m + 12), 0.7), at, 0.09, True)
        at += d * q
    assert abs(at - bars * 2 * q) < 0.01, (at, bars * 2 * q)
    # A room that goes on round the loop.
    y = S.reverb(np.concatenate([x, x]), 0.8, 0.14)
    return y[n:2 * n], -9


def fanfare():
    q = 0.13
    x = np.zeros(int(2.6 * SR))
    for k, (m, d) in enumerate([(72, 1), (72, 1), (72, 1), (77, 2), (72, 1), (77, 1), (81, 5)]):
        at = sum(e[1] for e in [(72, 1), (72, 1), (72, 1), (77, 2), (72, 1), (77, 1), (81, 5)][:k]) * q
        for h, g in ((0, 0.5), (-4 if m != 81 else -4, 0.3), (-9 if m != 72 else -7, 0.26)):
            put(x, brass(m + h, d * q * 0.94, 1.12, 1.0 if d > 3 else 0), at, g)
    put(x, cymbal(1.5), 7 * q, 0.5)
    put(x, drum(0.3, 80), 7 * q, 0.8)
    return S.reverb(x, 1.2, 0.2), -5


def ticket():
    x = np.zeros(int(2.4 * SR))
    for k, m in enumerate((96, 93, 89, 91, 88, 84, 86, 81, 84, 89)):
        put(x, S.glock(S.midi_hz(m), 1.0), 0.13 * k + 0.02 * (k % 3), 0.5 + 0.04 * k)
    return S.reverb(x, 1.4, 0.28), -8


def carpet():
    n = int(1.5 * SR)
    t = np.arange(n) / SR
    roll = unit(S.bandpass(noise(n), 160, 1300)) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * (5 * t + 3.5 * t * t))) ** 3) * np.clip(t / 0.1, 0, 1) * (t < 1.1)
    x = 0.7 * roll
    put(x, drum(0.3, 70), 1.12, 1.1)
    put(x, unit(S.lowpass(noise(int(0.2 * SR)), 900)) * np.exp(-np.arange(int(0.2 * SR)) / SR * 26), 1.12, 0.8)
    return S.reverb(x, 0.5, 0.12), -6


def lever():
    x = np.zeros(int(2.8 * SR))
    for k in range(9):
        put(x, S.woodblock(380 + 34 * k, 0.05), 0.05 + 0.085 * k * (1 - 0.03 * k), 0.35 + 0.05 * k)
        put(x, unit(S.highpass(noise(700), 2500)) * np.exp(-np.arange(700) / 120), 0.05 + 0.085 * k * (1 - 0.03 * k), 0.2)
    at = 0.78
    put(x, drum(0.5, 58), at, 1.4)
    put(x, S.modal(140, 0.9, (1, 2.32, 3.9, 6.1), (1, .7, .5, .3), (.18, .12, .08, .05), noise_click=0.5), at, 0.8)
    for k in range(3):
        put(x, S.modal(1240, 1.4, (1, 2.0, 2.74, 5.4), (1, .5, .4, .2), (.5, .3, .2, .1)), at + 0.16 + 0.17 * k, 0.4)
    return S.reverb(x, 1.6, 0.24), -4


def shove():
    n = int(0.5 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    put(x, drum(0.25, 78), 0.0, 1.0)
    f = 330 + 260 * t / 0.4
    x += 0.3 * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sign(np.sin(2 * np.pi * 34 * t)) * np.exp(-t * 7) * np.clip(t / 0.05, 0, 1)
    x += 0.4 * unit(S.bandpass(noise(n), 500, 3000)) * np.exp(-t * 18)
    return S.reverb(S.lowpass(x, 5200), 0.4, 0.12), -6


def crumbs(x, a, b, count, g):
    for _ in range(count):
        at = a + (b - a) * rng.random() ** 1.7
        k = int(rng.uniform(0.012, 0.05) * SR)
        put(x, unit(S.bandpass(noise(k), 900, 6500)) * np.exp(-np.arange(k) / (k * 0.24)), at, g * rng.uniform(0.2, 1))


def crack():
    x = np.zeros(int(1.0 * SR))
    for at, g in ((0.0, 1.0), (0.05, 0.6), (0.11, 0.8)):
        k = int(0.06 * SR)
        put(x, unit(S.bandpass(noise(k), 700, 7000)) * np.exp(-np.arange(k) / (0.007 * SR)), at, g)
        put(x, S.woodblock(240, 0.07), at, 0.6 * g)
    crumbs(x, 0.12, 0.9, 26, 0.3)
    return S.reverb(x, 0.4, 0.1), -5


def burst():
    n = int(2.2 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    put(x, drum(0.6, 62), 0.0, 1.5)
    x += 1.0 * unit(S.lowpass(noise(n), 2600)) * np.exp(-t * 9)
    crumbs(x, 0.06, 1.7, 70, 0.5)
    whoosh = unit(S.bandpass(noise(n), 260, 1500)) * np.exp(-((t - 0.55) / 0.3) ** 2)
    x += 0.7 * whoosh
    k = int(0.32 * SR)
    u = np.arange(k) / SR
    put(x, np.sin(2 * np.pi * (300 * u + 1500 * u * u)) * np.exp(-u * 6), 0.02, 0.5)
    return S.reverb(x, 0.8, 0.16), -3


def chute():
    sec = 6
    n = sec * SR
    f = np.fft.rfftfreq(n, 1 / SR)

    def band(lo, hi):
        sp = np.fft.rfft(noise(n)) * np.exp(-((np.log2(np.maximum(f, 1)) - np.log2((lo * hi) ** 0.5)) / (np.log2(hi / lo) / 2)) ** 2)
        return unit(np.fft.irfft(sp, n))
    t = np.arange(n) / SR
    w = 2 * np.pi / sec
    x = 0.8 * band(220, 900) * (0.7 + 0.3 * np.sin(5 * w * t)) + 0.35 * band(1400, 4200) * (0.6 + 0.4 * np.sin(7 * w * t + 1)) + 0.5 * band(50, 130)
    for k in range(18):
        put(x, S.modal(170 + 12 * (k % 3), 0.3, (1, 2.7, 4.6), (1, .5, .3), (.06, .04, .03)), k * sec / 18, 0.3, True)
    return x, -9


def stamp():
    x = np.zeros(int(0.8 * SR))
    n = int(0.2 * SR)
    t = np.arange(n) / SR
    put(x, drum(0.3, 74), 0.0, 1.5)
    put(x, unit(S.lowpass(noise(n), 1500)) * np.exp(-t * 45), 0.0, 1.0)
    put(x, S.woodblock(210, 0.12), 0.0, 0.7)
    k = int(0.09 * SR)
    u = np.arange(k) / SR
    put(x, np.sin(2 * np.pi * (240 * u + 3600 * u * u)) * np.sin(np.pi * u / u[-1]), 0.2, 0.28)
    return S.reverb(x, 0.4, 0.12), -3


def hum_note(m, sec, slide_from=None):
    """Lips closed: a rounded tone, breath in it, the pitch never quite still."""
    n = int(sec * SR)
    t = np.arange(n) / SR
    f = np.full(n, S.midi_hz(m))
    if slide_from is not None:
        f = S.midi_hz(m + (slide_from - m) * np.exp(-t / 0.035))
    f = f * (1 + 0.007 * np.sin(2 * np.pi * 5.1 * t) * np.clip(t * 3 - 0.3, 0, 1))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) + 0.42 * np.sin(2 * ph + 0.3) + 0.12 * np.sin(3 * ph) + 0.04 * np.sin(4 * ph)
    env = np.clip(t / 0.05, 0, 1) * np.clip((sec - t) / 0.09, 0, 1)
    return (x + 0.05 * unit(S.bandpass(noise(n), 300, 1800))) * env


def hum():
    """The parade's own tune, slowly, to nopony."""
    q = 0.42
    tune = [(72, 1), (72, .5), (74, .5), (72, 1), (69, 1), (67, 1), (70, 1), (69, 2), (74, 1), (74, .5), (77, .5), (72, 1), (69, 1), (67, 1), (64, 1), (65, 2)]
    n = int(sum(d for _, d in tune) * q * SR)
    x = np.zeros(n)
    at, last = 0.0, None
    for m, d in tune:
        put(x, hum_note(m - 5, d * q * 0.96, last), at, 0.6)
        last = m - 5
        at += d * q
    y = S.reverb(np.concatenate([x, x]), 1.6, 0.26)
    return y[n:2 * n], -8


def hm():
    x = np.zeros(int(0.7 * SR))
    put(x, hum_note(64, 0.16), 0.0, 0.8)
    put(x, hum_note(71, 0.34, 66), 0.2, 1.0)
    return S.reverb(x, 1.0, 0.2), -5


def lamp(on):
    x = np.zeros(int((1.0 if on else 0.5) * SR))
    put(x, S.modal(210 if on else 150, 0.5, (1, 2.4, 4.2), (1, .7, .4), (.07, .05, .03), noise_click=0.8), 0.0, 1.0)
    if on:
        n = int(0.8 * SR)
        t = np.arange(n) / SR
        put(x, unit(np.sign(np.sin(2 * np.pi * 100 * t)) * 0.5 + np.sin(2 * np.pi * 200 * t)) * np.exp(-t * 6), 0.03, 0.14)
    return S.reverb(x, 0.9, 0.25), -8


def caught():
    x = np.zeros(int(0.9 * SR))
    for at, d in ((0.0, 0.13), (0.17, 0.34)):
        n = int(d * SR)
        t = np.arange(n) / SR
        f = 370 * (1 + 0.12 * np.exp(-t * 40)) * (1 - 0.1 * t / d)
        ph = 2 * np.pi * np.cumsum(f) / SR
        y = np.tanh(2.6 * (np.sin(ph) + 0.6 * np.sin(2 * ph) + 0.4 * np.sin(3 * ph)))
        put(x, S.bandpass(y, 350, 2600) * np.clip(t / 0.01, 0, 1) * np.clip((d - t) / 0.05, 0, 1), at, 1.0)
    return S.reverb(x, 0.4, 0.1), -6


def tagged():
    x = np.zeros(int(0.9 * SR))
    n = int(0.2 * SR)
    t = np.arange(n) / SR
    put(x, unit(S.bandpass(noise(n), 1800, 7000)) * np.sin(np.pi * t / t[-1]) ** 2, 0.0, 0.35)
    put(x, unit(S.bandpass(noise(n), 1800, 7000)) * np.sin(np.pi * t / t[-1]) ** 2, 0.17, 0.4)
    put(x, S.glock(S.midi_hz(88), 0.6), 0.34, 0.8)
    return S.reverb(x, 0.6, 0.16), -9


def write(name, x, db, ogg=False):
    os.makedirs(OUT, exist_ok=True)
    x = S.peak_norm(np.asarray(x, float), db)
    path = os.path.join(OUT, name + ".wav")
    wavfile.write(path, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    print("%-9s %5.2f s  rms %.1f dB" % (name, len(x) / SR, 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)))
    if ogg:
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-c:a", "libvorbis", "-q:a", "4", path[:-3] + "ogg"], check=True)
        os.remove(path)


write("parade", *parade(), ogg=True)
write("fanfare", *fanfare())
write("ticket", *ticket())
write("carpet", *carpet())
write("lever", *lever())
write("shove", *shove())
write("crack", *crack())
write("burst", *burst())
write("chute", *chute(), ogg=True)
write("stamp", *stamp())
write("hum", *hum(), ogg=True)
write("hm", *hm())
write("lamp_on", *lamp(True))
write("lamp_off", *lamp(False))
write("caught", *caught())
write("tagged", *tagged())
