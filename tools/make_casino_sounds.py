#!/usr/bin/env python3
"""Each casino game's own sounds, synthesized (no recordings to license; playtest 2026-12-21 N61:
"casino cheer happens at too many other points we need unique sounds"). Blackjack is a felt room
piano, Rainboom is air and light, Cloud Drop is a kalimba in the clouds, the wheel is a music box,
the races are a brass call, Gem Dig is crystal and buzzing. The crowd's cheer stays for the really
big wins. Writes 44.1 kHz mono 16-bit WAVs to game/assets/audio/casino/."""
import numpy as np, wave, os
from scipy.signal import butter, lfilter
SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "audio", "casino")
rng = np.random.default_rng(61)


def note(semis):
    """Semitones from middle C."""
    return 440.0 * 2 ** ((semis - 9) / 12.0)


def t(sec):
    return np.arange(int(SR * sec)) / SR


def env(n, a, d):
    e = np.ones(n)
    na = max(1, int(SR * a))
    e[:na] = np.linspace(0, 1, na)
    return e * np.exp(-np.arange(n) / (SR * d))


def filt(x, lo=None, hi=None):
    if lo:
        b, a = butter(2, lo / (SR / 2), btype="high"); x = lfilter(b, a, x)
    if hi:
        b, a = butter(2, hi / (SR / 2), btype="low"); x = lfilter(b, a, x)
    return x


def tone(f, sec, partials, a=0.003, d=0.3):
    """Partials: (ratio, level, decay scale)."""
    tt = t(sec); x = np.zeros(len(tt))
    for r, lv, ds in partials:
        x += lv * np.sin(2 * np.pi * f * r * tt) * env(len(tt), a, d * ds)
    k = max(8, len(x) // 4)  # it dies away to nothing: a note cut off clicks
    x[-k:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, k))
    return x


PIANO = [(1, 1, 1), (2.001, .45, .7), (3.003, .22, .5), (4.01, .1, .35)]
BOX = [(1, 1, 1), (3.0, .3, .35), (5.4, .16, .18)]
KALIMBA = [(1, 1, 1), (2.0, .12, .5), (5.8, .22, .08)]
CRYSTAL = [(1, 1, 1), (2.76, .4, .6), (5.4, .22, .35), (8.9, .1, .2)]
BRASS = [(1, 1), (2, .7), (3, .5), (4, .32), (5, .2), (6, .1)]


def seq(sec, parts):
    """Parts: (at, samples)."""
    x = np.zeros(int(SR * sec))
    for at, s in parts:
        i = int(SR * at); n = min(len(s), len(x) - i)
        x[i:i + n] += s[:n]
    return x


def sweep(f0, f1, sec, curve=1.0):
    tt = t(sec); f = f0 + (f1 - f0) * (tt / tt[-1]) ** curve
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def air(sec, lo, hi):
    return filt(rng.standard_normal(int(SR * sec)), lo, hi)


def room(x, wet=0.16):
    """A little space: four short echoes."""
    dry = np.concatenate([x, np.zeros(int(SR * 0.25))]); y = dry.copy()
    for ms, g in [(31, .5), (53, .38), (89, .26), (137, .16)]:
        d = int(SR * ms / 1000); y[d:] += dry[:-d] * g * wet * 2
    return y


def write(name, x, peak):
    x = x - np.mean(x)
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    n = int(SR * 0.012); x[-n:] *= np.linspace(1, 0, n); x[:32] *= np.linspace(0, 1, 32)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


# --- blackjack: a small felt piano
write("bj_win", room(seq(1.0, [(0.0, tone(note(0), .9, PIANO, a=.007, d=.28)), (0.09, tone(note(4), .8, PIANO, a=.007, d=.28)),
    (0.18, tone(note(7), .8, PIANO, a=.007, d=.32) + .6 * tone(note(12), .8, PIANO, a=.007, d=.32))])), .52)
write("bj_blackjack", room(seq(1.5, [(0.07 * i, tone(note(s), 1.0, PIANO, a=.007, d=.3)) for i, s in
    enumerate([0, 4, 7, 11, 12, 16, 19])] + [(0.52, tone(note(24), .9, PIANO, a=.007, d=.35) + tone(note(12), .9, PIANO, a=.007, d=.35))])), .65)
write("bj_lose", room(seq(.7, [(0.0, tone(note(-5), .6, PIANO, a=.010, d=.16)), (0.15, tone(note(-8), .6, PIANO, a=.010, d=.2))])), .34)
write("bj_push", room(seq(.5, [(0.0, tone(note(2), .4, PIANO, a=.007, d=.12)), (0.11, tone(note(2), .4, PIANO, a=.007, d=.14))])), .42)

# --- rainboom: air and light
write("boom_count", seq(.9, [(0.3 * i, tone(note(7 if i < 2 else 19), .28, [(1, 1, 1), (2, .3, .6)], d=.06)) for i in range(3)]), .5)
x = air(.9, 300, 5200); n = len(x)
x *= np.sin(np.pi * np.linspace(0, 1, n) ** .45) ** 2
write("boom_launch", x + .35 * sweep(180, 900, .9, 1.6)[:n] * env(n, .05, .3), .55)
write("boom_cash", room(seq(1.0, [(0.055 * i, tone(note(s), .6, CRYSTAL, d=.16)) for i, s in enumerate([12, 16, 19, 24, 28])])), .6)
tt = t(2.0)
sub = np.sin(2 * np.pi * np.cumsum(120 * np.exp(-tt * 5) + 38) / SR) * env(len(tt), .002, .34)
crack = air(.12, 700, 9000) * env(int(SR * .12), .001, .03)
wash = air(2.0, 200, 4200) * env(len(tt), .01, .38) * .55
glit = sum(np.sin(2 * np.pi * note(k) * tt + k) * env(len(tt), .12 + .02 * i, .45) for i, k in enumerate([24, 28, 31, 36, 40])) * .07
b = sub * 1.1 + wash + glit; b[:len(crack)] += crack * .9
write("boom_big", b, .7)
tt = t(1.35); f = 1100 * np.exp(-tt * 1.25) * (1 + .035 * np.sin(2 * np.pi * 11 * tt))
w = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.minimum(1, tt / .03) * .5
puff = air(.4, 120, 1500) * env(int(SR * .4), .012, .1) * 1.1
write("boom_fall", seq(1.8, [(0.0, w), (1.35, puff)]), .5)

# --- cloud drop: kalimba
write("cloud_soft", seq(.3, [(0.0, air(.26, 150, 1300) * env(int(SR * .26), .008, .05)), (0.0, tone(note(-5), .25, KALIMBA, d=.06) * .3)]), .4)
write("cloud_win", room(seq(.7, [(0.0, tone(note(12), .6, KALIMBA, d=.2)), (0.1, tone(note(19), .6, KALIMBA, d=.24))])), .55)
write("cloud_big", room(seq(1.5, [(0.08 * i, tone(note(s), .8, KALIMBA, d=.28)) for i, s in enumerate([7, 12, 14, 19, 24, 26, 31])])), .65)

# --- the wheel: a music box
write("wheel_win", room(seq(1.3, [(0.11 * i, tone(note(s), .9, BOX, d=.3)) for i, s in enumerate([12, 19, 16, 24])])), .58)

# --- slots: one small bell for a small win
write("reel_bell", room(seq(.5, [(0.0, tone(note(21), .45, BOX, d=.12)), (0.07, tone(note(24), .45, BOX, d=.14))])), .5)


# --- the races: a brass call, and a bell at the wire
def horn(semi, sec):
    tt = t(sec); v = 1 + .006 * np.sin(2 * np.pi * 5.5 * tt)
    ph = 2 * np.pi * np.cumsum(note(semi) * v) / SR
    x = sum(lv * np.sin(ph * r) for r, lv in BRASS)
    return filt(x * np.sin(np.pi / 2 * np.minimum(1, tt / .03)) ** 2 * np.sin(np.pi / 2 * np.minimum(1, (sec - tt) / .06)) ** 2, None, 2600)


write("race_win", room(seq(1.7, [(0.0, horn(0, .13)), (.15, horn(0, .13)), (.30, horn(0, .13)), (.45, horn(4, .28)),
    (.75, horn(7, .75) + .7 * horn(4, .75) + .6 * horn(12, .75))])), .55)
write("race_wire", room(seq(1.0, [(0.0, tone(note(16), .9, BOX, d=.25)), (.12, tone(note(16), .8, BOX, d=.3))])), .5)

# --- gem dig: crystal, and a parasprite
dirt = air(.12, 400, 3800) * env(int(SR * .12), .002, .025)
write("dig_tile", seq(.16, [(0.0, dirt), (0.0, tone(note(-12), .12, [(1, 1, 1)], d=.03) * .7)]), .42)
for i, s in enumerate([12, 14, 16, 19, 21, 24, 26, 28, 31]):
    write("dig_gem_%d" % (i + 1), room(seq(.6, [(0.0, tone(note(s), .55, CRYSTAL, d=.17)), (.045, .5 * tone(note(s + 7), .5, CRYSTAL, d=.13))])), .5)
tt = t(.75); buzz_f = 190 + 60 * np.sin(2 * np.pi * 7 * tt) + 80 * tt
saw = 2 * ((np.cumsum(buzz_f) / SR) % 1) - 1
buzz = filt(saw, 200, 2600) * (0.6 + .4 * np.sin(2 * np.pi * 34 * tt)) * np.minimum(1, tt / .02) * np.minimum(1, (.75 - tt) / .12)
boing = sweep(700, 160, .35, .5) * env(int(SR * .35), .003, .1)
write("dig_bug", seq(.95, [(0.0, buzz * .7), (0.0, boing), (.62, air(.2, 250, 2400) * env(int(SR * .2), .004, .045) * .8)]), .6)
write("dig_cash", room(seq(1.2, [(0.05 * i, tone(note(s), .7, CRYSTAL, d=.2)) for i, s in enumerate([12, 19, 24, 28, 31, 36])])), .6)
print("CASINO_SFX_OK")
