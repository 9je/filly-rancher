#!/usr/bin/env python3
"""The later-visit scenes' small sounds, synthesized (no recordings to license):
bunny_hop (a soft boop), bunny_nom (three quick nibbles), apple_crunch (a big wet bite),
cupcake_nom (a soft munch); for Fluttershy's bunny pyramid: shy_tune (a music-box waltz),
stare_drone (THE STARE's low drone), scramble (Angel's frantic climb), tada (his tiny pose),
hmph (his huff), wobble (the pyramid sways), pomf (a bunny lands on you). Writes 44.1 kHz mono 16-bit WAVs to game/assets/audio/scenes/visits/."""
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

# --- Fluttershy's bunny pyramid (2026-12-20) -------------------------------------------------
def bell(f, sec, d=0.9, bright=0.35):
    """A music-box tine: the fundamental, a soft inharmonic partial, a click of a strike."""
    tt = t(sec)
    x = np.sin(2 * np.pi * f * tt) * np.exp(-tt / d)
    x += bright * np.sin(2 * np.pi * f * 3.01 * tt) * np.exp(-tt / (d * 0.25))
    x += 0.12 * np.sin(2 * np.pi * f * 5.4 * tt) * np.exp(-tt / 0.05)
    a = int(SR * 0.003); x[:a] *= np.linspace(0, 1, a)
    return x

def note(n):  # semitones from middle C
    return 261.63 * 2 ** (n / 12)

# A sweet little waltz, C major, 3/4 at 100 bpm: 8 bars, melody on a music box, a soft low bell
# on each bar's downbeat. ~14.4 s; the scene cuts it dead at THE STARE.
BEAT = 0.6
mel = [(4, 1), (7, 1), (12, 1), (11, 1), (7, 1), (4, 1), (5, 1), (9, 1), (14, 1), (12, 3),
       (4, 1), (7, 1), (12, 1), (14, 1), (12, 1), (11, 1), (9, 1), (5, 1), (2, 1), (0, 3)]
bass = [0, 7, 5, 0, 0, 7, 5, 0]
x = np.zeros(int(SR * (BEAT * 24 + 2.0)))
at = 0.0
for n, beats in mel:
    s = bell(note(n + 12), 1.6, 0.7); i = int(SR * at); x[i:i + len(s)] += s * 0.5
    at += BEAT * beats
for k, n in enumerate(bass):
    s = bell(note(n - 12), 2.2, 1.1, 0.15); i = int(SR * k * BEAT * 3); x[i:i + len(s)] += s * 0.32
    s = bell(note(n + 4 - 12 if n == 0 else n + 4 - 12), 1.0, 0.5, 0.1)
    for b in (1, 2):
        i = int(SR * (k * 3 + b) * BEAT); x[i:i + len(s)] += s * 0.12
write("shy_tune", x, 0.6)

# THE STARE: a low drone (two close sines beating), swelling in, with a thin high whine.
tt = t(10.0)
sw = np.clip(tt / 2.5, 0, 1) ** 1.5
x = (np.sin(2 * np.pi * 55 * tt) + 0.8 * np.sin(2 * np.pi * 55.7 * tt) + 0.3 * np.sin(2 * np.pi * 110.4 * tt)) * sw
x += 0.05 * np.sin(2 * np.pi * 3520 * tt + 0.3 * np.sin(2 * np.pi * 0.4 * tt)) * sw
x[-int(SR * 0.6):] *= np.linspace(1, 0, int(SR * 0.6))
write("stare_drone", x, 0.5)

# Angel's scramble: a frantic patter of tiny boops, faster and higher as he climbs.
x = np.zeros(int(SR * 1.5))
at, k = 0.0, 0
while at < 1.3:
    f0 = 600 + 60 * k
    tt = t(0.05); f = f0 + f0 * (tt / tt[-1]) ** 0.6
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(tt), 0.003, 0.015)
    i = int(SR * at); x[i:i + len(s)] += s * (0.7 + 0.3 * rng.random())
    at += max(0.045, 0.11 - 0.006 * k); k += 1
write("scramble", x, 0.5)

# His pose: a tiny two-note toy ta-da (G then C, a glockenspiel).
x = np.zeros(int(SR * 1.0))
for at, n in ((0.0, 19), (0.13, 24)):
    s = bell(note(n), 0.85, 0.35, 0.5); i = int(SR * at); x[i:i + len(s)] += s
write("tada", x, 0.55)

# His huff: a short soft puff of breath-noise, falling.
tt = t(0.28)
x = band(rng.standard_normal(len(tt)), 500, 2600) * env(len(tt), 0.01, 0.07)
x += 0.2 * np.sin(2 * np.pi * np.cumsum(420 - 200 * tt / tt[-1]) / SR) * env(len(tt), 0.01, 0.06)
write("hmph", x, 0.4)

# The pyramid sways: a squeaky slide wobbling up and down, getting wider.
tt = t(1.6)
f = 700 + (120 + 220 * tt / tt[-1]) * np.sin(2 * np.pi * 2.6 * tt)
x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.clip(tt / 0.2, 0, 1) * np.exp(-np.maximum(tt - 1.3, 0) / 0.1)
write("wobble", x, 0.35)

# A bunny lands on you: a soft cushioned pomf with a tiny bounce.
tt = t(0.22)
x = np.sin(2 * np.pi * np.cumsum(180 - 60 * tt / tt[-1]) / SR) * env(len(tt), 0.003, 0.05)
x += band(rng.standard_normal(len(tt)), 200, 1200) * env(len(tt), 0.002, 0.03) * 0.5
write("pomf", x, 0.6)
print("SFX_OK")
