#!/usr/bin/env python3
"""The Rainbow Factory (game/world/rainbow_factory.gd): its sounds, all synthesized.

usage: python3 tools/synth/factory_sfx.py    -> game/assets/audio/scenes/factory/*.wav

Once each:
slam_1..3  a press coming down: a low body, iron ringing, and the length of the hall after it
slam_far   the same through a floor or a pane of glass: only the weight is left
rise       the hydraulics lifting it again, 4.2 s, a hiss at the end as it locks
steam      what comes out at the sides
drip_1..3  wet, on iron
Loops (every one made of whole cycles or of noise that is periodic, so there is no seam):
hall       the machines, turning
rollers    the belt, while it moves
flow       something thick going down a groove
glass      a thousand jars, singing very quietly
coats      a room nobody is in: a vent, a tube lamp
office     the hall through a window, and a clock
"""
import os
import sys

import numpy as np
from scipy import signal
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import scene_synth as S  # noqa: E402

SR = S.SR
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "assets", "audio", "scenes", "factory")
rng = np.random.default_rng(1989)
TAU = 2 * np.pi


def noise(n):
    return rng.standard_normal(n)


def unit(x):
    return x / (np.max(np.abs(x)) + 1e-12)


def hall_tail(sec, dark=2600.0, seed=3):
    """The hall itself: 40 m of iron. First the walls, one after another, then a dark wash."""
    r = np.random.default_rng(seed)
    n = int(sec * SR)
    t = np.arange(n) / SR
    wash = S.lowpass(r.standard_normal(n), dark) * np.exp(-t / (sec * 0.24)) * np.clip(t / 0.05, 0, 1)
    low = S.lowpass(r.standard_normal(n), 220) * np.exp(-t / (sec * 0.34)) * np.clip(t / 0.03, 0, 1)
    ir = 0.5 * unit(wash) + 0.9 * unit(low)
    for at, a in ((0.061, .9), (0.094, .7), (0.137, .6), (0.171, .45), (0.233, .4), (0.291, .28)):
        ir[int(at * SR)] += a * 6
    return ir / np.sqrt(np.sum(ir ** 2))


def slam(seed, base):
    r = np.random.default_rng(seed)
    n = int(4.2 * SR)
    t = np.arange(n) / SR
    # The weight: a tone that drops as it lands, and is still felt half a second later.
    f = base * (1 + 1.6 * np.exp(-t / 0.028))
    body = np.sin(TAU * np.cumsum(f) / SR) * np.exp(-t / 0.30) * np.clip(t / 0.002, 0, 1)
    body += 0.6 * np.sin(TAU * base * 1.51 * t + 1) * np.exp(-t / 0.42)
    # Heard on small speakers too: the same weight an octave and two up.
    body = np.tanh(2.2 * body)
    # Iron: plates are not in tune with themselves.
    iron = np.zeros(n)
    for k in range(26):
        fk = 118 * (1.0 + 0.37 * k + 0.021 * k * k) * r.uniform(0.97, 1.03)
        iron += np.sin(TAU * fk * t + r.uniform(0, 6)) * np.exp(-t / (0.62 / (1 + 0.16 * k))) * r.uniform(0.4, 1) / (1 + 0.11 * k)
    crack = S.bandpass(r.standard_normal(n), 500, 5200) * np.exp(-t / 0.022)
    thud = S.lowpass(r.standard_normal(n), 380) * np.exp(-t / 0.075)
    dry = 1.0 * unit(body) + 0.42 * unit(iron) + 0.42 * unit(crack) + 0.8 * unit(thud)
    # The bolts and rails that jump after it.
    for k in range(7):
        c = S.modal(r.uniform(420, 1500), 0.22, [1, 2.4, 4.3], [1, .5, .3], [.05, .03, .015], noise_click=0.2, seed=seed + k)
        S.place(dry, c, 0.07 + 0.055 * k + r.uniform(0, .03), 0.12 / (1 + 0.35 * k))
    wet = signal.fftconvolve(dry, hall_tail(4.0, seed=seed))[:n]
    x = np.tanh(2.6 * dry) + 0.62 * unit(wet)
    return S.fade_tail(S.highpass(x, 26), 0.9), -2.6


def slam_far():
    x, _ = slam(41, 47)
    x = S.lowpass(S.lowpass(x, 150), 210)
    t = np.arange(len(x)) / SR
    # And whatever is on the table in here answers.
    rattle = np.zeros(len(x))
    for k in range(9):
        S.place(rattle, S.glock(2100 + 260 * (k % 3), 0.16), 0.045 + 0.034 * k, 0.5 * 0.72 ** k)
    return S.fade_tail(unit(x) + 0.035 * unit(rattle) * np.exp(-t / 0.2), 0.6), -8


def rise():
    sec = 4.4
    n = int(sec * SR)
    t = np.arange(n) / SR
    u = np.clip(t / 4.15, 0, 1)
    speed = 6 * u * (1 - u) / 1.5  # The head's own speed: slow, quicker, slow.
    # The pump: a whine that climbs with the load, its teeth audible.
    f = 74 + 62 * u ** 0.8 + 26 * speed
    ph = TAU * np.cumsum(f) / SR
    pump = sum(np.sin(k * ph + k) / k ** 1.25 for k in (1, 2, 3, 5, 8))
    pump *= (0.35 + 0.65 * speed) * (1 + 0.25 * np.sin(TAU * 11.5 * t))
    fluid = S.bandpass(noise(n), 260, 1500) * (0.15 + 0.85 * speed)
    x = 0.55 * unit(pump) + 0.33 * unit(fluid)
    # The columns complain, twice.
    for at, f0, a in ((0.55, 196, .22), (2.3, 151, .3)):
        k = int(0.7 * SR)
        s = np.arange(k) / SR
        g = np.sign(np.sin(TAU * np.cumsum(f0 * (1 + 0.22 * np.sin(5.2 * s))) / SR)) * np.sin(np.pi * s / s[-1]) ** 2
        S.place(x, unit(S.bandpass(g, 240, 1900)), at, a)
    # Locked: a hiss let go, and a click.
    k = int(0.55 * SR)
    s = np.arange(k) / SR
    S.place(x, unit(S.highpass(noise(k), 2600)) * np.exp(-s / 0.14) * np.clip(s / 0.006, 0, 1), 3.82, 0.5)
    S.place(x, S.modal(310, 0.3, [1, 2.7, 5.1], [1, .6, .3], [.06, .03, .02], noise_click=.3), 3.80, 0.5)
    x *= np.clip(t / 0.12, 0, 1)
    return S.fade_tail(S.reverb(x, 1.6, 0.25)[:n], 0.25), -9


def steam():
    n = int(1.7 * SR)
    t = np.arange(n) / SR
    env = np.clip(t / 0.018, 0, 1) * (0.75 * np.exp(-t / 0.20) + 0.25 * np.exp(-t / 0.55))
    hi = S.bandpass(noise(n), 1700, 8200)
    lo = S.bandpass(noise(n), 320, 1100)
    flutter = 1 + 0.35 * unit(S.lowpass(noise(n), 28))
    x = (unit(hi) * 0.8 + unit(lo) * 0.7 * np.exp(-t / 0.12)) * env * flutter
    return S.fade_tail(S.reverb(x, 1.6, 0.28)[:n], 0.4), -9


def drip(k):
    r = np.random.default_rng(60 + k)
    n = int(1.2 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    # A slap, the bubble it makes, and a smaller one.
    x += S.bandpass(r.standard_normal(n), 500, 2600) * np.exp(-t / 0.006) * 0.35
    for at, f0, a in ((0.012, 430 + 90 * k, 1.0), (0.10 + 0.02 * k, 640 + 70 * k, 0.45)):
        s = np.clip(t - at, 0, None)
        x += a * np.sin(TAU * (f0 * s + 0.5 * f0 * 6.5 * s ** 2)) * np.exp(-s / 0.030) * (t > at) * np.clip(s / 0.003, 0, 1)
    return S.fade_tail(S.reverb(x, 1.5, 0.35)[:n], 0.3), -9


# --- loops ---------------------------------------------------------------------------------------

def band(sec, lo, hi, tilt=0.0):
    """Noise shaped in the frequency domain is periodic: no seam."""
    n = int(sec * SR)
    f = np.maximum(np.fft.rfftfreq(n, 1 / SR), 1)
    sp = np.fft.rfft(noise(n)) * np.exp(-((np.log2(f) - np.log2((lo * hi) ** 0.5)) / (np.log2(hi / lo) / 2)) ** 2) * f ** tilt
    return unit(np.fft.irfft(sp, n))


def tone(sec, f, a=1.0, ph=0.0):
    """The nearest tone that comes round whole."""
    t = np.arange(int(sec * SR)) / SR
    return a * np.sin(TAU * round(f * sec) / sec * t + ph)


def around(track, y, at, g=1.0):
    np.add.at(track, (int(at * SR) + np.arange(len(y))) % len(track), y * g)


def hall():
    sec = 12
    x = 0.8 * tone(sec, 41) + 0.55 * tone(sec, 61.6, ph=1) + 0.4 * tone(sec, 82.3) + 0.2 * tone(sec, 123.4) + 0.12 * tone(sec, 164.9)
    x *= 1 + 0.18 * tone(sec, 0.75) + 0.12 * tone(sec, 3.0)
    x += 0.75 * band(sec, 70, 260) * (1 + 0.3 * tone(sec, 1.5)) + 0.20 * band(sec, 400, 2400)
    # Far cogs, eight to the beat.
    cogs = np.zeros(len(x))
    for k in range(64):
        around(cogs, S.modal(320 + 60 * (k % 4), 0.12, [1, 2.2, 3.9], [1, .5, .3], [.02, .014, .008], noise_click=.15, seed=k), k * sec / 64, 0.10 if k % 8 else 0.2)
    return x + cogs, -13


def rollers():
    sec = 4
    x = 0.8 * band(sec, 90, 320) + 0.22 * band(sec, 600, 2200)
    row = np.zeros(len(x))
    for k in range(48):
        f = 210 * (1 + 0.16 * ((k * 7) % 5))
        around(row, S.modal(f, 0.16, [1, 2.3, 3.7, 5.6], [1, .6, .4, .2], [.035, .02, .014, .01], noise_click=.2, seed=k), k * sec / 48, 0.55 if k % 4 else 0.9)
    squeak = tone(sec, 1140, 0.05) * np.clip(tone(sec, 0.75), 0, 1) ** 3
    return x + unit(row) * 0.9 + squeak, -12


def flow():
    sec = 8
    x = 0.42 * band(sec, 110, 420) * (1 + 0.35 * tone(sec, 0.75)) + 0.08 * band(sec, 700, 1800)
    r = np.random.default_rng(12)
    glug = np.zeros(len(x))
    for _ in range(95):
        k = int(r.uniform(0.05, 0.16) * SR)
        s = np.arange(k) / SR
        f0 = r.uniform(95, 330)
        around(glug, np.sin(TAU * (f0 * s + f0 * r.uniform(1.2, 3.6) * s ** 2)) * np.clip(np.sin(np.pi * s / s[-1]), 0, 1) ** 1.5, r.uniform(0, sec), r.uniform(0.2, 1.0))
    return x + 0.75 * unit(glug), -13


def glass():
    sec = 24
    t = np.arange(sec * SR) / SR
    x = np.zeros(len(t))
    # An open chord, every voice two rims a hair apart, each breathing at its own pace.
    for k, m in enumerate((50, 57, 62, 66, 69, 73, 76, 81, 86)):
        f = S.midi_hz(m)
        v = tone(sec, f) + 0.8 * tone(sec, f + 0.42 + 0.06 * k, ph=2) + 0.12 * tone(sec, f * 2.76, ph=1)
        x += v * (0.55 + 0.45 * np.sin(TAU * (1 + k % 5) / sec * t + 1.9 * k)) / (1 + 0.24 * k)
    x += 0.10 * band(sec, 3000, 7000) * (0.5 + 0.5 * tone(sec, 0.125))
    # Now and then one of them rings.
    r = np.random.default_rng(5)
    for k in range(9):
        c = S.reverb(S.glock(S.midi_hz(r.choice([81, 86, 88, 93])), 2.4), 2.6, 0.5)
        around(x, unit(c), 1.0 + k * 2.6 + r.uniform(0, 1.2), r.uniform(0.18, 0.4))
    return x, -14


def coats():
    sec = 16
    x = 0.8 * band(sec, 60, 180) * (1 + 0.25 * tone(sec, 0.125)) + 0.30 * band(sec, 250, 900)
    x += 0.05 * tone(sec, 100) + 0.045 * tone(sec, 200, ph=1) + 0.02 * tone(sec, 400) + 0.012 * tone(sec, 1200)
    # A coat hook that has not quite stopped swinging.
    r = np.random.default_rng(8)
    for at in (3.1, 3.9, 4.9, 11.7, 12.4):
        c = S.modal(1650 * r.uniform(.96, 1.05), 0.2, [1, 2.6, 4.4], [1, .4, .2], [.03, .02, .01], attack=.004)
        around(x, S.reverb(c, 1.2, 0.5), at, 0.05)
    return x, -19


def office():
    sec = 12
    x, _ = hall()
    # Periodic in, periodic out: the pane is a curve over the spectrum.
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1)
    x = unit(np.fft.irfft(np.fft.rfft(x) / (1 + (f / 135.0) ** 4) ** 0.5, len(x)))
    x += 0.05 * band(sec, 300, 900)
    for k in range(12):
        c = S.woodblock(1500 if k % 2 else 1150, 0.08)
        around(x, S.reverb(c, 0.5, 0.25), k * 1.0 + 0.4, 0.13)
    return x, -15


def write(name, x, db):
    os.makedirs(OUT, exist_ok=True)
    x = S.peak_norm(np.asarray(x, float), db)
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    seam = abs(x[0] - x[-1]) / (np.percentile(np.abs(np.diff(x)), 99) + 1e-9)
    print("%-9s %5.2f s  rms %.1f dB  seam %.2f" % (name, len(x) / SR, 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9), seam))
    return x


made = {}
for i in range(3):
    made["slam_%d" % (i + 1)] = write("slam_%d" % (i + 1), *slam(11 + i, (43, 47, 40)[i]))
    made["drip_%d" % (i + 1)] = write("drip_%d" % (i + 1), *drip(i))
for f in (slam_far, rise, steam, hall, rollers, flow, glass, coats, office):
    made[f.__name__] = write(f.__name__, *f())
