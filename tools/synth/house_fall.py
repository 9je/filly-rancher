"""The painted house coming down (game/world/strays.gd _come_down): a crack as it lets go, air as it falls, and the
whole wooden front hitting the lawn at FALL seconds, boards rattling after it.
    python3 tools/synth/house_fall.py      -> game/assets/audio/scenes/strays/house_fall.wav
The one before (_archive/house_slam_2026-12-24) was nine tenths below 120 Hz, which small speakers do not play, and
hit half a second before the house did. Wood is the game's own knocks and hoof steps, slowed down."""
import os
import wave

import numpy as np
from scipy.signal import butter, resample, sosfilt

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
AUDIO = os.path.join(ROOT, "game", "assets", "audio")
SR = 44100
FALL = 1.05  # strays.gd FALL
rng = np.random.default_rng(11)


def read(path):
    w = wave.open(path)
    a = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(float) / 32768
    a = a.reshape(-1, w.getnchannels()).mean(1)
    return resample(a, int(len(a) * SR / w.getframerate())) if w.getframerate() != SR else a


def slow(a, k):
    """`k` times the length, and lower by as much."""
    return np.interp(np.arange(0, len(a) - 1, 1.0 / k), np.arange(len(a)), a)


def band(a, lo, hi):
    return sosfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), a)


def put(out, a, at, gain):
    i = int(at * SR)
    n = min(len(a), len(out) - i)
    out[i:i + n] += a[:n] * gain


def norm(a):
    return a / (np.abs(a).max() + 1e-9)


out = np.zeros(int(3.0 * SR))
wood = [norm(read(os.path.join(AUDIO, "world", "hoof_wood_%d.wav" % i))) for i in (1, 2, 3, 4)]
low = norm(read(os.path.join(ROOT, "_archive", "house_slam_2026-12-24", "slam.wav")))
# It lets go: three cracks.
for at, k, g in ((0.0, 1.1, 0.5), (0.07, 0.8, 0.35), (0.3, 1.3, 0.3)):
    put(out, slow(wood[int(at * 10) % 4], k), at, g)
# The air under it.
t = np.arange(int(FALL * SR)) / (FALL * SR)
put(out, norm(band(rng.normal(size=len(t)), 180, 900)) * t ** 4, 0.0, 0.35)
# It hits: weight, the flat slap of the boards, and splintery knocks.
put(out, low[max(0, int(np.abs(low).argmax()) - int(0.03 * SR)):], FALL - 0.03, 0.45)
n = np.arange(int(0.9 * SR)) / SR
slap = norm(band(rng.normal(size=len(n)), 220, 2600)) * (np.exp(-n / 0.05) + 0.22 * np.exp(-n / 0.22))
put(out, slap, FALL, 1.0)
put(out, slow(wood[0], 2.6), FALL, 0.9)
put(out, slow(wood[2], 2.0), FALL + 0.02, 0.8)
for k in range(12):
    at = 0.05 + 0.75 * (k / 12) ** 1.4 + rng.uniform(0, 0.03)
    put(out, slow(wood[k % 4], rng.uniform(1.0, 1.9)), FALL + at, 0.42 * np.exp(-at / 0.35))
# Dust and grass settling.
n = np.arange(int(1.5 * SR)) / SR
put(out, norm(band(rng.normal(size=len(n)), 900, 5000)) * np.exp(-n / 0.4) * np.minimum(1, n / 0.03), FALL + 0.04, 0.12)
out = np.tanh(out * 1.3)
out *= 0.82 / np.abs(out).max()
fade = int(0.2 * SR)
out[-fade:] *= np.linspace(1, 0, fade)
path = os.path.join(AUDIO, "scenes", "strays", "house_fall.wav")
with wave.open(path, "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((out * 32767).astype(np.int16).tobytes())
f = np.abs(np.fft.rfft(out)) ** 2
fr = np.fft.rfftfreq(len(out), 1 / SR)
print("hit at %.2f s, below 120 Hz %.2f, 200 to 4000 Hz %.2f" % (np.abs(out).argmax() / SR, f[fr < 120].sum() / f.sum(), f[(fr > 200) & (fr < 4000)].sum() / f.sum()))
