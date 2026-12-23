#!/usr/bin/env python3
"""Octavia tunes the valley (game/world/sour_note.gd): one long bowed note, a weather hen that squeals, a jug
that is blown across, water, what hums under the grass, and what that does when somepony gives it an A.
The four tones are loops with whole periods in them; the game bends them by their speed."""
import numpy as np, os
from scipy.io import wavfile
from scipy.signal import butter, sosfilt
R = 44100
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/audio/scenes/tune/")
os.makedirs(D, exist_ok=True)
rng = np.random.default_rng(7)


def save(name, x, peak=.6, fade=True):
    x = x / np.max(np.abs(x)) * peak
    if fade:
        n = int(.02 * R); x[-n:] *= np.linspace(1, 0, n); x[:200] *= np.linspace(0, 1, 200)
    wavfile.write(D + name + ".wav", R, (x * 32767).astype(np.int16))


def band(x, lo, hi, n=2):
    return sosfilt(butter(n, (lo, hi), "band", fs=R, output="sos"), x)


S = 2.0  # every partial is a multiple of half a hertz, so two seconds close on themselves
t = np.arange(int(S * R)) / R
def loop_noise(lo, hi):
    """Noise that closes on itself: only whole turns of two seconds."""
    x = np.zeros_like(t)
    for f in np.arange(np.ceil(lo * S), hi * S, max(1, int((hi - lo) * S / 160))) / S:
        x += np.sin(2 * np.pi * (f * t + rng.random()))
    return x / 12


# The cello: A, 220, its body's two humps, a little bow.
x = np.zeros_like(t)
for h in range(1, 22):
    f = 220. * h
    body = 1 / (1 + ((f - 290) / 230) ** 2) + .55 / (1 + ((f - 950) / 330) ** 2) + .16 / (1 + ((f - 2300) / 600) ** 2) + .03
    x += body * np.sin(2 * np.pi * (f * t + rng.random()) + .05 * np.sin(2 * np.pi * 5 * t)) / h ** .35
save("bow", x + .05 * loop_noise(900, 3200), .5, False)

# The hen: thin, metal, the same A and an octave, a grain in it.
g = .62 + .38 * np.sin(2 * np.pi * 27 * t) ** 2
x = g * (np.sin(2 * np.pi * 220 * t) * .55 + np.sin(2 * np.pi * 440 * t + .6 * np.sin(2 * np.pi * 220 * t)) + .4 * np.sin(2 * np.pi * 880 * t + .5) + .22 * np.sin(2 * np.pi * 1320 * t))
save("squeal", x, .42, False)

# A jug, blown across.
x = np.sin(2 * np.pi * 220 * t) + .16 * np.sin(2 * np.pi * 440 * t) + .06 * np.sin(2 * np.pi * 660 * t) + .1 * loop_noise(180, 900)
save("jug", x, .5, False)

# One jug, struck.
u = np.arange(int(1.3 * R)) / R
x = np.sin(2 * np.pi * 220 * u) * np.exp(-u * 4.2) + .35 * np.sin(2 * np.pi * 440 * u) * np.exp(-u * 6) + .3 * np.sin(2 * np.pi * 1187 * u) * np.exp(-u * 16)
save("clink", x + .1 * rng.standard_normal(u.size) * np.exp(-u * 160), .6)

# Water, running in.
x = np.zeros_like(t)
for _ in range(120):
    f, a, at = rng.uniform(420, 1500), rng.random(), rng.random() * S
    v = (t - at) % S
    x += a * np.sin(2 * np.pi * (f * v + f * 2.4 * v * v)) * np.exp(-v * 55) * np.minimum(1, v * 900)
save("pour", x + .12 * loop_noise(600, 2600), .3, False)


def mm(f, dur, seed, gate):
    """Somepony, humming with her mouth shut: `f` hertz over time, heard through the ground."""
    r = np.random.default_rng(seed); n = int(dur * R); v = np.arange(n) / R
    f = f(v) * (1 + .006 * np.sin(2 * np.pi * (4.6 + r.random()) * v + r.random() * 6))
    ph = 2 * np.pi * np.cumsum(f) / R
    y = sum(np.sin(h * ph + r.random() * 6) * a for h, a in ((1, 1.), (2, .5), (3, .2), (4, .09)))
    return y * gate(v)


# What is always there: a dozen of them, none on the same note.
x = np.zeros_like(t)
for k in range(12):
    f = round(110 * 2 ** (rng.uniform(-3.4, 2.4) / 12) * S) / S * rng.choice([1, 1, 1, 2])
    x += (np.sin(2 * np.pi * f * t + k) + .4 * np.sin(4 * np.pi * f * t + 2 * k)) * (.75 + .25 * np.sin(2 * np.pi * (.5 * rng.integers(1, 4)) * t + k))
save("under", x, .4, False)

# And with an A to go by.
dur = 13.0; n = int(dur * R); x = np.zeros(n)
for k in range(16):
    base = 110. * [1, 1, 2, 2, 1.5][k % 5]; off = rng.uniform(1.2, 4.0) * rng.choice([-1, 1])
    a, b = rng.uniform(1.4, 4.2), rng.uniform(5.2, 7.6)
    f = lambda v, base=base, off=off, a=a, b=b: base * 2 ** (off * (1 - np.clip((v - a) / (b - a), 0, 1) ** .7) / 12)
    gate = lambda v, k=k: np.clip(v / (.4 + .12 * k), 0, 1) * np.where(v < 10.6, 1, np.exp(-(v - 10.6) * 26))
    x += mm(f, dur, 50 + k, gate) * rng.uniform(.6, 1)
save("tuning", sosfilt(butter(2, 700, "low", fs=R, output="sos"), x), .6)
