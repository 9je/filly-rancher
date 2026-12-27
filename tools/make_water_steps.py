#!/usr/bin/env python3
"""A hoof into the valley's water (game/world/wade.gd), cut from recorded water.

    python3 tools/make_water_steps.py

Source: "40 CC0 water / splash / slime SFX" by rubberduck, CC0 1.0,
https://opengameart.org/content/40-cc0-water-splash-slime-sfx (kept in tools/sound_cache/, gitignored).

The four before (2026-12-18, make_valley_sounds.py) were filtered noise with sine bubbles in it: nothing over 4.3 kHz,
the same 0.34 s each, and still at full level 0.1 s in, while a walk puts a hoof down every 0.17 s. So one lay over
the next and wading was a hiss with beeps in it. (Owner 2026-12-26: "walking in water sound bad".)

Each step now is three things: the PLOP of the hoof going under, the SPRAY it throws, and a few DROPS falling back.
It is 15 dB down before the next hoof lands.

  world/hoof_water_1-6.wav       fetlock deep: mostly spray
  world/hoof_water_deep_1-6.wav  knee deep: mostly plop, lower and rounder
"""
import os
import subprocess
import urllib.request
import wave
import zipfile

import numpy as np

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "game", "assets", "audio", "world")
URL = "https://opengameart.org/sites/default/files/water-splash-slime-sfx.zip"
ZIP = os.path.join(HERE, "sound_cache", "water-splash-slime-sfx.zip")
LEN = 0.36
LOUD_DB = -23.0

# (spray take, its speed), (plop take, its speed), where in the running water the drops are taken from.
STEPS = [("splash_03", 0.92, "splash_10", 1.12, 0.35), ("splash_05", 0.96, "splash_02", 1.05, 1.10),
         ("splash_07", 1.00, "splash_09", 0.98, 1.72), ("splash_12", 0.90, "splash_11", 1.10, 2.30),
         ("splash_03", 1.08, "splash_08", 0.94, 2.75), ("splash_07", 0.88, "splash_10", 0.92, 0.80)]


def fetch():
    if not os.path.exists(ZIP):
        os.makedirs(os.path.dirname(ZIP), exist_ok=True)
        with urllib.request.urlopen(urllib.request.Request(URL, headers={"User-Agent": "Mozilla/5.0"})) as r, open(ZIP, "wb") as f:
            f.write(r.read())
    return zipfile.ZipFile(ZIP)


def take(z, name):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", "-", "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                         input=z.read(name + ".ogg"), stdout=subprocess.PIPE, check=True).stdout
    return np.frombuffer(raw, "<f4").astype(float)


def onset(x):
    """From just before it first gets loud."""
    loud = np.nonzero(np.abs(x) > 0.25 * np.abs(x).max())[0][0]
    return x[max(0, loud - int(0.003 * SR)):]


def fit(x, speed, n):
    at = np.arange(n) * speed
    return np.interp(at, np.arange(len(x)), x, right=0.0)


def band(x, lo, hi):
    """Soft shoulders (second order each way): a hard edge in the spectrum rings."""
    f = np.fft.rfftfreq(len(x) * 2, 1 / SR)
    g = 1 / np.sqrt(1 + (lo / np.maximum(f, 1)) ** 4) / np.sqrt(1 + (f / hi) ** 4)
    return np.fft.irfft(np.fft.rfft(x, len(x) * 2) * g)[:len(x)]


def level(x, db):
    """To an RMS over its loudest 30 ms."""
    m = int(0.03 * SR)
    r = np.sqrt(np.convolve(x ** 2, np.ones(m) / m, "valid").max())
    return x * 10 ** (db / 20) / r


def shaped(x, target):
    """The take's own texture under our own curve: its loud and quiet pulled most of the way together, then `target`."""
    m = int(0.012 * SR)
    w = np.hanning(m) / np.hanning(m).sum()
    e = np.sqrt(np.convolve(x ** 2, w, "same"))
    return x / np.maximum(e, 0.02 * e.max()) ** 0.8 * target


def step(z, k, deep):
    spray, s_speed, plop, p_speed, at = STEPS[k]
    n = int(LEN * SR)
    t = np.arange(n) / SR
    soft = np.clip(t / (0.010 if deep else 0.006), 0, 1)
    a = band(fit(onset(take(z, spray)), s_speed * (0.85 if deep else 1.0), n), 400, 1900 if deep else 3000)
    a = level(shaped(a, soft * np.exp(-t / (0.060 if deep else 0.050))), -4.0 if deep else -3.0)
    b = band(fit(onset(take(z, plop)), p_speed * (0.78 if deep else 1.0), n), 120, 1500)
    b = level(b * soft * np.exp(-t / 0.060), -3.0 if deep else -8.0)
    c = band(take(z, "loop_water_03")[int(at * SR):][:n], 600, 3000)
    c = level(c * np.clip((t - 0.04) / 0.05, 0, 1) * np.exp(-t / 0.10), -20.0 if deep else -18.0)
    x = a + b + c
    x *= np.clip((LEN - t) / 0.14, 0, 1) ** 2
    return x


def write(name, x):
    x = np.concatenate([np.zeros(12), x, np.zeros(int(SR * 0.03))])
    # All twelve as loud as one another over a tenth of a second (what an ear takes for one step), none near clipping.
    m = int(0.1 * SR)
    x = x * 10 ** (LOUD_DB / 20) / np.sqrt(np.convolve(x ** 2, np.ones(m) / m, "valid").max())
    x *= min(1.0, 10 ** (-3 / 20) / np.abs(x).max())
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print(name)


if __name__ == "__main__":
    z = fetch()
    for k in range(len(STEPS)):
        write("hoof_water_%d.wav" % (k + 1), step(z, k, False))
        write("hoof_water_deep_%d.wav" % (k + 1), step(z, k, True))
