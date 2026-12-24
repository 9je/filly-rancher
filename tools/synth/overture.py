#!/usr/bin/env python3
"""OCTAVIA'S OVERTURE (game/world/recital.gd, job_cello.gd, char_games/octavia.gd): an original piece for one
cello and then a great deal more than one cello, D minor, 88 beats a minute. A nod to a fan song's title and
temper only: every note here was written for the game, and every sound is made below.
    bars 1-4    the ostinato alone (each bar is also a page of her score)
    bars 5-8    a theme climbs over it
    bar 9       the beat drops; the theme an octave up
    bar 13      one last chord
  piece, page1..4         and the same through Sunny Acres' wall: piece_in, page1..4_in
job_cello.gd NOTES are beats of this piece (accents() prints them); each file is as loud (LUFS) as the
Bach it took over from (_archive/octavia_2026-12-24/recital)."""
import os
import re
import subprocess
import sys
import wave

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

SR = 44100
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "game", "assets", "audio", "scenes", "recital")
OLD = os.path.join(ROOT, "_archive", "octavia_2026-12-24", "recital")
rng = np.random.default_rng(26)
BEAT = 60 / 88
BAR = 4 * BEAT
T0 = .1
LEN = 35.7
N = int(LEN * SR)

NAMES = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)


def hz(n):
    m = re.fullmatch(r"([A-G])([#b]?)(\d)", n)
    return 440 * 2 ** ((NAMES[m[1]] + (m[2] == "#") - (m[2] == "b") + 12 * (int(m[3]) + 1) - 69) / 12)


# --- the cello --------------------------------------------------------------------------------

def body(x):
    """A cello's box: its air and wood humps, the bridge hill, a soft top."""
    y = .22 * x
    for f, q, g in ((104, 9, .8), (178, 8, .9), (225, 9, .8), (310, 6, .55), (420, 6, .5), (590, 6, .4), (780, 5, .3), (1150, 4, .25), (2050, 2.5, .3), (2900, 3, .2)):
        w = 2 * np.pi * f / SR
        a = np.sin(w) / (2 * q)
        y = y + g * lfilter([a, 0, -a], [1 + a, -2 * np.cos(w), 1 - a], x)
    return sosfilt(butter(2, [55, 6500], "band", fs=SR, output="sos"), y)


def bowed(f, secs, vel=.8, vib=0., slur=False):
    """One bow stroke: a saw as the string sticks and slips, never quite the same twice, with rosin in it."""
    n = int((secs + .12) * SR)
    t = np.arange(n) / SR
    wob = np.cumsum(rng.standard_normal(n // 512 + 2)) * .0006
    wob = np.interp(t * SR / 512, np.arange(len(wob)), wob - np.mean(wob))
    dep = vib * np.clip((t - .14) / .3, 0, 1)
    pitch = f * (1 + dep * .0075 * np.sin(2 * np.pi * 5.6 * t + rng.random() * 6) + np.clip(wob, -.0025, .0025) - .006 * np.exp(-t / .02))
    ph = 2 * np.pi * (np.cumsum(pitch) / SR + rng.random())
    x = np.zeros(n)
    top = min(40, int(7000 / f))
    bright = 1.12 - .22 * vel
    for h in range(1, top + 1):
        # (Bowed an eighth of the way along: every eighth partial is weak.)
        x += np.sin(h * ph) / h ** bright * (.25 + .75 * abs(np.sin(np.pi * h * .13)))
    slip = .5 + .5 * np.cos(ph)
    x += .16 * sosfilt(butter(2, [1200, 5200], "band", fs=SR, output="sos"), rng.standard_normal(n)) * slip ** 2
    att = .05 if slur else .016
    env = np.minimum(1, t / att) ** .8 * (.72 + .28 * np.exp(-t / .09) if not slur else 1.)
    env *= np.clip((secs + .1 - t) / .1, 0, 1) ** 1.5
    if not slur:
        x += .5 * sosfilt(butter(2, [500, 3000], "band", fs=SR, output="sos"), rng.standard_normal(n)) * np.exp(-t / .012)
    return x * env * vel


def add(buf, t, x, g=1.):
    i = int(t * SR)
    x = x[:max(0, len(buf) - i)]
    buf[i:i + len(x)] += g * x


def at(bar, beat=1.):
    return T0 + (bar - 1) * BAR + (beat - 1) * BEAT


# Sixteen to the bar: the low string, and the chord leaning on it.
OST = {
    "Dm": "D2 A2 D3 A2 F3 A2 D3 A2 D2 A2 E3 A2 F3 E3 D3 A2",
    "Bb": "D2 Bb2 D3 Bb2 F3 Bb2 D3 Bb2 D2 Bb2 E3 Bb2 F3 E3 D3 Bb2",
    "Gm": "D2 Bb2 D3 Bb2 G3 Bb2 D3 Bb2 D2 Bb2 D3 Bb2 A3 G3 F3 D3",
    "A": "C#2 A2 E3 A2 G3 A2 E3 A2 C#2 A2 E3 A2 Bb3 A3 G3 E3",
    "C": "C2 G2 E3 G2 F3 G2 E3 G2 C2 G2 E3 G2 G3 F3 E3 C3"}
BARS = ["Dm", "Bb", "Gm", "A", "Dm", "Bb", "C", "A", "Dm", "Bb", "Gm", "A"]
# The theme: bar, beat, note, beats.
THEME = [(5, 1, "D4", 2), (5, 3, "E4", 1), (5, 4, "F4", 1), (6, 1, "D4", 1.5), (6, 2.5, "F4", .5), (6, 3, "Bb4", 1), (6, 4, "A4", 1),
         (7, 1, "G4", 2), (7, 3, "C5", 2), (8, 1, "C#5", 2), (8, 3, "E5", 1)]
DROP = [(9, 1, "D5", 1.5), (9, 2.5, "A4", .5), (9, 3, "F5", 1), (9, 4, "E5", 1), (10, 1, "D5", 1.5), (10, 2.5, "Bb4", .5), (10, 3, "F5", 1), (10, 4, "G5", 1),
        (11, 1, "Bb5", 1.5), (11, 2.5, "A5", .5), (11, 3, "G5", 1), (11, 4, "D5", 1), (12, 1, "E5", 1), (12, 2, "G5", 1), (12, 3, "A5", 1), (12, 4, "C#5", 1)]
# The strong ones, for job_cello.gd: bar, beat.
STRONG = [(2, 3), (3, 1), (3, 3), (4, 1), (4, 3), (5, 1), (5, 3), (5, 4), (6, 1), (6, 3), (6, 4), (7, 1), (7, 3), (8, 1), (8, 3)] \
    + [(b, k) for b in (9, 10, 11, 12) for k in (1, 3, 4)] + [(13, 1)]


def accents():
    return [round(at(*s), 2) for s in STRONG]


strong = {(b, k) for b, k in STRONG}


def cello():
    low, high = np.zeros(N), np.zeros(N)
    for i, name in enumerate(BARS):
        bar = i + 1
        for k, note in enumerate(OST[name].split()):
            beat = 1 + k / 4
            if bar == 8 and beat >= 4:
                break
            v = .66 + .02 * min(bar, 8) + (.1 if k % 4 == 0 else 0) + (.28 if (bar, beat) in strong else 0)
            add(low, at(bar, beat) + rng.normal(0, .0025) * (k > 0), bowed(hz(note), BEAT / 4 * .92, v))
    # The run up to it, all by itself.
    for k, note in enumerate(("A4", "B4", "C#5", "E5")):
        add(high, at(8, 4 + k / 4), bowed(hz(note), BEAT / 4 * .95, .8 + .08 * k), 1.)
    for bar, beat, note, beats in THEME:
        add(high, at(bar, beat), bowed(hz(note), beats * BEAT * .99, .85, 1., True), .95)
    for bar, beat, note, beats in DROP:
        for c, d in ((1.0, .8), (1.003, .45), (.4992, .55)):
            add(high, at(bar, beat) + .004 * (c != 1.0), bowed(hz(note) * c, beats * BEAT * .97, .95, 1., beats > .5 and False), d)
    for note, g in (("D2", 1.), ("A2", .8), ("F3", .7), ("D4", .8), ("D5", .6)):
        add(high, at(13), bowed(hz(note), 1.7, .95, .7) * 1., g)
    return body(low), body(high)


# --- what comes in under it ---------------------------------------------------------------------

def kick():
    t = np.arange(int(.34 * SR)) / SR
    x = np.sin(2 * np.pi * np.cumsum(47 + 150 * np.exp(-t / .028)) / SR) * np.exp(-t / .13)
    return np.tanh(2.2 * x) + .25 * rng.standard_normal(len(t)) * np.exp(-t / .003)


def snare():
    t = np.arange(int(.3 * SR)) / SR
    x = .8 * np.sin(2 * np.pi * (185 + 60 * np.exp(-t / .01)) * t) * np.exp(-t / .07)
    x += .9 * sosfilt(butter(2, [1100, 9500], "band", fs=SR, output="sos"), rng.standard_normal(len(t))) * np.exp(-t / .085)
    return np.tanh(1.8 * x)


def hat(d):
    t = np.arange(int(.12 * SR)) / SR
    return sosfilt(butter(3, 7000, "high", fs=SR, output="sos"), rng.standard_normal(len(t))) * np.exp(-t / d)


def growl(f, secs, rate):
    """Two saws a hair apart, a low-pass that opens and shuts `rate` times a beat, driven hard."""
    n = int(secs * SR)
    t = np.arange(n) / SR
    x = sum(sum(np.sin(2 * np.pi * f * d * h * t + h) / h for h in range(1, 26)) for d in (.995, 1.005))
    lo, mid, hi = (sosfilt(butter(2, c, fs=SR, output="sos"), x) for c in (180, 650, 2100))
    w = .5 - .5 * np.cos(2 * np.pi * rate * t / BEAT)
    y = lo * (1 - w) + (mid * (1 - w) + hi * w) * w
    y = np.tanh(1.5 * y) + .9 * np.sin(2 * np.pi * f / (2 if f > 70 else 1) * t)
    return y * np.minimum(1, t / .005) * np.clip((secs - t) / .02, 0, 1)


def beat():
    d, b, duck = np.zeros(N), np.zeros(N), np.ones(N)
    K, S = kick(), snare()

    def hit(when):
        add(d, when, K, .95)
        i = int(when * SR)
        n = int(.2 * SR)
        duck[i:i + n] = np.minimum(duck[i:i + n], .35 + .65 * np.linspace(0, 1, n) ** .8)
    # It gathers through bar 8, and holds its breath.
    n = int(3 * BEAT * SR)
    t = np.linspace(0, 1, n)
    rise = sosfilt(butter(2, [900, 7000], "band", fs=SR, output="sos"), rng.standard_normal(n)) * t ** 2.5 * .4
    add(d, at(8), rise)
    for k in range(12):
        add(d, at(8, 1 + k / 4), S * (.1 + .3 * k / 11))
    roots = {"Dm": "D2", "Bb": "Bb1", "Gm": "G1", "A": "A1"}
    rates = [(2, 2, 4, 3), (2, 4, 2, 6), (2, 2, 4, 3), (4, 4, 6, 8)]
    for i in range(4):
        bar = 9 + i
        for beat_ in (1, 1.75, 2.5, 3.25, 3.5) if i % 2 == 0 else (1, 1.75, 2.5, 3.5, 3.75):
            hit(at(bar, beat_))
        for beat_ in (2, 4):
            add(d, at(bar, beat_), S, .85)
        for k in range(16):
            add(d, at(bar, 1 + k / 4), hat(.05 if k % 4 == 2 else .016), .2 if k % 2 == 0 else .12)
        f = hz(roots[BARS[bar - 1]])
        for k in range(4):
            add(b, at(bar, 1 + k), growl(f, BEAT * .97, rates[i][k]), .34)
    if True:
        # The last one: everything at once, and nothing after.
        hit(at(13))
        add(d, at(13), S, .7)
        add(b, at(13), growl(hz("D2"), 1.2, .5) * np.exp(-np.arange(int(1.2 * SR)) / SR / .5), .4)
        c = np.arange(int(2.2 * SR)) / SR
        for bar in (9, 13):
            add(d, at(bar), hat_long(c), .35)
    return d, b * duck, duck


def hat_long(t):
    return sosfilt(butter(2, 3500, "high", fs=SR, output="sos"), rng.standard_normal(len(t))) * np.exp(-t / .5)


# --- rooms and files --------------------------------------------------------------------------

def room(x, secs, wet, lo=200, hi=5000):
    n = int(SR * secs)
    ir = sosfilt(butter(2, [lo, hi], btype="band", fs=SR, output="sos"), rng.standard_normal(n)) * np.exp(-np.arange(n) / SR / (secs / 5))
    ir /= np.sqrt(np.sum(ir ** 2))
    return x + wet * fftconvolve(x, ir)[:len(x)]


def wall(x):
    """Heard from outside, as tools/make_recital_audio.py had it."""
    return sosfilt(butter(3, 520, fs=SR, output="sos"), room(x, .9, .8, 120, 900))


def lufs(path):
    e = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True).stderr
    e = e[e.rindex("Summary"):]
    return float(re.search(r"I:\s+(-?[\d.]+) LUFS", e)[1]), float(re.search(r"Peak:\s+(-?[\d.]+) dBFS", e)[1])


def limit(x, top):
    """Peaks down to `top`, smoothly, 4 ms ahead of them."""
    n = int(.004 * SR)
    over = np.maximum(1, np.abs(x) / top)
    from scipy.ndimage import maximum_filter1d, uniform_filter1d
    return x / uniform_filter1d(maximum_filter1d(over, 2 * n + 1), n)


def save(name, x):
    want, _ = lufs(os.path.join(OLD, name + ".ogg"))
    ogg = os.path.join(OUT, name + ".ogg")
    wav = ogg[:-4] + "_tmp.wav"
    g = .5 / np.max(np.abs(x))
    for _ in range(5):
        y = limit(x * g, .84)
        with wave.open(wav, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes((np.clip(y, -1, 1) * 32767).astype(np.int16).tobytes())
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1", ogg], check=True)
        got, peak = lufs(ogg)
        if abs(got - want) < .1:
            break
        g *= 10 ** ((want - got) / 20)
    os.remove(wav)
    print("%-9s %.2f s  %.1f LUFS (was %.1f)  peak %.1f dBFS" % (name, len(x) / SR, got, want, peak))


def main():
    low, high = cello()
    d, b, duck = beat()
    k = np.sqrt(np.mean(low[:int(20 * SR)] ** 2))
    strings = room((low * .9 + high * .8) / k * .17 * (.45 + .55 * duck), 1.3, .3)
    x = strings + room(d, .5, .06) * .36 + b * .3
    x = np.tanh(x * 1.05)
    n = int(1.2 * SR)
    x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n))
    solo = room(low / k * .11, 1.0, .28)
    for i in range(4):
        a = int((at(1 + i) - .02) * SR)
        p = solo[a:a + int((BAR + .55) * SR)].copy()
        # A bar of it, and the ring of the last note: not the next bar.
        q = room(np.where(np.arange(len(p)) < int((BAR + .0) * SR), low[a:a + len(p)] / k * .11, 0), 1.0, .28)
        q[:300] *= np.linspace(0, 1, 300)
        q[-4000:] *= np.linspace(1, 0, 4000)
        save("page%d" % (i + 1), q)
        save("page%d_in" % (i + 1), wall(q))
    save("piece", x)
    save("piece_in", wall(x))
    print("NOTES", accents())
    print("DROP at %.2f s, last chord %.2f s" % (at(9), at(13)))
    print("OVERTURE_OK")


if __name__ == "__main__":
    main()
