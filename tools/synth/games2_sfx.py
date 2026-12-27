#!/usr/bin/env python3
"""Four ponies' games made over (game/char_games/vinylscratch.gd, lyra.gd, cloudchaser.gd, lotusblossom.gd). All of it our
own and synthesized; nothing here is a tune from the show, or anybody's.

usage: python3 tools/synth/games2_sfx.py [name ...]   -> game/assets/audio/scenes/fun/

vs_d0..7   one second each of Vinyl's record (two beats at 120, A minor, F, C, G), to be played end to end
vs_c0..7   the same eight seconds for Octavia: a cello over the same chords
vs_mash    both, twice round, for the wedding
"""
import os
import sys

import numpy as np
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import scene_synth as S  # noqa: E402

SR = S.SR
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "fun")
os.makedirs(OUT, exist_ok=True)
ONLY = sys.argv[1:]
rng = np.random.default_rng(41)


def T(d):
    return np.arange(int(d * SR)) / SR


def gliss(f, parts=((1, 1.0),)):
    ph = 2 * np.pi * np.cumsum(f) / SR
    return sum(g * np.sin(h * ph) for h, g in parts)


def hiss(d, lo, hi):
    return S.bandpass(rng.standard_normal(int(d * SR)), lo, hi)


def put(x, y, at, g=1.0):
    a = int(at * SR)
    n = min(len(y), len(x) - a)
    if n > 0:
        x[a:a + n] += g * y[:n]


def wav(name, x, db):
    if ONLY and name not in ONLY:
        return
    x = S.peak_norm(x, db)
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    print("GAMES2_SFX", name, round(len(x) / SR, 2))


# --- the record ----------------------------------------------------------------------------
CHORDS = [(57, 60, 64), (57, 60, 64), (53, 57, 60), (53, 57, 60), (48, 52, 55), (48, 52, 55), (55, 59, 62), (55, 59, 62)]


def kick():
    t = T(.3)
    return gliss(44 + 130 * np.exp(-t / .028)) * np.exp(-t / .11)


def clap():
    t = T(.22)
    e = sum(np.where(t > d, np.exp(-(t - d) / .01), 0) for d in (0, .011, .022)) + 1.1 * np.where(t > .03, np.exp(-(t - .03) / .06), 0)
    return hiss(.22, 900, 5200) * e


def saw(f, d, cut, tau):
    t = T(d)
    y = sum(np.sin(2 * np.pi * f * dt * h * t) / h for h in range(1, 14) if f * h < 9000 for dt in (.996, 1.004))
    return S.lowpass(y, cut) * np.exp(-t / tau) * np.minimum(t / .004, 1)


LEAD = [(0, 2, 1, 2), (0, 2, 1, 0), (2, 1, 2, 0), (1, 2, 0, 2), (0, 1, 2, 1), (2, 1, 0, 1), (2, 0, 1, 2), (2, 2, 1, 1)]


def beat(k):
    """A second of it, and .25 of tail."""
    x = np.zeros(int(1.25 * SR))
    ch = CHORDS[k]
    put(x, kick(), 0, 1.0)
    put(x, kick(), .5, 1.0)
    if k % 4 == 3:
        put(x, kick(), .75, .8)
    put(x, clap(), .5, .32)
    for s in range(4):
        put(x, S.highpass(rng.standard_normal(int(.05 * SR)), 7000) * np.exp(-T(.05) / .013), .125 + .25 * s, .16)
    root = S.midi_hz(ch[0] - 24)
    for s in (1, 2, 3, 5, 6, 7):
        put(x, saw(root * (2 if s in (3, 7) else 1), .13, 700, .09), .125 * s, .3)
    for i, n in enumerate(LEAD[k]):
        put(x, saw(S.midi_hz(ch[n] + 12), .3, 3600, .12), .25 * i, .13)
        put(x, saw(S.midi_hz(ch[n] + 12), .3, 2400, .12), .25 * i + .1875, .04)
    return S.fade_tail(np.tanh(x * 1.25), .06)


def bowed(f, d):
    t = T(d)
    vib = 1 + .006 * np.sin(2 * np.pi * 5.4 * t) * np.minimum(t / .35, 1)
    y = sum(np.sin(2 * np.pi * np.cumsum(f * vib) / SR * h) * g for h, g in ((1, 1), (2, .62), (3, .5), (4, .3), (5, .24), (6, .12), (7, .1), (8, .06)))
    y = y + .05 * S.bandpass(rng.standard_normal(len(t)), 1200, 4000)
    return y * np.minimum(t / .06, 1) * np.minimum((d - t) / .09, 1)


TUNE = [(69, 72), (71, 69), (65, 69), (67, 65), (64, 67), (72, 71), (67, 71), (74, 67)]


def cello(k):
    x = np.zeros(int(1.25 * SR))
    ch = CHORDS[k]
    put(x, bowed(S.midi_hz(ch[0] - 12), 1.06), 0, .34)
    put(x, bowed(S.midi_hz(ch[2] - 12), 1.06), 0, .2)
    put(x, bowed(S.midi_hz(TUNE[k][0] - 12), .56), 0, .4)
    put(x, bowed(S.midi_hz(TUNE[k][1] - 12), .56), .5, .4)
    return S.fade_tail(S.reverb(x, .7, .16)[:len(x)], .15)


def mash():
    x = np.zeros(int(8.4 * SR))
    for k in range(8):
        put(x, beat(k), k, .72)
        put(x, cello(k), k, .8)
    return S.fade_tail(np.tanh(x), .4)


for k in range(8):
    wav("vs_d%d" % k, beat(k), -7)
    wav("vs_c%d" % k, cello(k), -7)
wav("vs_mash", mash(), -5)


def scratch(up=True):
    t = T(.34)
    f = 500 + 1500 * np.abs(np.sin(2 * np.pi * (3.2 if up else 2.2) * t + .4))
    y = gliss(f, ((1, .7), (2, .3), (3, .25)))
    n = S.bandpass(rng.standard_normal(len(t)), 600, 4200) * np.abs(np.sin(2 * np.pi * 3.2 * t + .4))
    return S.fade_tail((y * .4 + n) * np.minimum(t / .005, 1), .08)


def drop():
    t = T(2.6)
    y = gliss(38 + 55 * np.exp(-t / .5), ((1, 1), (2, .35), (3, .15))) * np.exp(-t / .8)
    put(y, S.lowpass(rng.standard_normal(int(1.2 * SR)), 1800) * np.exp(-T(1.2) / .22), 0, .6)
    put(y, kick(), 0, .9)
    return S.fade_tail(np.tanh(1.4 * y), .4)


def rise():
    d = 1.5
    t = T(d)
    y = gliss(160 * 2 ** (2.2 * t / d), ((1, .6), (2, .4), (3, .2)))
    return (y * .4 + S.bandpass(rng.standard_normal(len(t)), 1500, 9000) * .35) * (t / d) ** 1.6


def pad_on():
    t = T(.16)
    return gliss(620 + 500 * t / .16, ((1, 1), (2, .3))) * np.exp(-t / .05)


wav("vs_scratch", scratch(), -8)
wav("vs_pull", scratch(False)[::-1], -8)
wav("vs_drop", drop(), -3)
wav("vs_rise", rise(), -8)
wav("vs_pad", pad_on(), -14)

# --- the strings ---------------------------------------------------------------------------
for k, m in enumerate((60, 62, 64, 67, 69, 72, 74)):
    y = S.pluck(S.midi_hz(m), 1.8, .55, m) + .5 * S.pluck(S.midi_hz(m + 12), 1.8, .5, m + 1) + .35 * np.pad(S.glock(S.midi_hz(m + 12), 1.2), (0, int(1.8 * SR) - int(1.2 * SR)))[:int(1.8 * SR)]
    wav("ly_%d" % k, S.fade_tail(S.reverb(y, .9, .15)[:int(1.8 * SR)], .4), -8)


def thunk():
    t = T(.45)
    y = gliss(150 - 60 * t / .45, ((1, 1), (2.76, .5), (4.1, .3))) * np.exp(-t / .07)
    return y + .3 * S.bandpass(rng.standard_normal(len(t)), 300, 1500) * np.exp(-t / .03) + .2 * np.sin(2 * np.pi * 233 * t) * np.sin(2 * np.pi * 41 * t) * np.exp(-t / .16)


def hands():
    """What they come with: four fingers on something hollow, one after another, and a shimmer."""
    x = np.zeros(int(1.3 * SR))
    for i, f in enumerate((620, 700, 790, 900)):
        put(x, S.woodblock(f, .12), .09 * i, .7)
        put(x, S.woodblock(f * 1.05, .12), .5 + .08 * i, .8)
    for i in range(9):
        put(x, S.glock(S.midi_hz(84 + (0, 4, 7, 11, 12, 16, 19, 23, 24)[i]), .7), .06 * i, .16)
    return S.fade_tail(S.reverb(x, .8, .2)[:len(x)], .2)


def five():
    t = T(.5)
    y = S.bandpass(rng.standard_normal(len(t)), 700, 6000) * (np.exp(-t / .012) + .25 * np.exp(-t / .07))
    put(y, gliss(180 * np.exp(-T(.2) / .1) + 60) * np.exp(-T(.2) / .05), 0, .8)
    return S.fade_tail(S.reverb(y, .8, .25)[:len(y)], .1)


def snap():
    t = T(.2)
    return S.bandpass(rng.standard_normal(len(t)), 1400, 4200) * np.exp(-t / .012) + .8 * np.sin(2 * np.pi * 1750 * t) * np.exp(-t / .012)


def alarm():
    t = T(1.1)
    f = np.where((t * 6).astype(int) % 2 == 0, 880, 660)
    return S.fade_tail(np.tanh(2 * gliss(f, ((1, 1), (3, .3)))) * .6, .2)


wav("ly_thunk", thunk(), -8)
wav("ly_hands", hands(), -8)
wav("ly_five", five(), -4)
wav("ly_snap", snap(), -7)
wav("ly_alarm", alarm(), -14)


# --- the clouds ----------------------------------------------------------------------------
def soft(d, f0, f1, tau, g=.7):
    t = T(d)
    y = gliss(f0 + (f1 - f0) * t / d, ((1, 1), (2, .2))) * np.exp(-t / tau)
    return S.fade_tail(y + g * S.lowpass(rng.standard_normal(len(t)), 900) * np.exp(-t / (tau * 1.3)) * np.minimum(t / .01, 1), .04)


def zap():
    t = T(.7)
    y = np.zeros(len(t))
    for i in range(9):
        put(y, S.bandpass(rng.standard_normal(int(.06 * SR)), 1500, 9000) * np.exp(-T(.06) / .012), .06 * i + .02 * rng.random(), 1.0 - .06 * i)
    return S.fade_tail(y + .5 * np.sign(np.sin(2 * np.pi * 92 * t)) * np.exp(-t / .18), .1)


def fizz():
    t = T(.9)
    y = S.bandpass(rng.standard_normal(len(t)), 2500, 9000) * (rng.random(len(t) // 400 + 1).repeat(400)[:len(t)] > .55) * t / .9
    return S.fade_tail(y + .3 * np.sin(2 * np.pi * 100 * t) * t / .9, .05)


wav("cc_puff", soft(.24, 260, 520, .07), -9)
wav("cc_poomf", soft(.75, 130, 60, .17, 1.4), -4)
wav("cc_spout", soft(.4, 90, 330, .15, 1.2), -9)
wav("cc_zap", zap(), -6)
wav("cc_fizz", fizz(), -14)


# --- the pipes -----------------------------------------------------------------------------
def leak():
    d = 2.0
    t = T(d)
    y = hiss(d, 2600, 9500) * (.8 + .2 * np.sin(2 * np.pi * 3 * t)) + .12 * np.sin(2 * np.pi * 2210 * t + 3 * np.sin(2 * np.pi * 4 * t))
    n = int(.1 * SR)
    w = np.linspace(0, 1, n)
    y[:n] = y[:n] * w + y[-n:] * (1 - w)
    return y[:-n]


def gulp():
    x = np.zeros(int(.6 * SR))
    for i, (a, b) in enumerate(((110, 210), (150, 95), (130, 300))):
        t = T(.17)
        put(x, gliss(a + (b - a) * t / .17, ((1, 1), (2, .4), (3, .2))) * np.sin(np.pi * t / .17), .15 * i, .8)
    return x


def cork():
    t = T(.22)
    return gliss(240 + 620 * (t / .22) ** .6, ((1, 1), (2, .3))) * np.exp(-t / .06)


def groan():
    """Something far too big coming down a pipe."""
    t = T(1.6)
    f = 95 + 30 * np.sin(2 * np.pi * 1.3 * t) + 60 * t
    y = np.tanh(3 * gliss(f, ((1, 1), (2.7, .4), (5.4, .25)))) * np.minimum(t / .2, 1)
    return S.fade_tail(S.bandpass(y, 80, 2600) + .15 * hiss(1.6, 200, 900), .2)


def burst():
    d = 1.7
    t = T(d)
    y = S.lowpass(rng.standard_normal(len(t)), 2600) * np.exp(-t / .13)
    put(y, kick(), 0, 1.4)
    for i in range(16):
        at = .1 + 1.2 * rng.random() ** 1.6
        put(y, S.woodblock(300 + 700 * rng.random(), .12), at, .5 * (1 - at / 1.6))
    return S.fade_tail(np.tanh(1.3 * y), .3)


def ding():
    return S.fade_tail(S.glock(S.midi_hz(88), 1.2), .3)


wav("lb_leak", leak(), -14)
wav("lb_gulp", gulp(), -8)
wav("lb_cork", cork(), -7)
wav("lb_groan", groan(), -7)
wav("lb_burst", burst(), -3)
wav("lb_ding", ding(), -10)
