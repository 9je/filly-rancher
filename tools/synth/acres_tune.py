#!/usr/bin/env python3
"""Sunny Acres' five notes ("Sun-ny A-cres Homes"), all synthesized.

usage: python3 tools/synth/acres_tune.py   -> game/assets/audio/scenes/sight/acres_tune.wav, acres_low.wav

acres_tune  a glockenspiel with a little band under it, 1.6 s, as bright as paint
acres_low   the same five from a music box whose spring is running down: slower at every note, a shade
            flat, and the last one does not come
"""
import os
import sys

import numpy as np
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import scene_synth as S  # noqa: E402

SR = S.SR
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "sight")
NOTES = (79, 76, 81, 79, 84)
AT = (0.0, 0.17, 0.34, 0.6, 0.86)


def put(x, y, at, g):
    a = int(at * SR)
    n = min(len(y), len(x) - a)
    x[a:a + n] += g * y[:n]


def tune():
    x = np.zeros(int(2.4 * SR))
    for m, at in zip(NOTES, AT):
        put(x, S.glock(S.midi_hz(m), 1.4), at, 0.8)
        put(x, S.marimba(S.midi_hz(m - 12), 0.6), at, 0.5)
    for m in (60, 64, 67):
        put(x, S.pluck(S.midi_hz(m), 1.1, 0.4, m), 0.86, 0.3)
    return S.fade_tail(S.reverb(x, 0.8, 0.16), 0.4)


def low():
    x = np.zeros(int(6.4 * SR))
    at, step = 0.3, 0.42
    for k, m in enumerate(NOTES[:4]):
        put(x, S.glock(S.midi_hz(m - 12 - 0.22 * k), 2.6), at, 0.9 - 0.12 * k)
        put(x, S.woodblock(1900 - 90 * k, 0.03), at + 0.012, 0.12)
        at += step
        step *= 1.42
    # The comb lifts for the fifth, and stops.
    put(x, S.woodblock(1300, 0.05), at, 0.2)
    return S.fade_tail(S.reverb(x, 2.2, 0.34), 0.8)


for name, y, db in (("acres_tune", tune(), -7), ("acres_low", low(), -8)):
    y = S.peak_norm(y, db)
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (np.clip(y, -1, 1) * 32767).astype(np.int16))
    print("ACRES_TUNE", name, round(len(y) / SR, 2))
