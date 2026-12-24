#!/usr/bin/env python3
"""The Sonic Rainboom (game/world/rainboom_day.gd, rainboom_play.gd): the crowd at the Cloudiseum, wings that burn, the
wind of the dive, the cone, THE BOOM, and two pieces of music of our own (the dive; the turn upward). Nothing recorded.
  python3 tools/synth/rainboom_sfx.py            -> game/assets/audio/scenes/rainboom/"""
import os
import subprocess
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, fftconvolve
R = 44100
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/audio/scenes/rainboom/")
os.makedirs(D, exist_ok=True)
rng = np.random.default_rng(16)


def save(name, x, peak=.8, tail=.02, ogg=False):
    x = np.asarray(x, float)
    x = x / np.max(np.abs(x)) * peak
    n = int(tail * R)
    if n:
        x[-n:] *= np.linspace(1, 0, n)
    p = D + name + ".wav"
    wavfile.write(p, R, (x * 32767).astype(np.int16))
    if ogg:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-q:a", "5", D + name + ".ogg"], check=True)
        os.remove(p)


def T(s):
    return np.arange(int(s * R)) / R


def filt(x, f, kind="low", n=2):
    return sosfilt(butter(n, f, kind, fs=R, output="sos"), x)


def noise(s):
    return rng.standard_normal(int(s * R))


def put(x, y, at, k=1.0):
    i = int(at * R)
    n = min(len(y), len(x) - i)
    if n > 0:
        x[i:i + n] += y[:n] * k


def room(x, secs=.9, wet=.25, low=2400):
    t = T(secs)
    ir = filt(rng.standard_normal(len(t)), low) * np.exp(-t * 5.5 / secs)
    ir /= np.sqrt(np.sum(ir ** 2))
    return np.concatenate([x, np.zeros(len(t) - 1)]) + wet * fftconvolve(x, ir)


def loop(make, secs, fade=1.0):
    """A loop of `secs`: its head is laid over its own tail."""
    x = make(secs + fade)
    n, f = int(secs * R), int(fade * R)
    k = np.linspace(0, 1, f)
    out = x[:n].copy()
    out[:f] = x[:f] * np.sqrt(k) + x[n:n + f] * np.sqrt(1 - k)
    return out


def sweep(f):
    return np.sin(2 * np.pi * np.cumsum(f) / R)


def bell(f, d=1.6, soft=1.0):
    t = T(d)
    return sum(np.sin(2 * np.pi * f * h * t) * a * np.exp(-t * k) for h, a, k in ((1, 1, 2.4), (2, .24 * soft, 5), (3.98, .16 * soft, 9), (6.8, .05 * soft, 16))) * np.minimum(1, t / .003)


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


# --- the air ------------------------------------------------------------------------------------------------------

def wind(s):
    t = T(s)
    gust = 1 + .35 * np.sin(2 * np.pi * .31 * t) + .25 * np.sin(2 * np.pi * .83 * t + 1)
    return filt(noise(s), [90, 520], "band") * 1.5 * gust + filt(noise(s), [900, 2600], "band") * .45 * gust + filt(noise(s), 5000, "high") * .06


save("wind", loop(wind, 6.0), .7, 0, True)


def cone(s):
    # Air with a pitch in it: three whistles a fifth apart that beat, over a low shudder. The game raises its pitch.
    t = T(s)
    x = sum(np.sin(2 * np.pi * f * t + 1.4 * np.sin(2 * np.pi * r * t)) * a for f, r, a in ((196, 5, .5), (294, 6, .34), (392.8, 7, .24), (589, 8, .1)))
    return x * (1 + .3 * np.sin(2 * np.pi * 13 * t)) + filt(noise(s), [160, 900], "band") * 1.1 + filt(noise(s), 90) * 5 * (1 + .6 * np.sin(2 * np.pi * 11 * t))


save("cone", loop(cone, 4.0, .8), .6, 0, True)
t = T(1.1)
save("whoosh", filt(noise(1.1), [180, 2400], "band") * np.sin(np.pi * np.minimum(1, t / 1.1) ** .6) ** 2 + .3 * sweep(120 + 520 * t) * np.sin(np.pi * t / 1.1) ** 3, .7)
t = T(.5)
save("puff", filt(noise(.5), [120, 1400], "band") * np.exp(-t * 11) + .5 * sweep(150 * np.exp(-t * 7) + 45) * np.exp(-t * 9), .7)
t = T(.9)
save("push", room(sweep(90 + 420 * np.minimum(1, t / .35) ** 2) * np.exp(-t * 4.2) + .5 * sweep(180 + 840 * np.minimum(1, t / .35) ** 2) * np.exp(-t * 6) + .7 * filt(noise(.9), [300, 3000], "band") * np.exp(-((t - .1) / .13) ** 2), .8, .25, 5000), .8)
t = T(.6)
save("back", sweep(300 * np.exp(-t * 4) + 60) * np.exp(-t * 5) + .6 * filt(noise(.6), 500) * np.exp(-t * 6) * 3, .6)
# A crack of color in the cone: glass, but glad about it.
for k, base in enumerate((74, 78, 81)):
    x = np.zeros(int(1.4 * R))
    for i in range(11):
        put(x, bell(hz(base + (0, 4, 7, 12, 16, 19)[i % 6] + 12 * (i // 6)), .8), .02 * i ** 1.15, .8 - .05 * i)
    put(x, filt(noise(.12), 3500, "high") * np.exp(-T(.12) * 45), 0, .7)
    save("crack_%d" % (k + 1), room(x, 1.0, .3, 7000), .6)

# --- her wings, and what came of it ------------------------------------------------------------------------------------

x = np.zeros(int(3.2 * R))
for i in range(30):
    put(x, bell(hz((86, 88, 91, 93, 98, 100, 103)[rng.integers(7)]), .9, .6), 2.2 * i / 30, .25 + .4 * rng.random())
t = T(3.0)
for m, a in ((74, .8), (78, .6), (81, .5), (86, .3)):
    put(x, np.sin(2 * np.pi * hz(m) * t + .8 * np.sin(2 * np.pi * 5 * t)) * np.sin(np.pi * t / 3) ** 1.2, 0, a * .6)
save("gossamer", room(x, 1.6, .4, 8000), .55)
t = T(2.0)
x = filt(noise(2.0), 2500, "high") * np.exp(-t * 1.6) * .5 * (1 + filt(noise(2.0), 25) * 9)
for i in range(60):
    c = np.exp(-T(.02) * 260) * rng.standard_normal(int(.02 * R))
    put(x, c, 1.8 * rng.random() ** 1.3, .5 + rng.random())
save("burn", x, .55)
# Down she goes: a slide whistle, and it does not get to the bottom.
t = T(2.4)
f = 1500 * np.exp(-t * .62) * (1 + .016 * np.sin(2 * np.pi * 6.5 * t))
save("falling", room((sweep(f) + .15 * sweep(2 * f) + .05 * filt(noise(2.4), [800, 5000], "band")) * np.minimum(1, t / .05) * np.minimum(1, (2.4 - t) / .5), 1.0, .3, 5000), .4)
t = T(.8)
x = sweep(520 * np.exp(-t * 14) + 190) * np.exp(-t * 11) + .5 * filt(noise(.8), 900) * np.exp(-t * 40) * 3
for i in range(5):
    put(x, bell(hz(91 + (0, 3, 7, 5, 10)[i]), .3, .5), .07 + .075 * i, .22)
save("bonk", x, .75)

# --- THE BOOM ------------------------------------------------------------------------------------------------------------
# First everything is sucked in, then nothing at all, then it.
t = T(.9)
save("hush", filt(noise(.9), [300, 6000], "band") * (t / .9) ** 3.5 + .5 * sweep(200 + 1900 * (t / .9) ** 3) * (t / .9) ** 3, .6, .004)
S = 6.5
t = T(S)
x = np.zeros(len(t))
x += 1.3 * sweep(34 + 90 * np.exp(-t * 7)) * np.exp(-t * 1.5)
x += 1.1 * np.tanh(filt(noise(S), 260) * 5) * np.exp(-t * 2.2)
x += .7 * filt(noise(S), [500, 7000], "band") * np.exp(-t * 7)
x += .28 * filt(noise(S), [200, 1500], "band") * np.exp(-((t - .9) / .7) ** 2)
# Seven notes for seven colors, up, and all of them hang there.
for i, m in enumerate((62, 66, 69, 74, 78, 81, 86, 90, 93)):
    put(x, bell(hz(m), 5.0, .8) * 1.0, .12 + .07 * i, .42)
    d = T(4.2)
    v = np.minimum(1, d / .3) * np.exp(-d * .75) * np.minimum(1, (4.2 - d) / .8)
    put(x, sum(np.sin(2 * np.pi * hz(m) * h * d * (1 + c)) / h ** 1.7 for h in range(1, 5) for c in (-.0022, .0024)) * v, .14 + .06 * i, .1)
for i in range(70):
    put(x, bell(hz(rng.choice([86, 90, 93, 98, 102, 105])), .7, .5), .3 + 4.0 * rng.random() ** 1.4, .07 * rng.random())
save("boom", room(x, 3.0, .42, 5200), .85, 1.2, True)
# The same, from the ground, a long way under it.
t = T(4.0)
save("boom_far", room(filt(sweep(32 + 50 * np.exp(-t * 4)) * np.exp(-t * 1.3) + np.tanh(filt(noise(4.0), 140) * 7) * np.exp(-t * 1.7), 380), 2.2, .5, 700), .85, .8, True)
for k, m in enumerate((74, 78, 81, 86)):
    x = np.zeros(int(1.2 * R))
    for i, a in enumerate((0, 7, 12)):
        put(x, bell(hz(m + a), 1.1), .045 * i, .8)
    put(x, filt(noise(.25), [400, 2600], "band") * np.exp(-T(.25) * 16), 0, .5)
    save("catch_%d" % (k + 1), room(x, .9, .3, 7000), .58)
t = T(2.6)
g = np.exp(-((t - 1.0) / .5) ** 2)
save("pull_up", room(filt(noise(2.6), [70, 700], "band") * g * 2 + filt(noise(2.6), [900, 4200], "band") * g ** 2 * .8 + .7 * sweep(70 + 170 * np.clip((t - .7) / 1.2, 0, 1)) * g, 1.0, .25), .85)
t = T(1.6)
save("skim", filt(noise(1.6), [1800, 7000], "band") * np.sin(np.pi * t / 1.6) * (1 + .7 * np.sin(2 * np.pi * 19 * t)) + filt(noise(1.6), 260) * 2 * np.sin(np.pi * t / 1.6), .45)
# The color going over the grass.
x = np.zeros(int(4.5 * R))
for i in range(64):
    put(x, bell(hz((62, 66, 69, 71, 74, 78, 81, 83, 86, 90)[int(i / 64 * 9.9)] + 12), 1.3, .6), 3.0 * i / 64, .3)
t = T(4.0)
put(x, filt(noise(4.0), [300, 1800], "band") * np.sin(np.pi * t / 4.0) ** 2, 0, .35)
save("color_out", room(x, 1.8, .4, 7000), .56, .5)

# --- the crowd ------------------------------------------------------------------------------------------------------------

def crowd(secs, up):
    """A stand full of them, all vowels: forty short voices, no words."""
    t = T(secs)
    out = np.zeros(len(t))
    for i in range(46):
        f0 = rng.uniform(210, 470) * (1 + up * .25 * np.minimum(1, t / .5)) * (1 + .02 * np.sin(2 * np.pi * rng.uniform(4, 7) * t + rng.uniform(0, 6)))
        ph = 2 * np.pi * np.cumsum(f0) / R
        F = rng.uniform(600, 900), rng.uniform(1100, 1900)
        v = sum(np.sin(ph * h) * sum(1 / (1 + ((f0.mean() * h - q) / 130) ** 2) for q in F) for h in range(1, 9))
        a = rng.uniform(0, .5)
        out += v * np.clip((t - a) / .25, 0, 1) * np.clip((secs - t) / rng.uniform(.6, 1.6), 0, 1) * (1 + .4 * np.sin(2 * np.pi * rng.uniform(1, 3) * t + rng.uniform(0, 6)))
    return out + filt(noise(secs), [500, 3500], "band") * np.abs(out).max() * .12 * np.sin(np.pi * t / secs)


save("cheer", room(crowd(3.6, 1.0), 1.4, .45, 3500), .55, .4)
save("gasp", room(filt(noise(.7), [500, 3200], "band") * np.sin(np.pi * T(.7) / .7) ** 2 + .02 * crowd(.7, 1.2)[:int(.7 * R)], 1.2, .5, 3000), .5, .2)

# --- the pump has it ----------------------------------------------------------------------------------------------------------

x = np.zeros(int(3.4 * R))
for i in range(9):
    d = T(.26)
    f = 480 - 34 * i
    put(x, sweep(f * (1 + .7 * d / .26)) * np.sin(np.pi * d / .26) ** 1.3, .27 * i, .8)
    put(x, bell(hz(93 - 3 * i), .4, .5), .27 * i + .05, .25)
put(x, sweep(60 + 60 * np.exp(-T(.6) * 5)) * np.exp(-T(.6) * 5), 2.6, 1.1)
save("drink", room(x, .9, .25), .7)

# --- music: the dive, and the turn upward ----------------------------------------------------------------------------------------

def strings(m, d, bright=1.0, a=.05):
    t = T(d)
    v = np.minimum(1, t / a) * np.minimum(1, (d - t) / .08)
    x = np.zeros(len(t))
    for c in (-.003, 0, .0033):
        ph = 2 * np.pi * np.cumsum(hz(m) * (1 + c) * (1 + .004 * np.sin(2 * np.pi * 5.4 * t))) / R
        x += sum(np.sin(ph * h + h) / h ** (1.75 - .45 * bright) for h in range(1, 11) if hz(m) * h < 9000)
    return x * v * .33


def horn(m, d):
    t = T(d)
    f = hz(m) * (1 - .012 * np.exp(-t * 40)) * (1 + .004 * np.sin(2 * np.pi * 5.0 * t) * np.minimum(1, t / .4))
    ph = 2 * np.pi * np.cumsum(f) / R
    b = np.minimum(1, t / .07)
    return sum(np.sin(ph * h) * a * b ** (h * .5) for h, a in ((1, 1), (2, .72), (3, .5), (4, .32), (5, .2), (6, .12), (7, .07))) * b * np.minimum(1, (d - t) / .07) * .5


def drum(f=62, d=.5, hard=1.0):
    t = T(d)
    return sweep(f + 50 * np.exp(-t * 30)) * np.exp(-t * 8) + .3 * hard * filt(noise(d), 700) * np.exp(-t * 26) * 2


def snare(d=.14):
    t = T(d)
    return filt(noise(d), [900, 6500], "band") * np.exp(-t * 28) + .4 * np.sin(2 * np.pi * 190 * t) * np.exp(-t * 40)


def hat(d=.05):
    return filt(noise(d), 7000, "high") * np.exp(-T(d) * 80)


def wrap(n, notes):
    x = np.zeros(n)
    for at, y, k in notes:
        np.add.at(x, (int(at * R) + np.arange(len(y))) % n, y * k)
    return x


B = 60 / 168
N = []
ROOTS = [50, 50, 46, 48, 50, 50, 53, 48, 46, 46, 48, 48, 50, 53, 45, 45]
bars = len(ROOTS)
for b, r in enumerate(ROOTS):
    o = b * 4 * B
    third = 3 if r in (50,) else 4
    pat = (0, 12, 7, 12, 12 + third, 12, 7, 12)
    for i, p in enumerate(pat):
        N.append((o + i * B / 2, strings(r + 12 + p, B * .48, 1.2, .01), .33 if i % 2 else .42))
    for i in range(4):
        N.append((o + i * B, strings(r - 12, B * .9, .7, .01), .55))
        N.append((o + i * B, drum(56 if i % 2 == 0 else 70, .4), .75 if i == 0 else .5))
        N.append((o + (i + .5) * B, hat(), .16))
        if i % 2:
            N.append((o + i * B, snare(), .3))
    if b >= 8:
        for i, m in enumerate(((74, 77), (74, 77), (76, 79), (76, 79), (77, 81), (77, 81), (73, 76), (73, 79))[b - 8]):
            N.append((o + i * 2 * B, horn(m, B * 1.95), .42))
save("dive", wrap(int(bars * 4 * B * R), N), .72, 0, True)

# THE TURN UPWARD, in D, twelve bars, and it opens out at the end.
B = 60 / 126
x = np.zeros(int((14 * 4 * B + 3.5) * R))
CH = [(50, 54, 57), (50, 54, 57), (43, 59, 62), (45, 57, 61), (47, 54, 62), (43, 59, 62), (45, 57, 61), (45, 57, 64), (50, 57, 66), (54, 57, 62), (55, 59, 62), (57, 61, 64), (50, 57, 66), (50, 57, 66)]
MEL = [(0, 62, 1), (1, 69, 1), (2, 74, 2), (4, 73, .5), (4.5, 74, .5), (5, 76, 1), (6, 69, 2), (8, 71, 1), (9, 74, 1), (10, 79, 2), (12, 78, 1), (13, 76, 1), (14, 76, 2),
       (16, 74, 1), (17, 78, 1), (18, 81, 2), (20, 79, .5), (20.5, 78, .5), (21, 79, 1), (22, 83, 2), (24, 81, 1.5), (25.5, 79, .5), (26, 76, 2), (28, 78, 1), (29, 79, 1), (30, 81, 2),
       (32, 86, 3), (35, 85, .5), (35.5, 86, .5), (36, 81, 3), (39, 78, 1), (40, 83, 2), (42, 81, 1), (43, 79, 1), (44, 81, 2), (46, 85, 2), (48, 86, 8)]
for b, c in enumerate(CH):
    o = b * 4 * B
    for m in c:
        put(x, strings(m + 12, 4 * B + .06, .8, .09), o, .24)
    put(x, strings(c[0] - 12, 4 * B, .6, .03), o, .5)
    for i in range(4):
        put(x, drum(58, .55, .7), o + i * B, .6 if i == 0 else .28)
        if i % 2 and b < 13:
            put(x, snare(), o + i * B, .2)
        for h in (0, .5):
            put(x, hat(), o + (i + h) * B, .07)
    for i in range(8):
        put(x, bell(hz(c[i % 3] + 36 - 12 * (c[i % 3] > 60)), .7, .5), o + i * B / 2, .09)
for at, m, d in MEL:
    put(x, horn(m - 12, d * B + .05), at * B, .62)
    put(x, strings(m, d * B + .06, 1.1, .04), at * B, .3)
put(x, filt(noise(2.4), 4000, "high") * np.exp(-T(2.4) * 2.2), 0, .22)
put(x, filt(noise(2.4), 4000, "high") * np.exp(-T(2.4) * 2.2), 32 * B, .2)
save("upward", room(x, 1.8, .22, 4200), .8, 1.5, True)
print("RAINBOOM_SFX_OK", len(os.listdir(D)))
