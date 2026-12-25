#!/usr/bin/env python3
"""The cider race's music (game/world/cider_race.gd): a hoedown of our own, fiddle, banjo, bass and hooves on a barn
floor. G major, 2/4 at 144, sixteen bars that close on themselves. All synthesized.

usage: python3 tools/synth/cider_sfx.py   -> game/assets/audio/scenes/cider/hoedown.ogg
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
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "cider")
os.makedirs(OUT, exist_ok=True)
E = 60 / 144 / 4          # a sixteenth
BARS = 16
N = int(BARS * 8 * E * SR)
rng = np.random.default_rng(19)
CH = "G G C G G Em D D G G C G C D G G".split()
CHORD = {"G": (55, 59, 62), "C": (55, 60, 64), "D": (57, 62, 66), "Em": (55, 59, 64)}
BASS = {"G": (43, 38), "C": (36, 43), "D": (38, 45), "Em": (40, 47)}
# Sixteenths; 0 holds the last.
FIDDLE = [
    67, 71, 74, 71, 79, 74, 71, 74, 67, 71, 74, 76, 74, 71, 69, 67, 72, 76, 79, 76, 84, 79, 76, 72, 71, 74, 79, 74, 71, 69, 67, 0,
    67, 71, 74, 71, 79, 74, 71, 74, 76, 79, 83, 79, 76, 74, 71, 76, 74, 78, 81, 78, 74, 72, 69, 66, 69, 0, 62, 64, 66, 69, 72, 74,
    83, 0, 81, 83, 79, 0, 74, 0, 83, 81, 79, 81, 83, 79, 74, 0, 84, 0, 83, 84, 79, 0, 76, 0, 83, 81, 79, 76, 74, 71, 74, 0,
    84, 83, 81, 79, 76, 79, 81, 84, 81, 78, 74, 78, 81, 84, 81, 78, 79, 74, 71, 74, 67, 71, 74, 78, 79, 0, 79, 79, 79, 0, 62, 66]


def ring(x, y, at, g):
    a = int(at * SR)
    np.add.at(x, (a + np.arange(len(y))) % N, g * y)


def bow(f, d, seed, hard=1.0):
    t = np.arange(int((d + 0.05) * SR)) / SR
    r = np.random.default_rng(seed)
    ph = 2 * np.pi * f * t + 0.25 * np.sin(2 * np.pi * 6.0 * t) * np.clip((t - 0.09) * 9, 0, 1)
    y = np.zeros(len(t))
    for h in range(1, 18):
        if f * h > 9500:
            break
        body = 0.5 + 1.1 * np.exp(-((f * h - 1050) / 520) ** 2) + 0.7 * np.exp(-((f * h - 2900) / 800) ** 2)
        y += np.sin(h * ph + r.random() * 6) * body / h ** 0.95
    y += 0.5 * S.bandpass(r.standard_normal(len(t)), 1800, 6500) * np.exp(-t / 0.02) * hard
    return y * np.clip(t / 0.012, 0, 1) * np.clip((d + 0.04 - t) / 0.04, 0, 1) * (0.7 + 0.3 * np.exp(-t / 0.08))


fiddle, banjo, bass, floor = (np.zeros(N) for _ in range(4))
i = 0
while i < len(FIDDLE):
    n = 1
    while i + n < len(FIDDLE) and FIDDLE[i + n] == 0:
        n += 1
    on = i % 4 == 0
    ring(fiddle, bow(S.midi_hz(FIDDLE[i]), n * E * 0.93, i, 1.0 if on else 0.5), i * E, 0.6 if on else 0.42)
    if i % 8 == 0:      # a second string under the first of the bar
        c = CHORD[CH[i // 8]]
        ring(fiddle, bow(S.midi_hz(c[2]), 2 * E * 0.9, i + 500), i * E, 0.3)
    i += n
for b, c in enumerate(CH):
    p = CHORD[c]
    s = (p[0], p[1], p[2], 67)
    for k, w in enumerate((0, 2, 1, 3, 2, 1, 0, 3)):
        y = S.pluck(S.midi_hz(s[w]), 0.3, 0.95, b * 8 + k)
        ring(banjo, S.bandpass(y, 260, 5200) * S.env_ad(len(y), 0.001, 0.10), (b * 8 + k) * E, 1.0 if k in (0, 3, 6) else 0.6)
    for k, m in enumerate(BASS[c]):
        y = S.pluck(S.midi_hz(m), 0.42, 0.7, b * 2 + k)
        ring(bass, S.lowpass(y, 900) * S.env_ad(len(y), 0.002, 0.2), (b * 8 + 4 * k) * E, 1.0)
    for k in (2, 6):    # hooves
        t = np.arange(int(0.12 * SR)) / SR
        y = np.sin(2 * np.pi * (190 + 240 * np.exp(-t / 0.006)) * t) * np.exp(-t / 0.022) + 0.5 * S.bandpass(rng.standard_normal(len(t)), 600, 3000) * np.exp(-t / 0.01)
        ring(floor, y, (b * 8 + k) * E, 1.0)
        ring(floor, y, (b * 8 + k + 0.35) * E, 0.4)
    t = np.arange(int(0.3 * SR)) / SR
    for k in (0, 4):
        ring(floor, np.sin(2 * np.pi * (58 * t + 1.6 * (1 - np.exp(-t / 0.03)))) * np.exp(-t / 0.09), (b * 8 + k) * E, 0.9)
mix = sum(S.peak_norm(x, db) for x, db in ((S.highpass(fiddle, 180), -7), (banjo, -8), (bass, -6), (floor, -9)))
y = S.reverb(np.concatenate([mix, mix, mix]), 0.6, 0.12)[N:2 * N]
y = S.peak_norm(y, -3)
p = os.path.join(OUT, "hoedown")
wavfile.write(p + ".wav", SR, (np.clip(y, -1, 1) * 32767).astype(np.int16))
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p + ".wav", "-c:a", "libvorbis", "-q:a", "5", p + ".ogg"], check=True)
os.remove(p + ".wav")
print("CIDER_SFX hoedown", round(N / SR, 3), "s, seam", float(abs(y[0] - y[-1])))
