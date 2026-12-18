#!/usr/bin/env python3
"""The later-visit scenes' small sounds, synthesized (no recordings to license):
bunny_hop (a soft boop), bunny_nom (three quick nibbles), apple_crunch (a big wet bite),
cupcake_nom (a soft munch). Writes 44.1 kHz mono 16-bit WAVs to game/assets/audio/scenes/visits/."""
import numpy as np, wave, os
from scipy.signal import butter, lfilter
SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "audio", "scenes", "visits")
rng = np.random.default_rng(5)

def t(sec): return np.arange(int(SR * sec)) / SR

def env(n, a, d):
    e = np.ones(n); na = max(1, int(SR * a)); e[:na] = np.linspace(0, 1, na)
    e *= np.exp(-np.arange(n) / (SR * d)); return e

def band(x, lo, hi):
    b, a = butter(2, [lo / (SR / 2), hi / (SR / 2)], btype="band"); return lfilter(b, a, x)

def write(name, x, peak):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    pad = np.zeros(int(SR * 0.02))
    x = np.concatenate([pad, x, pad])
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())

# A soft boop: a sine gliding up, a fifth, with a tiny felt thump under it.
tt = t(0.11)
f = 520 + 520 * (tt / tt[-1]) ** 0.6
boop = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(tt), 0.006, 0.035)
thump = np.sin(2 * np.pi * 140 * tt) * env(len(tt), 0.002, 0.02) * 0.5
write("bunny_hop", boop + thump, 0.55)

# Three nibbles: short bright noise ticks.
def nib(sec, lo, hi, d):
    n = rng.standard_normal(int(SR * sec)); return band(n, lo, hi) * env(len(n), 0.002, d)
x = np.zeros(int(SR * 0.42))
for k, at in enumerate([0.0, 0.13, 0.26]):
    s = nib(0.08, 2200, 7000, 0.012) * (1.0 - 0.15 * k); i = int(SR * at); x[i:i + len(s)] += s
write("bunny_nom", x, 0.5)

# A big apple crunch: a fractured burst of crackles over a low bite thump, then a wet tail.
x = np.zeros(int(SR * 0.55))
for k in range(14):
    at = 0.01 + abs(rng.normal(0, 0.05)); s = nib(0.05, 900, 6500, 0.01 + 0.01 * rng.random())
    i = int(SR * at); x[i:i + len(s)] += s * (0.6 + 0.5 * rng.random())
tt = t(0.2); x[:len(tt)] += np.sin(2 * np.pi * 95 * tt) * env(len(tt), 0.003, 0.05) * 0.9
wet = band(rng.standard_normal(int(SR * 0.3)), 300, 1800) * env(int(SR * 0.3), 0.04, 0.09) * 0.35
i = int(SR * 0.2); x[i:i + len(wet)] += wet
write("apple_crunch", x, 0.8)

# A soft munch (Pinkie's cupcake): two muffled chews.
x = np.zeros(int(SR * 0.5))
for at in [0.0, 0.22]:
    s = band(rng.standard_normal(int(SR * 0.12)), 250, 2200) * env(int(SR * 0.12), 0.01, 0.04)
    i = int(SR * at); x[i:i + len(s)] += s
write("cupcake_nom", x, 0.5)
print("SFX_OK")
