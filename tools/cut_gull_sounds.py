#!/usr/bin/env python3
"""THE GULLS' VOICES AND WINGS, cut from real recordings (owner 2026-12-24: the synthetic ones were bad).

  python3 tools/cut_gull_sounds.py      -> game/assets/audio/scenes/beach/gull_*.wav, wing_*.wav

Sources: BBC Sound Effects archive (https://sound-effects.bbcrewind.co.uk; the same source and terms as the rest of
the game's ambience, tools/sound_manifest.txt), kept in tools/sound_cache:
  NHU05010042  Herring gull, "Cu mew calls"                       gull_1 yelp, gull_2 two yelps, gull_5 yelp, gull_6 mew
  NHU05061035  Herring gull, "Long calls", Mousehole, Cornwall     gull_3 long call, gull_4 long call's end
  NHU05010004  Eider, "Cu take-off from nest"                      wing_1..4, single beats
"""
import os, subprocess, numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfiltfilt
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE, OUT, SR = R + "/tools/sound_cache/", R + "/game/assets/audio/scenes/beach/", 44100
URL = "https://sound-effects-media.bbcrewind.co.uk/wav/%s.wav"

def load(i):
    f = CACHE + i + ".wav"
    if not os.path.exists(f): subprocess.check_call(["curl", "-sfo", f, URL % i])
    sr, x = wavfile.read(f); x = x.astype(float) / 32768
    assert sr == SR, sr
    return x.mean(1) if x.ndim > 1 else x

def band(x, lo, hi): return sosfiltfilt(butter(4, [lo, hi], "band", fs=SR, output="sos"), x)

def gate(x, floor):
    """What is between the calls sinks: an expander under `floor` of the loudest."""
    n = int(.012 * SR); e = np.sqrt(np.convolve(x * x, np.ones(n) / n, "same")); e = np.convolve(e, np.hanning(n * 3) / np.hanning(n * 3).sum(), "same")
    return x * np.clip(e / (e.max() * floor), 0, 1) ** 1.5

def put(name, x, db, fi=.012, fo=.09):
    a, b = int(fi * SR), int(fo * SR); x = x.copy(); x[:a] *= np.linspace(0, 1, a) ** 2; x[-b:] *= np.linspace(1, 0, b) ** 2
    x *= 10 ** (db / 20) / abs(x).max(); wavfile.write(OUT + name + ".wav", SR, (x * 32767).astype("<i2"))
    q = np.sort(np.sqrt(np.add.reduceat(x * x, np.arange(0, len(x), 441)) / 441)); print("%-7s %.2f s peak %.1f floor %.0f dB" % (name, len(x) / SR, db, 20 * np.log10(q[len(q) // 20] + 1e-6)))

mew, long_ = load("NHU05010042"), load("NHU05061035")
cut = lambda x, a, b: x[int(a * SR):int(b * SR)]
for name, x, a, b, fl in (("gull_1", mew, 6.33, 6.92, .10), ("gull_2", mew, 7.08, 8.05, .10), ("gull_3", long_, 14.5, 17.05, .22),
                          ("gull_4", long_, 17.62, 19.55, .22), ("gull_5", mew, 8.24, 8.8, .10), ("gull_6", mew, 5.2, 6.95, .10)):
    put(name, gate(band(cut(x, a, b), 420, 9000), fl), -5)
# Single beats of a big bird getting up: the loudest, each from a little before its peak.
w = band(load("NHU05010004"), 130, 7000); e = np.convolve(w * w, np.hanning(int(.03 * SR)), "same"); at = []
for i in np.argsort(e[:int(3.2 * SR)])[::-1]:
    if len(at) == 4: break
    if all(abs(i - j) > .07 * SR for j in at) and e[i] == e[max(0, i - 1500):i + 1500].max(): at.append(i)
print("beats at", [round(i / SR, 2) for i in sorted(at)])
for k, i in enumerate(sorted(at)):
    x = w[i - int(.045 * SR):i + int(.075 * SR)]
    n = int(len(x) * 1.55); x = np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)  # (slower and lower: a gull's wing is longer)
    put("wing_%d" % (k + 1), x * np.hanning(n) ** .6, -9, .01, .05)
