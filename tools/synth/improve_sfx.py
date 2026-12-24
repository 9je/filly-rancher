#!/usr/bin/env python3
"""The Steward's improvements (game/world/improve*.gd): wood that breaks, a chain, a small engine, pumps, corks,
polite applause, and the tune it is all done to. Synthesized. usage: python3 tools/synth/improve_sfx.py [name ...]"""
import os
import subprocess
import sys

import numpy as np
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import scene_synth as S  # noqa: E402

SR = S.SR
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "improve")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(24)
want = set(sys.argv[1:])


def save(name, x, db=-3):
    if want and name not in want:
        return
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (np.clip(S.peak_norm(x, db), -1, 1) * 32767).astype(np.int16))


def T(s):
    return np.arange(int(s * SR)) / SR


def noise(n):
    return rng.standard_normal(n)


def modes(t, parts):
    return sum(a * np.sin(2 * np.pi * f * t + p) * np.exp(-t / d) for f, a, d, p in parts)


def crack(secs, body, bright, snaps):
    """Boards giving way: a knock, then fibers going one after another."""
    t = T(secs)
    x = modes(t, [(body, 1.0, .09, 0), (body * 1.9, .7, .06, .4), (body * 3.3, .4, .035, 1.0)])
    for k in range(snaps):
        at = int(rng.uniform(0, .5 * secs) ** 1.4 * SR)
        n = int(rng.uniform(.012, .05) * SR)
        if at + n < len(x):
            s = S.bandpass(noise(n), bright * rng.uniform(.5, 1), bright * 2.6) * np.exp(-np.arange(n) / (n * .28))
            x[at:at + n] += s * rng.uniform(.4, 1.3)
    return S.reverb(S.fade_tail(x, .1), .6, .15)


for k in range(4):
    save("crack_%d" % (k + 1), crack(.6 + .08 * k, 150 + 26 * k, 1500 + 420 * k, 9 + 2 * k))
# A whole wall: low, long, full of small things.
t = T(2.0)
x = S.lowpass(noise(len(t)), 260) * np.exp(-t / .42) * 3.0 + modes(t, [(52, 1.6, .3, 0), (83, 1.0, .22, 1)])
for k in range(46):
    at = int((rng.uniform(0, 1) ** 1.7) * 1.5 * SR)
    n = int(rng.uniform(.02, .09) * SR)
    f = rng.uniform(300, 2600)
    x[at:at + n] += (S.bandpass(noise(n), f, f * 2.2) * np.exp(-np.arange(n) / (n * .3)) * rng.uniform(.3, .9))[:len(x) - at]
save("crash", S.reverb(S.fade_tail(x, .5), 1.0, .2), -1.5)
# The ball going by, and its chain.
t = T(.9)
sweep = np.sin(np.pi * t / .9) ** 2
save("swing", S.bandpass(noise(len(t)), 120, 620) * sweep + .2 * np.sin(2 * np.pi * (70 + 40 * sweep) * t) * sweep, -8)
t = T(.8)
x = np.zeros(len(t))
for k in range(7):
    q = np.clip(t - .07 * k - rng.uniform(0, .02), 0, None)
    x += (q > 0) * modes(q, [(rng.uniform(900, 1500), .6, .05, 0), (rng.uniform(2200, 3400), .4, .035, 1), (310, .5, .05, 0)]) * (1 - .1 * k)
save("chain", S.reverb(S.fade_tail(x, .1), .5, .18), -9)
t = T(1.4)
save("bong", S.reverb(S.fade_tail(modes(t, [(96, 1.0, .5, 0), (211, .8, .42, .3), (365, .5, .3, 1), (598, .35, .2, 2), (1240, .15, .08, 0)]), .3), 1.0, .2), -3)
# Its engine: putt, putt. Loops.
per = .115
n = int(per * 12 * SR)
x = np.zeros(n)
for k in range(12):
    q = (np.arange(n) / SR - k * per) % (per * 12)
    x += modes(q, [(72 + 3 * (k % 2), 1, .035, 0), (141, .5, .025, 0), (460, .18, .012, 0)]) + .12 * np.interp(q, [0, .01, .05], [0, 1, 0], right=0) * S.lowpass(noise(n), 1500)
save("engine", x, -10)
t = T(.75)
x = sum(np.sign(np.sin(2 * np.pi * f * t)) * .3 + np.sin(2 * np.pi * f * t) for f in (311, 392)) * np.minimum(1, t / .02) * np.minimum(1, (.75 - t) / .08)
save("horn", S.reverb(S.lowpass(x, 2400), .7, .2), -7)
# The shift's whistle: two pipes and steam.
t = T(1.9)
e = np.minimum(1, t / .06) * np.minimum(1, (1.9 - t) / .5)
x = (np.sin(2 * np.pi * 587 * t + .02 * np.sin(31 * t)) + .8 * np.sin(2 * np.pi * 740 * t) + .5 * S.bandpass(noise(len(t)), 1500, 6000)) * e
save("whistle", S.reverb(x, 1.6, .3), -7)
# A jar being filled, a cork, a wet squeak of glass.
for k in range(3):
    t = T(.55)
    f = 260 + 90 * k + (520 + 120 * k) * (t / .55) ** 1.4
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * (.55 + .45 * np.sin(2 * np.pi * (15 + 3 * k) * t) ** 2) * np.minimum(1, t / .02) * np.minimum(1, (.55 - t) / .1)
    save("fill_%d" % (k + 1), S.reverb(x + .15 * S.bandpass(noise(len(t)), 500, 1800) * np.exp(-t / .3), .5, .15), -8)
t = T(.3)
save("cork", S.reverb(np.sin(2 * np.pi * np.cumsum(260 + 900 * (t / .06).clip(0, 1)) / SR) * np.exp(-t / .035) + .3 * S.highpass(noise(len(t)), 2500) * np.exp(-t / .008), .4, .18), -6)
t = T(.5)
save("ding", S.reverb(modes(t, [(1568, 1, .2, 0), (3136, .4, .1, 0), (4699, .2, .05, 0)]), .8, .2), -9)
t = T(.36)
save("oops", S.reverb(S.lowpass(np.sign(np.sin(2 * np.pi * np.cumsum(196 - 90 * t / .36) / SR)), 900) * np.minimum(1, (.36 - t) / .08), .4, .12), -10)
# Two hooves, clapping politely. And more than two.
for name, hooves, secs in (("clap", 1, 1.5), ("claps", 7, 3.2)):
    x = np.zeros(int((secs + .3) * SR))
    for h in range(hooves):
        at = rng.uniform(0, .2)
        while at < secs - .2:
            q = np.arange(int(.12 * SR)) / SR
            f = rng.uniform(380, 520)
            c = modes(q, [(f, 1, .018, 0), (f * 2.3, .5, .01, 0), (170, .6, .02, 0)])
            i = int(at * SR)
            x[i:i + len(c)] += c * rng.uniform(.6, 1) * min(1, (secs - at) / .8)
            at += rng.uniform(.17, .23)
    save(name, S.reverb(x, .7, .18), -7)
# Water: a pump's stroke, a glug, a splash.
t = T(.62)
save("pump", S.reverb(modes(t, [(118, 1, .06, 0), (236, .4, .05, 0)]) + .8 * S.bandpass(noise(len(t)), 300, 1300) * np.sin(np.pi * np.clip((t - .06) / .5, 0, 1)) ** 2 * .6, .4, .14), -7)
t = T(1.0)
x = np.zeros(len(t))
for k in range(8):
    q = np.clip(t - k * .12, 0, .1)
    x += np.where((t > k * .12) & (t < k * .12 + .1), np.sin(2 * np.pi * (210 + 26 * k + 900 * q) * q) * np.sin(np.pi * q / .1), 0)
save("glug", x + .1 * S.bandpass(noise(len(t)), 400, 1500), -9)
t = T(1.3)
save("splash", S.reverb(S.bandpass(noise(len(t)), 350, 5200) * np.minimum(1, t / .012) * np.exp(-t / .26) + .5 * S.lowpass(noise(len(t)), 300) * np.exp(-t / .1), .9, .2), -4)
# The Super Speedy Cider Squeezy 6000: a little steam engine with a fairground organ in it, chuffing (a loop of one
# second: eight chuffs, every fourth the strong one), what it does to a tree, and the tree going up the hose.
n = int(1.0 * SR)
t = np.arange(n) / SR
u = (t * 8) % 1
strong = np.where((t * 8).astype(int) % 4 == 0, 1.0, .55)
x = S.bandpass(noise(n), 260, 2600) * np.minimum(1, u / .06) * np.exp(-u / .22) * strong
x += .22 * np.sin(2 * np.pi * 64 * t) * (.6 + .4 * np.sin(2 * np.pi * 8 * t))
for f, a in ((392, .05), (494, .04), (587, .035)):
    x += a * (np.sin(2 * np.pi * f * t) + .35 * np.sin(2 * np.pi * 3 * f * t)) * (.75 + .25 * np.sin(2 * np.pi * 4 * t))
save("saw", x, -11)
for k in range(3):
    t = T(.7)
    f = 190 + 25 * k + 520 * np.clip(t / .38, 0, 1) ** 2
    suck = S.bandpass(noise(len(t)), 300, 3400) * np.clip(t / .3, 0, 1) ** 1.5 * (t < .4) * .8
    x = suck + .35 * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.clip(t / .3, 0, 1) * (t < .4)
    q = np.clip(t - .4, 0, None)
    x += (t >= .4) * modes(q, [(118 - 9 * k, 1.5, .09, 0), (236, .6, .05, 0)])
    save("chomp_%d" % (k + 1), S.reverb(x, .4, .12), -4)
t = T(1.0)
f = 130 + 640 * np.clip(t / .62, 0, 1) ** 1.6
x = .5 * np.sin(2 * np.pi * np.cumsum(f * (1 + .05 * np.sin(2 * np.pi * 13 * t))) / SR) * np.sin(np.pi * np.clip(t / .66, 0, 1)) ** .6
x += S.bandpass(noise(len(t)), 500, 4200) * .5 * np.sin(np.pi * np.clip(t / .66, 0, 1)) ** 2
q = np.clip(t - .68, 0, None)
x += (t >= .68) * np.sin(2 * np.pi * np.cumsum(330 - 900 * np.clip(q, 0, .2)) / SR) * np.exp(-q / .06) * 1.1
save("gulp", S.reverb(S.fade_tail(x, .1), .4, .12), -5)
t = T(1.6)
x = np.zeros(len(t))
for k in range(16):
    at = 1.25 * (1 - .82 ** k) / (1 - .82 ** 16)
    q = np.clip(t - at, 0, None)
    x += (q > 0) * modes(q, [(rng.uniform(420, 900), .5, .02, 0), (rng.uniform(1200, 2000), .3, .012, 0)])
save("lean", S.reverb(S.fade_tail(x + .3 * np.sin(2 * np.pi * np.cumsum(170 - 60 * t / 1.6) / SR) * np.sin(np.pi * t / 1.6) ** 2, .2), .7, .18), -7)
# A rainbow on a roll, somepony under it, and a stamp of the hoof.
n = int(1.6 * SR)
t = np.arange(n) / SR
save("roll", S.bandpass(np.roll(noise(n), 0), 160, 900) * (.6 + .4 * np.sin(2 * np.pi * 2.5 * t) ** 2) + .25 * np.sin(2 * np.pi * 95 * t) * (.5 + .5 * np.sin(2 * np.pi * 2.5 * t)), -12)
for k in range(3):
    t = T(.4)
    f = 620 + 130 * k + 500 * np.exp(-t / .05)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / .07) * .7 + modes(t, [(86, 1.4, .07, 0), (150, .7, .04, 0)])
    save("stamp_%d" % (k + 1), S.reverb(x, .4, .12), -5)
# A crane's hook, a ring of iron landing on another.
t = T(1.6)
for k in range(2):
    f = 118 - 16 * k
    save("clunk_%d" % (k + 1), S.reverb(S.fade_tail(modes(t, [(f, 1.2, .16, 0), (f * 2.7, .8, .3, .2), (f * 4.3, .55, .24, 1), (f * 7.1, .3, .14, 2), (f * 11.7, .2, .07, 0)]), .3), .9, .18), -3)
t = T(2.4)
save("groan", S.reverb(S.lowpass(np.sign(np.sin(2 * np.pi * np.cumsum(58 + 13 * np.sin(2 * np.pi * .7 * t) + 5 * np.sin(2 * np.pi * 2.3 * t)) / SR)), 420) * np.sin(np.pi * t / 2.4) ** 1.3, 1.0, .25), -8)
t = T(2.6)
save("puff", S.reverb(S.bandpass(noise(len(t)), 90, 700) * np.minimum(1, t / .05) * np.exp(-t / .8) + modes(t, [(48, 1.0, .5, 0)]), 1.0, .2), -5)


# --- the tune: "Coming Soon!", 100 a minute, 16 bars of four, loops ------------------------------------------
B = .6
if not want or "tune" in want:
    N = int(64 * B * SR)
    x = np.zeros(N + SR * 2)

    def tuba(m, secs):
        t = T(secs)
        f = S.midi_hz(m)
        return sum(a * np.sin(2 * np.pi * f * k * t) for k, a in ((1, 1), (2, .5), (3, .28), (4, .1))) * np.minimum(1, t / .02) * np.exp(-t / .3)

    def reed(m, secs):
        t = T(secs)
        f = S.midi_hz(m) * (1 + .004 * np.sin(2 * np.pi * 5.5 * t))
        p = np.cumsum(f) / SR
        return S.lowpass(2 * (p % 1) - 1, 1900) * np.minimum(1, t / .015) * np.minimum(1, (secs - t) / .05)
    chords = ["C", "C", "G", "C", "F", "C", "D", "G", "C", "C", "G", "E", "F", "C", "G", "C"]
    notes = {"C": (36, (60, 64, 67)), "G": (31, (59, 62, 67)), "F": (41, (60, 65, 69)), "D": (38, (60, 66, 69)), "E": (40, (59, 64, 68))}
    for b, c in enumerate(chords):
        bass, ch = notes[c]
        for k in range(4):
            at = (b * 4 + k) * B
            if k % 2 == 0:
                S.place(x, tuba(bass + (7 if k else 0), .5), at, .62)
            for m in ch:
                S.place(x, S.pluck(S.midi_hz(m), .3, .6, seed=m), at + B / 2 if k % 2 == 0 else at, .13)
        S.place(x, S.woodblock(840), (b * 4 + 3.5) * B, .14)
    mel = [(0, 76, 1), (1, 79, .5), (1.5, 76, .5), (2, 72, 1), (3, 67, 1), (4, 69, .5), (4.5, 71, .5), (5, 72, 1), (6, 76, 2), (8, 74, 1), (9, 77, .5), (9.5, 74, .5), (10, 71, 1), (11, 67, 1),
           (12, 72, .5), (12.5, 74, .5), (13, 76, 1), (14, 72, 2), (16, 81, 1), (17, 77, .5), (17.5, 81, .5), (18, 84, 1), (19, 81, 1), (20, 79, 1), (21, 76, .5), (21.5, 79, .5), (22, 76, 2),
           (24, 78, 1), (25, 81, .5), (25.5, 78, .5), (26, 74, 1), (27, 69, 1), (28, 71, .5), (28.5, 74, .5), (29, 79, 1), (30, 79, 2)]
    mel2 = [(a + 32, m, d) for a, m, d in mel if a < 11.9] + [(44, 76, 1), (45, 74, .5), (45.5, 71, .5), (46, 68, 2), (48, 69, 1), (49, 72, .5), (49.5, 77, .5), (50, 81, 2), (52, 79, 1), (53, 76, 1), (54, 72, 2),
                                                                      (56, 74, .5), (56.5, 76, .5), (57, 77, .5), (57.5, 79, .5), (58, 83, 1), (59, 79, 1), (60, 84, 1), (61, 79, .5), (61.5, 76, .5), (62, 72, 1.5)]
    for a, m, d in mel:
        S.place(x, S.xylo(S.midi_hz(m), .4), a * B, .34)
    for a, m, d in mel2:
        S.place(x, S.xylo(S.midi_hz(m), .4), a * B, .26)
        S.place(x, reed(m - 12, d * B * .92), a * B, .085)
    x[:len(x) - N] += x[N:]
    x = x[:N]
    w = os.path.join(OUT, "tune.tmp.wav")
    wavfile.write(w, SR, (np.clip(S.peak_norm(x, -4), -1, 1) * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w, "-c:a", "libvorbis", "-q:a", "5", os.path.join(OUT, "tune.ogg")], check=True, stdin=subprocess.DEVNULL)
    os.remove(w)
print("IMPROVE_SFX_DONE", len(os.listdir(OUT)))
