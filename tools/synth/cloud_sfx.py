#!/usr/bin/env python3
"""The lookout's whistle (game/world/job_cloud.gd): somepony whistling to himself, badly, with nothing to do.
Loops. Writes game/assets/audio/scenes/heist/whistle.wav."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import scene_synth as S  # noqa: E402
from scipy.io import wavfile  # noqa: E402

SR = S.SR
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "assets", "audio", "scenes", "heist", "whistle.wav")
rng = np.random.default_rng(8)
notes = [(84, 1), (86, .5), (84, .5), (81, 1), (79, 1), (81, .5), (84, .5), (88, 2), (0, 1), (86, 1), (88, .5), (86, .5), (84, 1), (81, 1), (79, 1), (84, 2), (0, 1.5)]
beat = .3
n = int(sum(b for _, b in notes) * beat * SR)
f, a, i = np.full(n, S.midi_hz(84)), np.zeros(n), 0
for m, b in notes:
    j = min(n, i + int(b * beat * SR))
    if m:
        # Up to it from under, and never quite there.
        u = np.linspace(0, 1, j - i)
        f[i:j] = S.midi_hz(m + rng.uniform(-.18, .12)) * (1 - .05 * np.exp(-u * 18))
        a[i:j] = np.minimum(1, np.minimum(u * 14, (1 - u) * 6))
    i = j
t = np.arange(n) / SR
ph = 2 * np.pi * np.cumsum(f * (1 + .008 * np.sin(2 * np.pi * 5.8 * t))) / SR
air = S.bandpass(rng.standard_normal(n), 1200, 5000)
x = (np.sin(ph) + .05 * np.sin(2 * ph) + .05 * air / np.max(np.abs(air))) * a
x = S.reverb(x, .5, .12)[:n]
x = x / np.max(np.abs(x)) * 10 ** (-10 / 20)
wavfile.write(OUT, SR, (x * 32767).astype(np.int16))
print("CLOUD_SFX_OK")
