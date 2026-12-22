#!/usr/bin/env python3
"""The deep Everfree (game/world/deep_everfree.gd): its sounds, all synthesized.

usage: python3 tools/synth/wood_sfx.py  -> assets/audio/ambient/bed_deep_wood.ogg, scenes/everfree/*.wav

bed_deep_wood  48 s loop: a low wind that breathes, far trunks creaking, a drip now and then
rise           a timberwolf pulling itself together: dry creaks that climb into a growl
howl           wind across a hollow log, bent like a howl
fall           a heap of sticks coming apart
leaves_1..4    a hoof in dry leaves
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
OUT = os.path.join(AUDIO, "scenes", "everfree")
rng = np.random.default_rng(77)


def noise(n):
    return rng.standard_normal(n)


def creak(sec, f0, f1, rough=22.0):
    """Stick and slip: a train of small knocks whose rate slides, through a hollow body."""
    n = int(sec * SR)
    rate = np.linspace(rough, rough * f1 / f0, n) * (1 + 0.15 * np.sin(np.linspace(0, 9, n)))
    ph = np.cumsum(rate) / SR
    hits = np.zeros(n)
    hits[np.flatnonzero(np.diff(np.floor(ph)) > 0)] = 1.0
    hits *= rng.uniform(0.5, 1.0, n)
    x = np.zeros(n)
    for f, a in ((f0, 1.0), (f0 * 2.3, 0.6), (f0 * 4.1, 0.3)):
        k = int(0.05 * SR)
        t = np.arange(k) / SR
        x += a * np.convolve(hits, np.sin(2 * np.pi * f * t) * np.exp(-t / 0.012))[:n]
    return x * np.sin(np.linspace(0, np.pi, n)) ** 0.5


def rise():
    n = int(1.5 * SR)
    x = np.zeros(n)
    for k in range(7):
        c = creak(0.28 + 0.05 * k, 210 - 14 * k, 330, 26 + 6 * k)
        at = int((0.05 + 0.17 * k) * SR)
        m = min(len(c), n - at)
        x[at:at + m] += c[:m] * (0.35 + 0.09 * k)
    t = np.arange(n) / SR
    growl = S.lowpass(noise(n), 420) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * (31 + 7 * t) * t)))
    x = x / np.max(np.abs(x)) + 1.4 * S.lowpass(growl, 600) / np.max(np.abs(growl)) * np.clip((t - 0.6) / 0.7, 0, 1) ** 1.5
    return S.reverb(S.fade_tail(x, 0.25), 0.9, 0.2), -4


def howl():
    n = int(3.4 * SR)
    t = np.arange(n) / SR
    u = t / t[-1]
    f = 172 * 2 ** (0.62 * np.sin(np.pi * np.clip(u * 1.25, 0, 1)) ** 0.7 - 0.25 * np.clip(u - 0.7, 0, 1) * 3)
    f *= 1 + 0.008 * np.sin(2 * np.pi * 4.6 * t) * np.clip(u * 2 - 0.4, 0, 1)
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(ph) + 0.25 * np.sin(2 * ph + 0.4) + 0.12 * np.sin(3 * ph)
    air = S.bandpass(noise(n), 300, 1500)
    air /= np.max(np.abs(air))
    env = np.clip(u / 0.12, 0, 1) * np.clip((1 - u) / 0.35, 0, 1)
    return S.reverb((tone * 0.7 + air * 0.55 * (0.6 + 0.4 * np.sin(ph))) * env, 2.2, 0.4), -7


def fall():
    n = int(1.3 * SR)
    x = np.zeros(n)
    for k in range(26):
        at = int((0.02 + 0.95 * (k / 26) ** 1.3 + rng.uniform(0, 0.03)) * SR)
        w = S.woodblock(rng.uniform(260, 760), rng.uniform(0.07, 0.14))
        m = min(len(w), n - at)
        x[at:at + m] += w[:m] * rng.uniform(0.3, 1.0) * (1 - 0.6 * k / 26)
    return S.reverb(x, 0.7, 0.18), -5


def leaves(seed):
    r = np.random.default_rng(seed)
    n = int(0.26 * SR)
    x = np.zeros(n)
    for _ in range(38):
        at = int(r.beta(1.4, 3.0) * (n - 900))
        k = r.integers(120, 700)
        x[at:at + k] += r.standard_normal(k) * np.exp(-np.arange(k) / (k * 0.25)) * r.uniform(0.2, 1.0)
    return S.fade_tail(S.bandpass(x, 1400, 9000), 0.06), -8


def bed():
    sec = 48
    n = sec * SR
    # Noise shaped in the frequency domain is periodic: the loop has no seam.
    def band(lo, hi):
        f = np.fft.rfftfreq(n, 1 / SR)
        sp = np.fft.rfft(noise(n)) * np.exp(-((np.log2(np.maximum(f, 1)) - np.log2((lo * hi) ** 0.5)) / (np.log2(hi / lo) / 2)) ** 2)
        y = np.fft.irfft(sp, n)
        return y / np.max(np.abs(y))
    t = np.arange(n) / SR
    w = 2 * np.pi / sec
    x = band(60, 200) * (0.6 + 0.25 * np.sin(3 * w * t) + 0.15 * np.sin(7 * w * t + 1))
    x += 0.32 * band(300, 900) * np.clip(0.4 + 0.5 * np.sin(4 * w * t + 2) + 0.3 * np.sin(9 * w * t), 0, 1.2)
    far = np.zeros(n)

    def put(y, at, g):
        i = (int(at * SR) + np.arange(len(y))) % n
        np.add.at(far, i, y * g)
    for at in (5.5, 17.0, 26.5, 38.0, 44.0):
        c = creak(rng.uniform(0.9, 1.8), rng.uniform(85, 150), rng.uniform(120, 240), rng.uniform(9, 16))
        put(S.reverb(c / np.max(np.abs(c)), 2.0, 0.5), at, 0.22)
    for at in (3.0, 9.2, 12.8, 21.4, 23.0, 31.1, 34.6, 41.7):
        k = int(0.09 * SR)
        s = np.arange(k) / SR
        f0 = rng.uniform(700, 1300)
        put(S.reverb(np.sin(2 * np.pi * (f0 + 2600 * s) * s) * np.exp(-s / 0.018), 1.4, 0.5), at, 0.10)
    return x + far, -12


def write(name, x, db, folder=OUT):
    os.makedirs(folder, exist_ok=True)
    x = S.peak_norm(np.asarray(x, float), db)
    path = os.path.join(folder, name + ".wav")
    wavfile.write(path, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    print("%-14s %5.2f s  rms %.1f dB" % (name, len(x) / SR, 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)))
    return path


write("rise", *rise())
write("howl", *howl())
write("fall", *fall())
for i in range(4):
    write("leaves_%d" % (i + 1), *leaves(i + 1))
p = write("bed_deep_wood", *bed(), folder="/tmp")
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", p, "-c:a", "libvorbis", "-q:a", "4",
                os.path.join(AUDIO, "ambient", "bed_deep_wood.ogg")], check=True)
os.remove(p)
