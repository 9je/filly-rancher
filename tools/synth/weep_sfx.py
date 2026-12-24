#!/usr/bin/env python3
"""Moved to tears (game/char_games/octavia.gd): a little sniffle, and a nose blown like a toy trumpet."""
import numpy as np, os
from scipy.io import wavfile
from scipy.signal import butter, sosfilt
R = 44100
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/audio/scenes/recital/")
rng = np.random.default_rng(5)


def save(name, x, peak):
    x = x / np.max(np.abs(x)) * peak
    n = int(.015 * R); x[-n:] *= np.linspace(1, 0, n)
    wavfile.write(D + name + ".wav", R, (x * 32767).astype(np.int16))


def sweep_noise(secs, f0, f1):
    """Breath through a small nose: noise whose tone climbs."""
    n = int(secs * R); x = np.zeros(n); w = rng.standard_normal(n); k = 24
    for i in range(k):
        f = f0 + (f1 - f0) * i / (k - 1)
        b = sosfilt(butter(2, (f * .8, f * 1.25), "band", fs=R, output="sos"), w)
        u = np.arange(n) / n * (k - 1)
        x += b * np.clip(1 - np.abs(u - i), 0, 1)
    return x * np.sin(np.pi * np.linspace(0, 1, n) ** .6)


gap = np.zeros(int(.07 * R))
save("sniffle", np.concatenate([.6 * sweep_noise(.13, 1300, 2300), gap, .7 * sweep_noise(.12, 1500, 2600), gap, sweep_noise(.3, 1200, 3200)]), .4)


def blow(secs, f0, f1):
    n = int(secs * R); u = np.linspace(0, 1, n)
    f = f0 + (f1 - f0) * u + 9 * np.sin(2 * np.pi * 23 * u * secs)
    ph = 2 * np.pi * np.cumsum(f) / R
    x = sum(np.sin(h * ph) / h ** .6 for h in range(1, 14))
    x = sosfilt(butter(2, (350, 2600), "band", fs=R, output="sos"), x) * (.75 + .25 * np.sin(2 * np.pi * 31 * u * secs))
    return (x + .25 * rng.standard_normal(n)) * np.minimum(1, u * 25) * np.minimum(1, (1 - u) * 9)


save("nose_blow", np.concatenate([blow(.2, 330, 350), np.zeros(int(.05 * R)), blow(.48, 360, 262)]), .5)
