#!/usr/bin/env python3
"""The pump by Sunny Acres (game/world/pump.gd): what it swallows, what it coughs up, a jar on its rail, somepony
asleep on watch. Synthesized. usage: python3 tools/synth/pump_sfx.py [name ...]"""
import os
import sys

import numpy as np
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import scene_synth as S  # noqa: E402

SR = S.SR
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "pump")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(41)
want = set(sys.argv[1:])


def save(name, x, db=-4):
    if want and name not in want:
        return
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (np.clip(S.peak_norm(x, db), -1, 1) * 32767).astype(np.int16))


def T(s):
    return np.arange(int(s * SR)) / SR


def noise(n):
    return rng.standard_normal(n)


def sweep(f):
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def modes(t, parts):
    return sum(a * np.sin(2 * np.pi * f * t + p) * np.exp(-t / d) for f, a, d, p in parts)


def put(x, y, at, gain=1.0):
    i = int(at * SR)
    y = y[:max(0, len(x) - i)]
    x[i:i + len(y)] += y * gain


def swallow(secs=1.1, low=92.0):
    """The throat closes, it goes down, and the belly takes it."""
    x = np.zeros(int((secs + .6) * SR))
    t = T(.16)
    put(x, sweep(170 + 520 * (t / .16) ** 2) * np.sin(np.pi * t / .16), 0, .7)
    t = T(.34)
    put(x, sweep(620 * np.exp(-t / .12) + 95) * np.minimum(1, t / .01) * np.exp(-t / .16), .17, 1.1)
    t = T(secs)
    put(x, modes(t, [(low, 1.3, .22, 0), (low * 1.52, .7, .16, 1), (low * 2.7, .35, .1, 2)]) * np.minimum(1, t / .015), .36)
    for k in range(4):
        q = T(.1)
        put(x, sweep(190 + 70 * k + 900 * q) * np.sin(np.pi * q / .1), .52 + .13 * k + .02 * rng.random(), .32 - .05 * k)
    return x


g = swallow()
save("gulp", S.reverb(g, .8, .2), -2)
# The same, from the other end of the valley.
save("gulp_far", S.reverb(S.lowpass(np.concatenate([g, np.zeros(SR)]), 420), 2.6, .6), -4)
t = T(.5)
save("sip", S.reverb(sweep(240 + 520 * (t / .5) ** 1.5) * (.5 + .5 * np.sin(2 * np.pi * 17 * t) ** 2) * np.sin(np.pi * t / .5) + .12 * S.bandpass(noise(len(t)), 500, 1700) * np.sin(np.pi * t / .5), .4, .14), -8)
# A glass jar on two wooden rails, over nine sleepers.
t = T(1.5)
x = .25 * S.bandpass(noise(len(t)), 260, 1300) * (.6 + .4 * np.sin(2 * np.pi * 9 * t)) * np.sin(np.pi * np.clip(t / 1.5, 0, 1)) ** .5
for k in range(11):
    q = T(.12)
    put(x, modes(q, [(410 + 30 * (k % 3), .7, .02, 0), (2350 + 90 * (k % 2), .3, .03, 1)]), 1.42 * (k / 11) ** .72 + .01, .5 + .04 * k)
save("jar_roll", S.reverb(x, .5, .15), -8)
t = T(.3)
save("clink", S.reverb(modes(t, [(2093, 1, .09, 0), (3322, .6, .06, 1), (5230, .3, .03, 2)]), .6, .2), -10)
# Poured: it rises as what is under it fills.
t = T(1.5)
f = 300 + 520 * (t / 1.5) ** 1.3 + 60 * np.sin(2 * np.pi * 11 * t)
save("pour", S.reverb((sweep(f) * (.4 + .6 * np.sin(2 * np.pi * (13 + 4 * t) * t) ** 2) + .35 * S.bandpass(noise(len(t)), 700, 3200)) * np.minimum(1, t / .05) * np.minimum(1, (1.5 - t) / .25), .6, .18), -8)
# Color, on its way over the grass: a shimmer that falls (in) or climbs (out).
for name, up in (("run_in", False), ("run_out", True)):
    secs = 2.6
    x = np.zeros(int(3.2 * SR))
    ms = [96, 93, 91, 88, 86, 84, 81, 79, 76, 74, 72, 69, 67, 64, 62, 60]
    for k, m in enumerate(ms[::-1] if up else ms):
        put(x, S.glock(S.midi_hz(m), .8), secs * (k / 16) ** (1.0 if up else .85), .3)
    t = T(secs)
    b = S.bandpass(noise(len(t)), 900, 5200) * np.sin(np.pi * t / secs) ** 2
    put(x, b / np.max(np.abs(b)), 0, .2)
    save(name, S.reverb(x, 1.4, .3), -8)
# Dry: iron, no water, a wheeze and one hollow cough.
x = np.zeros(int(2.2 * SR))
for k in range(3):
    t = T(.45)
    put(x, S.bandpass(noise(len(t)), 380 + 60 * k, 1500) * np.sin(np.pi * t / .45) ** 2 * .5 + .25 * sweep(330 - 180 * t / .45 + 12 * np.sin(2 * np.pi * 31 * t)) * np.sin(np.pi * t / .45), .42 * k, .8)
t = T(.6)
put(x, modes(t, [(118, 1.0, .07, 0), (287, .6, .06, 1), (640, .3, .03, 2)]) + S.bandpass(noise(len(t)), 300, 2200) * np.exp(-t / .06) * 1.1, 1.36, 1.0)
save("cough", S.reverb(x, .8, .22), -5)
t = T(.34)
save("hiccup", S.reverb(sweep(290 + 640 * np.clip(t / .07, 0, 1) - 200 * t) * np.exp(-t / .06) * np.minimum(1, t / .004) + .5 * modes(t, [(140, 1, .06, 0)]), .5, .18), -6)
# The wrong way: bubbles from a long way down, and a burp.
x = np.zeros(int(1.9 * SR))
for k in range(7):
    q = T(.12)
    put(x, sweep(120 + 34 * k + 700 * q) * np.sin(np.pi * q / .12), .1 * k, .3 + .06 * k)
t = T(.85)
put(x, S.lowpass(np.sign(sweep(84 + 26 * np.sin(np.pi * t / .85) + 7 * np.sin(2 * np.pi * 27 * t))), 760) * np.sin(np.pi * t / .85) ** .6, .72, .75)
save("burp", S.reverb(x, .8, .2), -5.6)
save("burp_far", S.reverb(S.lowpass(np.concatenate([x, np.zeros(SR)]), 480), 2.4, .6), -6)
# A bath plug the size of a hoof, and everything behind it.
t = T(.5)
save("pop", S.reverb(sweep(150 + 760 * np.clip(t / .05, 0, 1)) * np.exp(-t / .05) + .6 * S.highpass(noise(len(t)), 1800) * np.exp(-t / .012) + .9 * modes(t, [(96, 1, .09, 0)]), .9, .24), -2)
t = T(3.2)
x = S.bandpass(noise(len(t)), 700, 6500) * np.minimum(1, t / .04) * np.exp(-t / 1.1) * .6 + S.lowpass(noise(len(t)), 420) * np.exp(-t / .8) * .5
for k, m in enumerate((60, 64, 67, 72, 76, 79, 84, 88, 91, 96, 100, 103)):
    put(x, S.glock(S.midi_hz(m), 1.0), .12 + .16 * k, .5)
save("spray", S.reverb(S.fade_tail(x, .8), 1.4, .28), -3)
# It will not come: rubber and iron.
for k in range(3):
    t = T(.42)
    save("tug_%d" % (k + 1), S.reverb(S.lowpass(np.sign(sweep(130 + 46 * k + 90 * (t / .42) ** 2 + 9 * np.sin(2 * np.pi * 43 * t))), 1300 + 300 * k) * np.sin(np.pi * t / .42) ** .7, .4, .12), -9)
# The crank: a pawl falling into a wheel.
for k in range(3):
    t = T(.26)
    x = np.zeros(len(t))
    for j in range(3):
        put(x, modes(T(.1), [(760 + 80 * k, 1, .012, 0), (1900 + 130 * j, .5, .008, 1), (240, .7, .02, 0)]), .055 * j, .7 + .15 * j)
    save("crank_%d" % (k + 1), S.reverb(x, .3, .1), -7)
t = T(.8)
save("squeak", S.reverb(sum(a * np.sin(2 * np.pi * np.cumsum(f * (1 + .1 * np.sin(2 * np.pi * 1.9 * t) + .006 * np.sin(2 * np.pi * 47 * t))) / SR) for f, a in ((880, 1), (1770, .5), (2630, .25))) * np.sin(np.pi * t / .8) ** 1.5, .5, .15), -13)
# Under the lawn, from the house to the hill.
t = T(2.6)
save("under", S.reverb(S.bandpass(noise(len(t)), 60, 330) * (.6 + .4 * np.sin(2 * np.pi * (5 + 2 * t) * t)) * np.sin(np.pi * t / 2.6) + .5 * modes(t, [(61, 1, 1.2, 0), (93, .5, .8, 1)]) * np.minimum(1, t / .2), 1.4, .3), -6)
# A pebble down the pipe. Down. Down. And then somepony has it.
x = np.zeros(int(4.6 * SR))
for k in range(9):
    t = T(.35)
    put(x, S.lowpass(modes(t, [(1500 - 110 * k, 1, .05, 0), (2900 - 200 * k, .5, .03, 1)]), 4200 - 420 * k), [0, .16, .4, .7, .95, 1.3, 1.62, 1.9, 2.3][k], .8 * .83 ** k)
put(x, S.lowpass(swallow(.9, 70), 700), 3.15, .55)
save("pebble", S.reverb(x, 1.8, .42), -5)
# On watch.
t = T(1.25)
save("snore_in", S.lowpass(np.sign(sweep(62 + 20 * t)) * (.5 + .5 * np.sin(2 * np.pi * 24 * t)), 640) * np.sin(np.pi * t / 1.25) + .12 * S.bandpass(noise(len(t)), 300, 1500) * np.sin(np.pi * t / 1.25), -11)
t = T(1.1)
save("snore_out", sweep(820 - 330 * t / 1.1 + 14 * np.sin(2 * np.pi * 6 * t)) * np.sin(np.pi * t / 1.1) ** 2 * .7 + .3 * S.bandpass(noise(len(t)), 700, 2600) * np.sin(np.pi * t / 1.1) ** 2, -15)
t = T(.9)
save("mumble", S.lowpass(np.sign(sweep(128 + 26 * np.sin(2 * np.pi * 3.1 * t) - 24 * t)), 700) * (.35 + .65 * np.sin(2 * np.pi * 4.4 * t) ** 2) * np.sin(np.pi * t / .9) ** .5, -12)
# After it all: what a fountain says. Loops.
n = int(3.0 * SR)
x = S.bandpass(noise(n), 500, 3800) * .22
for k in range(46):
    q = T(rng.uniform(.05, .1))
    i = int(rng.uniform(0, 3.0) * SR)
    y = sweep(rng.uniform(300, 900) + 1600 * q) * np.sin(np.pi * np.arange(len(q)) / len(q)) * rng.uniform(.2, .6)
    x[(i + np.arange(len(q))) % n] += y
f = int(.2 * SR)
x[:f] = x[:f] * np.linspace(0, 1, f) + x[-f:] * np.linspace(1, 0, f)
save("fountain", x[:-f], -13)
print("PUMP_SFX_DONE", len([q for q in os.listdir(OUT) if q.endswith(".wav")]))
