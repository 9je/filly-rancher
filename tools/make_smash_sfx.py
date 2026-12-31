#!/usr/bin/env python3
"""What a barrel says when it is smashed (game/world/barrels.gd). Kenney's Impact Sounds (CC0, credited; their zip in
tools/sound_cache, tools/fetch_sounds.sh) laid over each other, with a crack of our own on the front: crash_1..3 (it bursts),
plank_1..3 (a board comes down on grass), rattle (somepony is in there), roll (it goes over and over).
Writes 44.1 kHz mono 16-bit WAVs to game/assets/audio/scenes/smash/.   python3 tools/make_smash_sfx.py [sound_cache]"""
import io
import os
import subprocess
import sys
import wave
import zipfile

import numpy as np
from scipy.signal import butter, lfilter

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "game", "assets", "audio", "scenes", "smash")
CACHE = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "sound_cache")
PACK = zipfile.ZipFile(os.path.join(CACHE, "kenney_impact-sounds.zip"))
rng = np.random.default_rng(31)
os.makedirs(OUT, exist_ok=True)


def take(name, slow=1.0):
    raw = PACK.read("Audio/%s.ogg" % name)
    p = subprocess.run(["ffmpeg", "-v", "error", "-i", "pipe:0", "-ac", "1", "-ar", str(SR), "-f", "f32le", "pipe:1"], input=raw, capture_output=True, check=True)
    x = np.frombuffer(p.stdout, np.float32).astype(np.float64)
    x = np.interp(np.arange(0, len(x) - 1, 1.0 / slow), np.arange(len(x)), x)
    return x / np.max(np.abs(x))


def noise(s, lo, hi):
    b, a = butter(2, [lo / (SR / 2), hi / (SR / 2)], btype="band")
    return lfilter(b, a, rng.standard_normal(int(SR * s)))


def put(x, s, at, g=1.0):
    i = int(SR * at)
    n = min(len(s), len(x) - i)
    x[i:i + n] += s[:n] * g


def snap(s=.05):
    """Dry wood giving way: a few very short clicks, close together."""
    x = np.zeros(int(SR * s))
    for k in range(5):
        c = noise(.012, 900, 7000)
        c *= np.exp(-np.arange(len(c)) / SR / .0022)
        put(x, c / np.max(np.abs(c)), rng.uniform(0, s - .013), rng.uniform(.4, 1))
    return x


def write(name, x, peak):
    x = np.tanh(x / np.max(np.abs(x)) * 1.15)
    x = x / np.max(np.abs(x)) * peak
    n = int(SR * .06)
    x[-n:] *= np.linspace(1, 0, n) ** 2
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


for i in range(3):
    x = np.zeros(int(SR * .85))
    put(x, snap(), 0, .75)
    put(x, take("impactPlank_medium_00%d" % i, 1.25), .004, 1.0)
    put(x, take("impactWood_heavy_00%d" % i, 1.5), .0, .9)
    put(x, take("impactPlank_medium_00%d" % (i + 2), .95), .055, .6)
    put(x, snap(.09), .05, .4)
    # Boards that land after it.
    for at, g in ((.2, .34), (.31, .24), (.39, .2), (.52, .12)):
        put(x, take("impactWood_light_00%d" % rng.integers(5), rng.uniform(.9, 1.3)), at + rng.uniform(-.02, .02), g)
    write("crash_%d" % (i + 1), x, .72)
    y = np.zeros(int(SR * .3))
    put(y, take("impactWood_medium_00%d" % i, 1.15 + .1 * i), 0, 1)
    put(y, take("impactWood_light_00%d" % (i + 1), 1.0), .06, .35)
    write("plank_%d" % (i + 1), y, .4)

x = np.zeros(int(SR * .75))
for k, (at, g) in enumerate(((0, .7), (.09, 1), (.17, .6), (.36, .5), (.44, .75))):
    put(x, take("impactWood_medium_00%d" % k, 1.45), at, g)
write("rattle", x, .4)

x = np.zeros(int(SR * 1.3))
for k in range(9):
    put(x, take("impactWood_medium_00%d" % (k % 5), 1.7 + .1 * (k % 3)), .02 + .13 * k, .55 + .3 * (k % 2))
r = noise(1.25, 60, 260)
put(x, r / np.max(np.abs(r)) * np.interp(np.arange(len(r)) / SR, [0, .15, .9, 1.25], [0, 1, .8, 0]), 0, .55)
write("roll", x, .5)
print("SMASH_SFX_DONE")
