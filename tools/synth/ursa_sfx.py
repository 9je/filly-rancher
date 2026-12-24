#!/usr/bin/env python3
"""The night of the Ursa (game/world/ursa_night.gd, ursa_play.gd): her weight, her voice (a very big baby,
drawn with sines and formants, nothing recorded), the milk, the chase and an original lullaby in eight phrases.
  python3 tools/synth/ursa_sfx.py            -> game/assets/audio/scenes/ursa/"""
import os
import subprocess
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, fftconvolve
R = 44100
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/audio/scenes/ursa/")
os.makedirs(D, exist_ok=True)
rng = np.random.default_rng(12)


def save(name, x, peak=.8, tail=.02, ogg=False):
    x = np.asarray(x, float)
    x = x / np.max(np.abs(x)) * peak
    n = int(tail * R)
    if n:
        x[-n:] *= np.linspace(1, 0, n)
    p = D + name + ".wav"
    wavfile.write(p, R, (x * 32767).astype(np.int16))
    if ogg:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-q:a", "4", D + name + ".ogg"], check=True)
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


# --- her weight ---------------------------------------------------------------------------------------------

def thud(secs, f0, f1, drop, soft):
    t = T(secs)
    ph = 2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t * drop)) / R
    x = np.sin(ph) * np.exp(-t * 4.2) + .35 * np.sin(2 * ph) * np.exp(-t * 9)
    x += .5 * filt(noise(secs), soft) * np.exp(-t * 14) * 3
    x += .12 * filt(noise(secs), [500, 2600], "band") * np.exp(-t * 7) * (t > .02)
    return x * np.minimum(1, t / .004)


save("step", room(thud(.9, 95, 38, 16, 260), .8, .3, 700), .85)
x = thud(1.4, 130, 34, 11, 420)
for k in range(16):
    c = int((.05 + .5 * rng.random() ** 1.6) * R)
    s = filt(rng.standard_normal(1600), [700, 3800], "band") * np.exp(-np.arange(1600) / 260)
    x[c:c + 1600] += s * .10 * rng.random()
save("slam", room(x, 1.2, .35, 900), .95)
save("far_step", room(filt(thud(1.2, 70, 32, 9, 160), 160), 1.4, .6, 300), .8)

# Cups on a shelf, a lid, a window.
x = np.zeros(int(1.3 * R))
for k in range(26):
    a = .02 + .9 * (k / 26) ** 1.3 + rng.uniform(0, .02)
    t = T(.22)
    f = rng.choice([1870, 2230, 2790, 3350, 4190]) * rng.uniform(.98, 1.02)
    put(x, (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 2.71 * t)) * np.exp(-t * 32), a, rng.uniform(.3, 1) * np.exp(-a * 2.6))
save("cups", x, .4)


# --- her voice ------------------------------------------------------------------------------------------------

def voice(secs, pitch, vowels, rough=.12, breath=.05):
    """pitch: (at, hz) points; vowels: (at, (f1, f2, f3)) points. A buzz through three moving formants."""
    t = T(secs)
    f = np.interp(t, [p[0] for p in pitch], [p[1] for p in pitch])
    f = f * (1 + .018 * np.sin(2 * np.pi * 5.3 * t)) * (1 + rough * .12 * filt(noise(secs), 40) * 6)
    ph = 2 * np.pi * np.cumsum(f) / R
    out = np.zeros_like(t)
    F = [np.interp(t, [v[0] for v in vowels], [v[1][i] for v in vowels]) for i in range(3)]
    for h in range(1, 48):
        fh = f * h
        if fh.min() > 5200:
            break
        g = sum(a / (1 + ((fh - F[i]) / bw) ** 2) for i, (a, bw) in enumerate(((1., 95), (.6, 130), (.25, 190))))
        out += g * np.sin(ph * h + .4 * h) / h ** .35 * (fh < 5200)
    out *= 1 + rough * np.sin(ph * .5)
    return out + breath * filt(noise(secs), [400, 2600], "band") * np.abs(out).max() * .4


def shape(x, a, r):
    t = np.arange(len(x)) / R
    return x * np.minimum(1, t / a) * np.minimum(1, (t[-1] - t) / r)


AH, OO, EH, MM, AW = (640, 1080, 2300), (330, 760, 2100), (520, 1500, 2400), (240, 900, 2000), (540, 860, 2200)
# Hello: a roar, for somepony who does not know her. It goes up at the end like a question.
save("roar", room(shape(voice(2.3, [(0, 78), (.35, 128), (1.2, 112), (1.7, 105), (2.3, 170)], [(0, MM), (.35, AH), (1.5, AW), (2.3, OO)], .5, .14), .12, .35), 1.6, .4, 1800), .92)
save("huff", shape(filt(noise(.75), [120, 900], "band") * np.sin(np.pi * np.minimum(1, T(.75) / .75)) ** 1.5 + .1 * voice(.75, [(0, 90), (.75, 70)], [(0, OO), (.75, MM)]), .06, .3), .6)
# Two sniffs, wet.
x = np.zeros(int(1.0 * R))
for a, k in ((.0, .8), (.36, 1.)):
    t = T(.3)
    n = filt(noise(.3), [500, 1900], "band") * np.sin(np.pi * t / .3) ** 2 * (1 + .6 * np.sin(2 * np.pi * 34 * t))
    put(x, n, a, k)
save("sniff", x, .6)
wa = [(0, 150), (.18, 235), (.75, 215), (1.15, 165)]
x = np.concatenate([shape(voice(1.15, wa, [(0, OO), (.16, AH), (.9, EH), (1.15, OO)], .22), .05, .2), np.zeros(int(.1 * R)),
                    shape(voice(1.5, [(0, 170), (.2, 262), (1.0, 232), (1.5, 150)], [(0, OO), (.18, AH), (1.1, EH), (1.5, OO)], .26), .05, .35)])
save("wail", room(x, 1.3, .35, 2200), .85)
save("whimper", room(shape(voice(.9, [(0, 215), (.25, 250), (.5, 205), (.7, 222), (.9, 180)], [(0, MM), (.3, OO), (.9, MM)], .08), .08, .25), .8, .25), .55)
save("giggle", room(np.concatenate([shape(voice(.2, [(0, 230 + 22 * k), (.2, 190 + 18 * k)], [(0, EH), (.2, AH)], .1), .02, .08) for k in (0, 1, 2, 1)]), .8, .25), .65)
save("yawn", room(shape(voice(2.6, [(0, 120), (.7, 205), (1.5, 185), (2.6, 82)], [(0, OO), (.6, AH), (1.7, AW), (2.6, MM)], .1, .3), .35, .7), 1.3, .3), .7)
t = T(4.0)
br = np.sin(np.pi * np.minimum(1, t / 1.7)) ** 1.2 * (t < 1.7) + .8 * np.sin(np.pi * np.clip((t - 2.0) / 1.7, 0, 1)) ** 1.2
x = filt(noise(4.0), [90, 620], "band") * br * (1 + .7 * np.sin(2 * np.pi * 21 * t) * (t < 1.7)) + .25 * np.sin(2 * np.pi * (52 + 9 * br) * t) * br
save("snore", x, .5)
# The big one, from behind the hill: the same question, an octave and a half down.
save("mother", room(shape(voice(3.4, [(0, 44), (.7, 66), (2.0, 60), (3.4, 82)], [(0, MM), (.8, AW), (2.4, OO), (3.4, MM)], .25, .1), .5, .9), 2.6, .7, 900), .85)

# --- what gets in her way, and you ------------------------------------------------------------------------------

t = T(.8)
x = filt(noise(.8), [300, 1500], "band") * np.sin(np.pi * np.minimum(1, t / .3)) * (t < .3) * .8
b = T(.5)
put(x, np.sin(2 * np.pi * np.cumsum(170 + 340 * np.abs(np.sin(2 * np.pi * 6.5 * b)) * np.exp(-b * 3)) / R) * np.exp(-b * 5), .24, 1.)
save("bat", x, .7)
x = np.zeros(int(1.4 * R))
for k in range(22):
    a = .9 * rng.random() ** 2.2
    f = rng.uniform(180, 900)
    t = T(.16)
    put(x, (np.sin(2 * np.pi * f * t) + .6 * filt(rng.standard_normal(len(t)), [f, f * 3], "band")) * np.exp(-t * 40), a, np.exp(-a * 1.8) * rng.uniform(.4, 1))
put(x, thud(.6, 120, 60, 20, 500), 0, .7)
save("crash", room(x, .5, .2), .8)
t = T(.7)
x = filt(noise(.7), [900, 5200], "band") * np.exp(-t * 6) * (1 + .5 * filt(noise(.7), 60) * 8)
put(x, thud(.4, 110, 60, 20, 300), 0, .8)
save("hay", x, .6)

# --- the milk -----------------------------------------------------------------------------------------------------

L = 1.6
t = T(L)
x = np.zeros_like(t)
for k in range(24):
    c = k * L / 24
    f = 95 + 35 * (k % 3)
    s = T(.09)
    y = (np.sin(2 * np.pi * f * s) + .5 * filt(rng.standard_normal(len(s)), 700)) * np.exp(-s * 42)
    i = int(c * R)
    idx = (i + np.arange(len(y))) % len(x)
    x[idx] += y * (.7 + .3 * (k % 2))
x += .22 * np.sin(2 * np.pi * 5 / L * t) * np.sin(2 * np.pi * 330 / L * t)
save("roll", x, .5, 0)
x = np.zeros(int(1.7 * R))
for k in range(7):
    t = T(.2)
    f = 150 + 32 * k
    put(x, np.sin(2 * np.pi * np.cumsum(f + 260 * t / .2) / R) * np.sin(np.pi * t / .2) ** 1.4, .1 + k * .19, .9)
put(x, filt(noise(1.6), [500, 2400], "band") * np.sin(np.pi * T(1.6) / 1.6) * .16, .05)
save("glug", x, .6)
x = np.zeros(int(1.0 * R))
for a, f in ((0, 190), (.42, 160)):
    t = T(.34)
    put(x, np.sin(2 * np.pi * np.cumsum(f + 380 * np.exp(-((t - .1) / .05) ** 2)) / R) * np.sin(np.pi * t / .34) ** 1.2, a)
    put(x, filt(rng.standard_normal(900), 900) * np.exp(-np.arange(900) / 200.), a + .22, .8)
save("gulp", x, .65)
t = T(.9)
f = 430 + 260 * t + 60 * np.sin(2 * np.pi * 9 * t)
x = np.sin(2 * np.pi * np.cumsum(f) / R + 2.2 * np.sin(2 * np.pi * np.cumsum(f * 1.41) / R)) * np.sin(np.pi * t / .9) * (.6 + .4 * np.sign(np.sin(2 * np.pi * 17 * t)))
put(x, thud(.35, 220, 120, 20, 900), .0, 1.1)
save("valve", x, .5)
t = T(1.5)
save("hoist", (np.sin(2 * np.pi * (240 + 110 * t) * t) * .3 + filt(noise(1.5), [700, 2300], "band") * .5) * (np.sin(2 * np.pi * 7.5 * t) > 0) * np.minimum(1, (1.5 - t) / .2), .35)

# --- music: a chase, and a lullaby --------------------------------------------------------------------------------

def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def tuba(m, d):
    t = T(d + .08)
    f = hz(m)
    x = sum(np.sin(2 * np.pi * f * h * t) * a for h, a in ((1, 1), (2, .55), (3, .32), (4, .16), (5, .07)))
    return x * np.minimum(1, t / .015) * np.exp(-t * 2.2) * np.minimum(1, (t[-1] - t) / .06)


def pizz(m, d=.4):
    t = T(d)
    f = hz(m)
    return sum(np.sin(2 * np.pi * f * h * t) * a * np.exp(-t * (9 + 5 * h)) for h, a in ((1, 1), (2, .5), (3, .28), (4, .12)))


def bell(m, d=2.2):
    t = T(d)
    f = hz(m)
    return sum(np.sin(2 * np.pi * f * h * t) * a * np.exp(-t * k) for h, a, k in ((1, 1, 2.0), (2, .22, 4), (3.98, .16, 8), (6.8, .05, 15))) * np.minimum(1, t / .003)


def reed(m, d):
    t = T(d)
    f = hz(m) * (1 + .006 * np.sin(2 * np.pi * 5.2 * t))
    ph = 2 * np.pi * np.cumsum(f) / R
    return sum(np.sin(ph * h) * a for h, a in ((1, 1), (3, .4), (5, .2), (7, .08), (2, .1))) * np.minimum(1, t / .02) * np.minimum(1, (d - t) / .04)


def wrap(n, notes):
    """Notes laid on a loop: a tail goes round to the front."""
    x = np.zeros(n)
    for at, y, k in notes:
        x[(int(at * R) + np.arange(len(y))) % n] += y * k
    return x


BT = 60 / 152
bars = 16
n = int(bars * 4 * BT * R)
N = []
roots = [38, 38, 41, 38, 36, 36, 33, 33, 38, 38, 41, 43, 34, 33, 38, 33]
tunes = [[(0, 62), (1, 65), (1.5, 64), (2, 62), (3, 57)], [(0, 62), (.5, 62), (1, 69), (2, 68), (3, 65)], [(0, 65), (1, 69), (1.5, 67), (2, 65), (3, 60)], [(0, 62), (1, 61), (2, 62)],
         [(0, 64), (1, 67), (1.5, 65), (2, 64), (3, 60)], [(0, 64), (.5, 64), (1, 70), (2, 69), (3, 67)], [(0, 61), (1, 64), (2, 67), (3, 69)], [(0, 69), (1, 67), (2, 64), (3, 61)]]
for b in range(bars):
    o = b * 4 * BT
    r = roots[b]
    for q in range(4):
        N.append((o + q * BT, tuba(r if q % 2 == 0 else r - 5 if r > 36 else r + 7, BT * .8), .8))
        third = 3 if r in (38, 33, 43) else 4
        if r == 33:
            third = 4
        for m in (r + 24, r + 24 + third, r + 31):
            N.append((o + (q + .5) * BT, pizz(m), .16))
        h = filt(rng.standard_normal(int(.05 * R)), 5000, "high") * np.exp(-T(.05) * 90)
        N.append((o + q * BT, h, .10))
        N.append((o + (q + .5) * BT, h, .17))
    for at, m in tunes[b % 8]:
        N.append((o + at * BT, reed(m + (12 if b >= 8 else 0), BT * .62), .22))
save("chase", wrap(n, N), .62, 0, True)

# The lullaby, in G, three in a bar, one phrase of two bars for each push: mine, not one of theirs.
Q = .52
MEL = [[(0, 74), (1, 71), (2, 67), (3, 69), (5, 71)], [(0, 74), (1, 71), (2, 67), (3, 64)], [(0, 72), (1, 69), (2, 66), (3, 67), (5, 69)], [(0, 71), (3, 69)],
       [(0, 74), (1, 76), (2, 74), (3, 71), (5, 67)], [(0, 72), (1, 71), (2, 69), (3, 64)], [(0, 66), (1, 69), (2, 72), (3, 71), (5, 69)], [(0, 67)]]
LOW = [(43, 50, 59), (40, 47, 55), (45, 52, 60), (38, 50, 54), (43, 50, 59), (36, 48, 52), (38, 48, 54), (43, 50, 55)]
for i, (mel, ch) in enumerate(zip(MEL, LOW)):
    x = np.zeros(int((6 * Q + 1.6) * R))
    slow = 1.0
    for at, m in mel:
        put(x, bell(m, 2.4), at * Q * slow, .8)
        put(x, bell(m - 12, 2.0), at * Q * slow, .25)
    for bar in range(2):
        for k, m in enumerate(ch):
            put(x, bell(m + 12, 1.8), (bar * 3 + k) * Q, .26)
    save("lull_%d" % (i + 1), room(x, 1.8, .22, 3600), .5, .4, True)
# All of it once through on strings, low, for the going home.
x = np.zeros(int((8 * 6 * Q * .92 + 3) * R))
for i, (mel, ch) in enumerate(zip(MEL, LOW)):
    o = i * 6 * Q * .92
    ends = [a for a, _ in mel[1:]] + [6]
    for (at, m), e in zip(mel, ends):
        d = (e - at) * Q * .92 + .25
        t = T(d)
        f = hz(m - 12) * (1 + .005 * np.sin(2 * np.pi * 5 * t))
        ph = 2 * np.pi * np.cumsum(f) / R
        put(x, sum(np.sin(ph * h) / h ** 1.5 for h in range(1, 9)) * np.minimum(1, t / .14) * np.minimum(1, (d - t) / .22), o + at * Q * .92, .5)
        put(x, bell(m + 12, 1.6), o + at * Q * .92, .16)
    d = 6 * Q * .92 + .4
    t = T(d)
    for m in ch:
        put(x, sum(np.sin(2 * np.pi * hz(m) * h * t) / h ** 1.8 for h in range(1, 6)) * np.minimum(1, t / .35) * np.minimum(1, (d - t) / .4), o, .2)
save("homeward", room(x, 2.4, .35, 3200), .6, 1.0, True)
# Stars, drawn together.
x = np.zeros(int(2.6 * R))
for k in range(40):
    put(x, bell(rng.choice([79, 83, 86, 88, 91, 95, 98]), .9), 1.7 * (k / 40) ** .8, .2 + .5 * k / 40)
save("stars", room(x, 1.6, .4, 7000), .42)
print("URSA_SFX_OK", len(os.listdir(D)))
