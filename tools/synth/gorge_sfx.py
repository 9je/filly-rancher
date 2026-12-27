#!/usr/bin/env python3
"""Ghastly Gorge (game/world/gorge_*.gd): its sounds, all synthesized.

usage: python3 tools/synth/gorge_sfx.py  -> assets/audio/ambient/bed_ghastly_gorge.ogg, scenes/gorge/*.wav

bed       48 s loop: wind over the top of a deep crack, water below, and twice something breathing out
rumble    grit coming off the wall, and what moves behind it (the warning: it is always there first)
lunge     twelve meters of eel, out of a hole
snap      its teeth, on nothing
gulp      and on you: shut, and a hum of thought
spit      ptoo
wind_warn the whistle before the wind; wind: the wind
howl      the whole gorge, once
prick     a thorn
crack     rock letting go
slide     a hillside on its way (9 s)
mother    the big one
go, tick, cheer, push, free, egg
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
OUT = os.path.join(AUDIO, "scenes", "gorge")
rng = np.random.default_rng(58)


def noise(n):
    return rng.standard_normal(n)


def unit(x):
    return x / (np.max(np.abs(x)) + 1e-9)


def axis(sec):
    n = int(sec * SR)
    return n, np.arange(n) / SR


def swell(t, up, hold, down):
    return np.interp(t, [0, up, up + hold, up + hold + down], [0, 1, 1, 0]) ** 1.4


def sweep(f):
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def throat(f, t, wob=0.03, seed=1):
    """A big wet throat: a buzzing low tone with two moving formants."""
    r = np.random.default_rng(seed)
    f = f * (1 + wob * np.sin(2 * np.pi * r.uniform(17, 24) * t))
    p = np.cumsum(f) / SR
    x = sum(np.sin(2 * np.pi * k * p + k) / k ** .8 for k in range(1, 15))
    return unit(S.bandpass(x, 90, 420)) + .6 * unit(S.bandpass(x, 600, 1500))


def pebbles(sec, count, lo=900, hi=3200, seed=3):
    r = np.random.default_rng(seed)
    n, _ = axis(sec)
    x = np.zeros(n)
    for _i in range(count):
        at = r.uniform(0, sec * .85)
        k = int(r.uniform(.02, .06) * SR)
        t = np.arange(k) / SR
        y = np.sin(2 * np.pi * r.uniform(lo, hi) * t) * np.exp(-t / .008) + .5 * r.standard_normal(k) * np.exp(-t / .004)
        a = int(at * SR)
        b = min(n, a + k)
        x[a:b] += y[:b - a] * r.uniform(.2, 1)
    return x


def rumble():
    n, t = axis(1.35)
    low = unit(S.lowpass(noise(n), 95)) * (.7 + .3 * np.sin(2 * np.pi * 11 * t))
    x = low * swell(t, .5, .5, .35) + .35 * unit(pebbles(1.35, 26)) * swell(t, .15, .8, .4)
    x += .35 * throat(np.interp(t, [0, 1.35], [48, 66]), t) * swell(t, .7, .4, .25)
    return S.reverb(x, .9, .2), -4


def lunge(i):
    n, t = axis(.95)
    hiss = unit(S.bandpass(noise(n), 700, 5200)) * np.exp(-((t - .07) / .10) ** 2)
    roar = throat(np.interp(t, [0, .12, .5, .95], [95, 210 + 25 * i, 140, 70]), t, .06, i) * np.exp(-t / .28) * np.clip(t / .02, 0, 1)
    body = unit(S.lowpass(noise(n), 160)) * np.exp(-t / .12)
    return S.reverb(roar + .8 * hiss + .8 * body, 1.1, .22), -2


def snap(i):
    n, t = axis(.4)
    x = np.zeros(n)
    for at, g in ((.0, 1), (.012, .6), (.021, .4)):
        s = np.clip(t - at, 0, None)
        on = t >= at
        x += g * on * (np.sin(2 * np.pi * (1250 + 160 * i) * s) * np.exp(-s / .010) + .6 * np.sin(2 * np.pi * (410 + 30 * i) * s) * np.exp(-s / .03))
    x += .7 * unit(S.lowpass(noise(n), 300)) * np.exp(-t / .03)
    return S.reverb(x, .7, .22), -4


def gulp():
    n, t = axis(1.15)
    shut = unit(S.lowpass(noise(n), 260)) * np.exp(-t / .05)
    swallow = np.zeros(n)
    k = int(.22 * SR)
    s = np.arange(k) / SR
    S.place(swallow, sweep(np.interp(s, [0, .22], [320, 95])) * np.sin(np.pi * s / .22), .14)
    hum = throat(np.interp(t, [0, .45, .7, 1.15], [70, 70, 98, 82]), t, .02, 4) * swell(np.clip(t - .42, 0, None), .08, .42, .16)
    return shut + swallow + .55 * hum, -4


def spit():
    n, t = axis(.8)
    pop = sweep(np.interp(t, [0, .05], [180, 700])) * np.exp(-t / .03)
    air = unit(S.bandpass(noise(n), 500, 3000)) * np.exp(-((t - .05) / .06) ** 2)
    fly = sweep(np.interp(t, [0, .1, .8], [500, 900, 420])) * swell(np.clip(t - .08, 0, None), .05, .3, .35) * .3
    return pop + .7 * air + fly, -4


def wind_warn():
    n, t = axis(1.3)
    f = np.interp(t, [0, 1.0, 1.3], [520, 980, 900]) * (1 + .012 * np.sin(2 * np.pi * 6 * t))
    x = sweep(f) * .5 + .25 * sweep(f * 1.5) + .5 * unit(S.bandpass(noise(n), 600, 1500))
    return S.reverb(x * swell(t, .9, .1, .3), 1.0, .3), -10


def wind():
    n, t = axis(2.3)
    x = unit(S.bandpass(noise(n), 160, 900)) + .5 * unit(S.bandpass(noise(n), 900, 2600)) * (.7 + .3 * np.sin(2 * np.pi * 3.1 * t))
    x += .3 * sweep(np.interp(t, [0, .3, 1.7, 2.3], [600, 820, 760, 480]))
    return x * swell(t, .12, 1.5, .6), -5


def howl():
    n, t = axis(4.5)
    f = np.interp(t, [0, 1.6, 3, 4.5], [196, 262, 247, 175])
    x = unit(sum(sweep(f * k * (1 + .003 * np.sin(2 * np.pi * (4 + k) * t))) / k ** 1.6 for k in (1, 1.5, 2, 3)))
    x += .5 * unit(S.bandpass(noise(n), 200, 700))
    return S.reverb(x * swell(t, 1.2, 1.3, 1.9), 2.8, .5), -7


def prick():
    n, t = axis(.3)
    return S.boing(.3, 300)[:n] * .7 + unit(S.highpass(noise(n), 2500)) * np.exp(-t / .012), -7


def crack(i):
    n, t = axis(1.7)
    x = np.zeros(n)
    r = np.random.default_rng(20 + i)
    for at in np.concatenate(([0], np.sort(r.uniform(.05, .8, 9 + 5 * i)))):
        k = int(.12 * SR)
        s = np.arange(k) / SR
        S.place(x, r.standard_normal(k) * np.exp(-s / r.uniform(.006, .03)), at, r.uniform(.4, 1) if at else 1.2)
    x = unit(S.lowpass(x, 3800)) + .9 * unit(S.lowpass(noise(n), 120)) * np.exp(-t / .5) + .25 * unit(pebbles(1.7, 30, seed=i))
    return S.reverb(x, 1.6, .3), -2


def slide():
    n, t = axis(9.0)
    x = unit(S.lowpass(noise(n), 130)) * (.75 + .25 * np.sin(2 * np.pi * 1.7 * t)) + .5 * unit(S.bandpass(noise(n), 200, 1200)) * (.6 + .4 * np.sin(2 * np.pi * 2.9 * t + 1))
    r = np.random.default_rng(9)
    knocks = np.zeros(n)
    for at in np.sort(r.uniform(0, 8.7, 60)):
        k = int(.2 * SR)
        s = np.arange(k) / SR
        S.place(knocks, (np.sin(2 * np.pi * r.uniform(70, 240) * s) + .5 * r.standard_normal(k)) * np.exp(-s / .035), at, r.uniform(.3, 1))
    return (x + .8 * unit(knocks)) * swell(t, .3, 7.4, 1.3), -3


def mother():
    n, t = axis(2.6)
    roar = throat(np.interp(t, [0, .25, 1.2, 2.6], [60, 118, 92, 42]), t, .08, 7) * swell(t, .08, 1.1, 1.4)
    deep = throat(np.interp(t, [0, .3, 2.6], [32, 58, 24]), t, .05, 8) * swell(t, .05, 1.0, 1.5)
    x = roar + .8 * deep + .6 * unit(S.lowpass(noise(n), 110)) * np.exp(-t / .6) + .35 * unit(S.bandpass(noise(n), 700, 3000)) * np.exp(-((t - .2) / .2) ** 2)
    return S.reverb(x, 2.2, .3), -1


def tick():
    return S.woodblock(740, .16), -6


def go():
    n, _ = axis(.9)
    x = np.zeros(n)
    for m in (67, 71, 74, 79):
        S.place(x, S.glock(S.midi_hz(m), .85), .0, .6)
    S.place(x, S.woodblock(1100, .14), 0, 1)
    return x, -4


def cheer():
    n, _ = axis(2.0)
    x = np.zeros(n)
    for k, m in enumerate((67, 71, 74, 79, 83, 86)):
        S.place(x, S.marimba(S.midi_hz(m), .6), .09 * k, .8)
        S.place(x, S.glock(S.midi_hz(m + 12), 1.1), .09 * k + .02, .4)
    return S.reverb(x, 1.2, .25), -4


def push():
    n, t = axis(.55)
    x = unit(S.bandpass(noise(n), 150, 900)) * swell(t, .06, .2, .28) + .6 * np.sin(2 * np.pi * 88 * t) * np.exp(-t / .09)
    return x, -6


def free():
    n, t = axis(1.2)
    x = unit(S.bandpass(noise(n), 120, 800)) * swell(t, .15, .3, .3)
    k = int(.5 * SR)
    s = np.arange(k) / SR
    S.place(x, unit(S.lowpass(noise(k), 200)) * np.exp(-s / .1) + .5 * np.sin(2 * np.pi * 58 * s) * np.exp(-s / .16), .62, 1.4)
    return S.reverb(x, 1.0, .2), -4


def egg():
    n, _ = axis(1.0)
    x = np.zeros(n)
    S.place(x, S.woodblock(520, .14), 0, .7)
    S.place(x, S.glock(S.midi_hz(76), .9), .1, .6)
    S.place(x, S.glock(S.midi_hz(83), .8), .2, .5)
    return S.reverb(x, 1.2, .3), -8


def bed():
    sec = 48
    n = sec * SR

    def band(lo, hi):
        f = np.fft.rfftfreq(n, 1 / SR)
        sp = np.fft.rfft(noise(n)) * np.exp(-((np.log2(np.maximum(f, 1)) - np.log2((lo * hi) ** .5)) / (np.log2(hi / lo) / 2)) ** 2)
        return unit(np.fft.irfft(sp, n))
    t = np.arange(n) / SR
    w = 2 * np.pi / sec
    x = .5 * band(140, 420) * (.6 + .4 * np.sin(3 * w * t)) + .22 * band(500, 1100) * (.5 + .5 * np.sin(5 * w * t + 2)) + .16 * band(1500, 4200) * (.8 + .2 * np.sin(29 * w * t))
    far = np.zeros(n)
    for at in (13.0, 36.5):
        _, s = axis(4.2)
        y = throat(np.interp(s, [0, 1.5, 4.2], [44, 52, 36]), s, .015, int(at)) * swell(s, 1.4, .6, 2.1) + .5 * unit(S.bandpass(noise(len(s)), 200, 600)) * swell(s, 1.6, .4, 2.0)
        y = S.reverb(y, 2.6, .6)
        np.add.at(far, (int(at * SR) + np.arange(len(y))) % n, unit(y) * .16)
    return x + far, -13


def write(name, x, db, folder=OUT):
    os.makedirs(folder, exist_ok=True)
    x = S.peak_norm(np.asarray(x, float), db)
    k = min(len(x), int(.02 * SR))
    if folder == OUT:
        x[-k:] *= np.linspace(1, 0, k)
    path = os.path.join(folder, name + ".wav")
    wavfile.write(path, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    print("%-18s %5.2f s  rms %.1f dB" % (name, len(x) / SR, 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)))
    return path


for f, k in ((lunge, 3), (snap, 3), (crack, 2)):
    for i in range(k):
        write("%s_%d" % (f.__name__, i + 1), *f(i))
for f in (rumble, gulp, spit, wind_warn, wind, howl, prick, slide, mother, tick, go, cheer, push, free, egg):
    write(f.__name__, *f())
p = write("bed_ghastly_gorge", *bed(), folder=sys.argv[1] if len(sys.argv) > 1 else "/tmp")
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", p, "-c:a", "libvorbis", "-q:a", "4",
                os.path.join(AUDIO, "ambient", "bed_ghastly_gorge.ogg")], check=True, stdin=subprocess.DEVNULL)
os.remove(p)
