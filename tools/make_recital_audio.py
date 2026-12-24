#!/usr/bin/env python3
"""Octavia's recital (game/world/recital.gd): the Prelude of Bach's first cello suite, played by
John Michel (Wikimedia Commons, CC BY-SA 3.0; CREDITS.md), cut for the game, and the audience.
THE PIECE IS NO LONGER THIS ONE (2026-12-24): tools/synth/overture.py writes page1..4 and piece now, and
running this would put Bach back over them.
  usage: make_recital_audio.py <the .ogg from Commons>
    page1..4  a bar each, one to a page of the score
    piece     the recital: the four bars, then the climb to the last chord (35 s)
    page1..4_in, piece_in   the same through Sunny Acres' wall
    applause  two dozen ponies stamping, behind that wall; it stops all at once
    cluck, flutter   a hen; a page on the wind (synthesized)"""
import os
import subprocess
import sys
import wave

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

SR = 44100
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "audio")
OUT = os.path.join(ROOT, "scenes", "recital")
rng = np.random.default_rng(4)


def load(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).astype(np.float64)


def save(name, x, peak, ogg=True):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    if ogg:
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", path, "-c:a", "libvorbis", "-q:a", "4", path[:-4] + ".ogg"], check=True)
        os.remove(path)
    print("%-10s %.1f s" % (name, len(x) / SR))


def cut(x, a, b, fi=.03, fo=.3):
    y = x[int(a * SR):int(b * SR)].copy()
    n, m = int(fi * SR), int(fo * SR)
    y[:n] *= np.sin(np.linspace(0, np.pi / 2, n))
    y[-m:] *= np.cos(np.linspace(0, np.pi / 2, m))
    return y


def room(x, secs, wet, lo=200, hi=5000):
    n = int(SR * secs)
    ir = sosfilt(butter(2, [lo, hi], btype="band", fs=SR, output="sos"), rng.standard_normal(n)) * np.exp(-np.arange(n) / SR / (secs / 5))
    ir /= np.sqrt(np.sum(ir ** 2))
    y = fftconvolve(x, ir)
    return np.concatenate([x, np.zeros(n - 1)]) + wet * y


def wall(x):
    """Heard from outside: only the low part gets through, and the room it is in."""
    y = room(x, .9, .8, 120, 900)
    return sosfilt(butter(3, 520, fs=SR, output="sos"), y)


b = load(sys.argv[1])
bars = [.60, 3.40, 6.14, 8.82, 11.57]
for i in range(4):
    p = room(cut(b, bars[i], bars[i + 1] + .1, .02, .25), .8, .25)
    save("page%d" % (i + 1), p, .6)
    save("page%d_in" % (i + 1), wall(p), .6)
one, two = cut(b, .45, 11.62, .1, .14), cut(b, 105.44, 129.0, .14, 1.5)
k = int(.14 * SR)
piece = np.concatenate([one, np.zeros(len(two) - k)])
piece[len(one) - k:] += two
save("piece", room(piece, 1.0, .22), .8)
save("piece_in", wall(piece), .8)

# The audience. Every hoof is a CC0 hoofstep the game already has.
hooves = [load(os.path.join(ROOT, "world", "hoof_%s_%d.wav" % (k, i))) for k in ("wood", "dirt") for i in (1, 2, 3, 4)]
L = 7.6
x = np.zeros(int(SR * (L + 1)))
for pony in range(24):
    t = .15 + rng.gamma(2.0, .28)
    step = rng.uniform(.17, .27)
    g = rng.uniform(.4, 1.0)
    while t < L:
        h = hooves[rng.integers(len(hooves))]
        i = int(t * SR)
        n = min(len(h), len(x) - i)
        x[i:i + n] += h[:n] * g * rng.uniform(.6, 1.0)
        t += step * rng.uniform(.85, 1.15)
y = room(x[:int(L * SR)], .7, .9, 90, 900)
y = sosfilt(butter(3, 800, fs=SR, output="sos"), y)
# All at once: not a clap after.
n = int(L * SR)
y = y[:n + int(.12 * SR)]
y[n:] *= np.linspace(1, 0, len(y) - n) ** 2
save("applause", np.tanh(y / np.max(np.abs(y)) * 1.8), .85, False)

# A hen, twice: a cartoon one.
def bok(f, d):
    q = np.arange(int(SR * d)) / SR
    ph = 2 * np.pi * np.cumsum(f * (1 + .35 * np.sin(np.pi * q / d))) / SR
    return (np.sin(ph) + .5 * np.sin(2 * ph) + .3 * np.sin(3 * ph)) * np.sin(np.pi * q / d) ** .6


x = np.zeros(int(SR * .6))
for at, f, d, g in ((0, 420, .07, .7), (.12, 440, .06, .6), (.24, 560, .2, 1)):
    s = bok(f, d)
    x[int(at * SR):int(at * SR) + len(s)] += s * g
save("cluck", x, .4, False)
q = np.arange(int(SR * .7)) / SR
x = sosfilt(butter(2, [900, 6000], btype="band", fs=SR, output="sos"), rng.standard_normal(len(q)))
save("flutter", x * np.sin(np.pi * q / .7) * (.35 + .65 * np.abs(np.sin(2 * np.pi * 9 * q)) ** 3), .35, False)
print("RECITAL_AUDIO_OK")
