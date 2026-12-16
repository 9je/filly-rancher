"""Procedural instruments and cartoon cues for tools/make_scene_sounds.py.

Everything here is numpy/scipy synthesis: no samples, no licence beyond the repo's own.
Mono float32 arrays at SR. Deterministic: every random draw comes from a seeded Generator.
"""
import numpy as np
from scipy import signal

SR = 44100


def t_axis(seconds):
    return np.arange(int(seconds * SR)) / SR


def midi_hz(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def env_ad(n, attack, decay_tau):
    """Linear attack, exponential decay (tau seconds)."""
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    return a * np.exp(-np.maximum(t - attack, 0) / decay_tau)


def fade_tail(x, seconds):
    n = min(len(x), int(seconds * SR))
    if n > 0:
        x[-n:] *= np.linspace(1, 0, n) ** 2
    return x


def lowpass(x, hz, order=2):
    b, a = signal.butter(order, hz / (SR / 2), "low")
    return signal.lfilter(b, a, x)


def highpass(x, hz, order=2):
    b, a = signal.butter(order, hz / (SR / 2), "high")
    return signal.lfilter(b, a, x)


def bandpass(x, lo, hi, order=2):
    b, a = signal.butter(order, [lo / (SR / 2), hi / (SR / 2)], "band")
    return signal.lfilter(b, a, x)


def reverb(x, seconds=1.1, wet=0.18, seed=7, damp=5000.0):
    """A small room: exponentially decaying, darkened noise convolved in."""
    rng = np.random.default_rng(seed)
    n = int(seconds * SR)
    ir = rng.standard_normal(n) * np.exp(-np.arange(n) / SR * 6.9 / seconds)
    ir = lowpass(ir, damp)
    ir[: int(0.012 * SR)] = 0.0  # a touch of pre-delay
    ir /= np.sqrt(np.sum(ir ** 2))
    y = signal.fftconvolve(x, ir)[: len(x) + n]
    out = np.zeros(len(y))
    out[: len(x)] += x * (1 - wet)
    out += y * wet
    return out


# --- instruments -----------------------------------------------------------------------------

def pluck(freq, seconds, bright=0.5, seed=1):
    """Karplus-Strong string: pizzicato bass / pizz strings."""
    rng = np.random.default_rng(seed)
    n = int(seconds * SR)
    period = max(2, int(round(SR / freq)))
    buf = rng.uniform(-1, 1, period)
    buf = lowpass(buf, 800 + 6000 * bright, 1)
    out = np.zeros(n)
    loss = 0.996 - 0.004 * (1 - bright)
    idx = 0
    for i in range(n):
        v = buf[idx]
        nxt = buf[(idx + 1) % period]
        buf[idx] = loss * 0.5 * (v + nxt)
        out[i] = v
        idx = (idx + 1) % period
    out *= env_ad(n, 0.002, seconds * 0.45)
    # a little body resonance
    out = out + 0.4 * bandpass(out, 90, 400, 1)
    return fade_tail(out, 0.03)


def modal(freq, seconds, ratios, amps, taus, attack=0.001, noise_click=0.0, seed=2):
    t = t_axis(seconds)
    out = np.zeros(len(t))
    for r, a, tau in zip(ratios, amps, taus):
        f = freq * r
        if f > SR * 0.45:
            continue
        out += a * np.sin(2 * np.pi * f * t) * np.exp(-t / tau)
    out *= np.clip(t / attack, 0, 1)
    if noise_click > 0:
        rng = np.random.default_rng(seed)
        k = int(0.006 * SR)
        click = rng.standard_normal(k) * np.linspace(1, 0, k) ** 2
        out[:k] += noise_click * highpass(click, 2000)
    return fade_tail(out, 0.02)


def marimba(freq, seconds=0.6):
    # bar modes roughly 1 : 4 : 10 (tuned marimba), short upper decays
    return modal(freq, seconds, [1.0, 3.93, 9.2], [1.0, 0.35, 0.1], [0.32, 0.06, 0.02], attack=0.002, noise_click=0.08)


def xylo(freq, seconds=0.35):
    return modal(freq, seconds, [1.0, 3.0, 6.0, 9.8], [1.0, 0.5, 0.2, 0.08], [0.16, 0.05, 0.02, 0.01], attack=0.0008, noise_click=0.2)


def glock(freq, seconds=1.2):
    return modal(freq, seconds, [1.0, 2.76, 5.40, 8.93], [1.0, 0.45, 0.22, 0.1], [0.9, 0.35, 0.15, 0.06], attack=0.0006, noise_click=0.05)


def woodblock(freq=900.0, seconds=0.12):
    return modal(freq, seconds, [1.0, 1.58, 2.3], [1.0, 0.5, 0.25], [0.03, 0.02, 0.012], attack=0.0005, noise_click=0.3)


def shaker(seconds=0.09, seed=3):
    rng = np.random.default_rng(seed)
    n = int(seconds * SR)
    x = rng.standard_normal(n) * env_ad(n, 0.012, seconds * 0.35)
    return highpass(x, 5000) * 0.5


def bassoonish(freq, seconds, seed=4):
    """A soft double-reed-ish tone: band-limited saw through two formants, gentle attack."""
    t = t_axis(seconds)
    ph = 2 * np.pi * freq * t
    saw = np.zeros(len(t))
    k = 1
    while k * freq < 6000:
        saw += np.sin(k * ph) / k
        k += 1
    y = 0.6 * bandpass(saw, 380, 650, 2) + 0.35 * bandpass(saw, 1000, 1400, 2) + 0.15 * lowpass(saw, 300)
    e = np.clip(t / 0.04, 0, 1) * np.clip((seconds - t) / 0.08, 0, 1)
    return y * e


def place(track, clip, at_s, gain=1.0):
    i = int(at_s * SR)
    if i >= len(track):
        return
    n = min(len(clip), len(track) - i)
    track[i:i + n] += clip[:n] * gain


def peak_norm(x, dbfs):
    p = np.max(np.abs(x))
    return x if p == 0 else x * (10 ** (dbfs / 20) / p)


# --- cartoon cues ----------------------------------------------------------------------------

def slide_whistle(seconds=0.5, f0=1900.0, f1=520.0, seed=5):
    """Descending slide whistle: a pure tone with breath and a little flutter, falling."""
    rng = np.random.default_rng(seed)
    t = t_axis(seconds)
    k = t / seconds
    f = f0 * (f1 / f0) ** (k ** 1.3)
    f = f * (1 + 0.012 * np.sin(2 * np.pi * 7.5 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(ph) + 0.08 * np.sin(2 * ph)
    breath = bandpass(rng.standard_normal(len(t)), 1500, 6000) * 0.05
    e = np.clip(t / 0.03, 0, 1) * np.clip((seconds - t) / 0.06, 0, 1)
    return (tone + breath) * e


def tweets(seconds=1.8, seed=6):
    """Dazed-stars loop: little 'tweet-tweet' bird whistles circling, in 0.9 s cycles (the
    stars ring turns once every 0.9 s in derpy_opening.gd). Each tweet is a fast upward
    chirp with a downward tail; loop-safe (every event ends before the loop point)."""
    rng = np.random.default_rng(seed)
    out = np.zeros(int(seconds * SR))
    cycle = 0.9
    pattern = [(0.00, 2900), (0.13, 3300), (0.45, 3100), (0.58, 3500)]
    for c in range(int(round(seconds / cycle))):
        for off, base in pattern:
            d = 0.085
            t = t_axis(d)
            base = base * (1 + rng.uniform(-0.04, 0.04))
            k = t / d
            f = base * (0.72 + 0.55 * np.sin(np.pi * np.clip(k * 1.15, 0, 1)))
            ph = 2 * np.pi * np.cumsum(f) / SR
            e = np.sin(np.pi * k) ** 1.5
            # a warble inside the chirp: the toy bird-whistle trill
            am = 0.75 + 0.25 * np.sin(2 * np.pi * 55 * t)
            place(out, np.sin(ph) * e * am, c * cycle + off + 0.02, 1.0)
        # one soft glock twinkle per cycle, the star going by
        place(out, glock(midi_hz(96 if c % 2 == 0 else 98), 0.5) * 0.25, c * cycle + 0.30)
    return reverb(out, 0.5, 0.15)[: len(out)]


def sparkle(seed=8):
    """'I'm okay!': a quick rising glock arpeggio with a high shimmer tail."""
    rng = np.random.default_rng(seed)
    out = np.zeros(int(1.3 * SR))
    for i, m in enumerate([84, 88, 91, 96, 100]):
        place(out, glock(midi_hz(m), 1.0) * (0.55 + 0.1 * i), 0.045 * i)
    n = len(out)
    t = np.arange(n) / SR
    shimmer = highpass(rng.standard_normal(n), 7000) * np.exp(-t / 0.35) * np.clip(t / 0.08, 0, 1) * 0.12
    # granular twinkles
    for _ in range(14):
        at = rng.uniform(0.05, 0.7)
        place(out, glock(rng.uniform(2600, 5200), 0.25) * rng.uniform(0.05, 0.15), at)
    return reverb(out + shimmer, 0.9, 0.2)[:n]


def boing(seconds=0.45, f0=180.0, seed=9):
    """A cartoon spring 'boing': a pitch-wobbling sine with a twangy decay."""
    t = t_axis(seconds)
    f = f0 * (1 + 0.35 * np.exp(-t / 0.12) * np.sin(2 * np.pi * 14 * t)) * (1 + 0.5 * np.exp(-t / 0.03))
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = (np.sin(ph) + 0.3 * np.sin(2 * ph)) * env_ad(len(t), 0.002, 0.16)
    return y


# --- music -----------------------------------------------------------------------------------

def derpy_theme():
    """Bouncy whimsical cue for Derpy's approach. 140 BPM, F major, 4/4. Four bars end at
    exactly 16 beats = 6.857 s, the bonk (shot 4 starts at 6.6 s and the impact fires 0.25 s
    into it = 6.85 s after shot 1 starts). Bar 4's run climbs into the wall and the file
    STOPS dead on beat 17: silence from there, so the cue works even if the scene never
    stops it. Shot 3 ('coming straight at it') starts at 5.6 s = bar 4, beat 2."""
    bpm = 140.0
    b = 60.0 / bpm
    total = 16 * b + 0.25
    out = np.zeros(int(total * SR))
    # pizz bass: oom-pah on beats 1 and 3 (root, fifth), with light chords on 2 and 4.
    F2, C3, Bb2, G2 = 41, 48, 46, 43
    bars = [(F2, C3), (Bb2, F2 + 12), (F2, C3), (C3 - 12, G2)]
    chords = [[65, 69, 72], [65, 70, 74], [65, 69, 72], [64, 67, 70]]
    for bar, ((r, f), ch) in enumerate(zip(bars, chords)):
        t0 = bar * 4 * b
        if bar < 3:
            place(out, pluck(midi_hz(r), 0.5, 0.45, seed=bar), t0, 0.9)
            place(out, pluck(midi_hz(f), 0.5, 0.45, seed=bar + 10), t0 + 2 * b, 0.8)
            for beat in (1, 3):
                for j, m in enumerate(ch):
                    place(out, pluck(midi_hz(m), 0.22, 0.7, seed=bar * 7 + j + beat), t0 + beat * b, 0.16)
        else:
            place(out, pluck(midi_hz(r), 0.4, 0.45, seed=33), t0, 0.9)
        # shaker on the off-beats; woodblock on 4 in bars 1-3
        for k in range(8):
            if bar == 3 and k >= 2:
                break
            place(out, shaker(seed=bar * 8 + k), t0 + k * b / 2 + b / 4, 0.35)
        if bar < 3:
            place(out, woodblock(1100), t0 + 3 * b + b / 2, 0.25)
    # melody (xylophone + marimba an octave down, staccato). (beat offset, midi, gain)
    mel = [
        # bar 1: a hopping figure (the speck in the sky, light)
        (0.0, 72, .5), (0.5, 77, .5), (1.0, 81, .6), (2.0, 79, .5), (2.5, 77, .5), (3.0, 76, .5), (3.5, 77, .5),
        # bar 2: answers, a little higher (she's waving at you)
        (4.0, 79, .6), (4.5, 82, .6), (5.0, 86, .7), (6.0, 84, .6), (6.5, 82, .5), (7.0, 81, .5), (7.5, 79, .5),
        # bar 3: the tune again, cheekier: a grace note and a skip
        (8.0, 72, .5), (8.5, 77, .5), (9.0, 81, .6), (9.75, 80, .4), (10.0, 81, .6), (11.0, 84, .6), (11.5, 86, .6),
        # bar 4: beat 1 lands, then the run up into the wall (beats 2-4, sixteenths)
        (12.0, 88, .7),
    ]
    run = [72, 74, 76, 77, 79, 81, 82, 84, 86, 88, 89, 91]
    for i, m in enumerate(run):
        mel.append((13.0 + i * 0.25, m, 0.45 + 0.03 * i))
    for beat, m, g in mel:
        at = beat * b
        place(out, xylo(midi_hz(m)), at, g)
        place(out, marimba(midi_hz(m - 12), 0.4), at, g * 0.45)
    # under the run: a rising pizz figure doubling it two octaves down
    for i, m in enumerate(run[::2]):
        place(out, pluck(midi_hz(m - 24), 0.25, 0.6, seed=50 + i), (13.0 + i * 0.5) * b, 0.5)
    stop = int(16 * b * SR)
    # cut: a 6 ms fade so the stop is dead but click free
    k = int(0.006 * SR)
    out[stop - k:stop] *= np.linspace(1, 0, k)
    out[stop:] = 0.0
    wet = reverb(out, 0.9, 0.14)[: len(out)]
    # the reverb tail would ring past the stop; a cartoon stop is a hard stop
    wet[stop:] = 0.0
    wet[stop - k:stop] *= np.linspace(1, 0, k)
    return wet


def derpy_tag():
    """Shot 7 (3.4 s): she sees the letters everywhere. A little 'uh-oh' figure: two
    descending xylophone notes, a pizz 'plunk', then a hopeful glock tick: she grins at 1.6 s."""
    out = np.zeros(int(3.4 * SR))
    place(out, xylo(midi_hz(84)), 0.15, 0.6)
    place(out, marimba(midi_hz(72), 0.5), 0.15, 0.3)
    place(out, xylo(midi_hz(80)), 0.55, 0.6)
    place(out, marimba(midi_hz(68), 0.5), 0.55, 0.3)
    place(out, pluck(midi_hz(40), 0.8, 0.4, seed=61), 0.95, 0.9)
    # the grin (1.6 s in the scene): a bright, cheeky two-note pickup back into F major
    place(out, glock(midi_hz(84), 1.2), 1.62, 0.5)
    place(out, glock(midi_hz(89), 1.4), 1.84, 0.55)
    place(out, pluck(midi_hz(41), 0.9, 0.45, seed=62), 1.84, 0.8)
    place(out, pluck(midi_hz(65), 0.4, 0.7, seed=63), 1.84, 0.2)
    place(out, pluck(midi_hz(69), 0.4, 0.7, seed=64), 1.84, 0.2)
    out = reverb(out, 1.0, 0.16)[: len(out)]
    return fade_tail(out, 0.4)


def maud_open():
    """Shot 1 (6.4 s): the riverbank. Dry, deadpan: three low pizz notes and a bassoon
    sigh, with long space between. D minor-ish, no tune to speak of. Ends silent before
    shot 2 (her face, the long hold)."""
    out = np.zeros(int(6.2 * SR))
    place(out, pluck(midi_hz(38), 1.2, 0.35, seed=71), 0.4, 0.9)     # D2
    place(out, pluck(midi_hz(33), 1.2, 0.35, seed=72), 1.6, 0.85)    # A1
    # she turns to you (2.6 s to 5.2 s): a bassoon, one long low note, flat as her voice
    place(out, bassoonish(midi_hz(50), 1.6), 2.7, 0.5)               # D3
    place(out, pluck(midi_hz(38), 1.2, 0.35, seed=73), 4.7, 0.7)     # D2 again: that is all
    out = reverb(out, 0.7, 0.08)[: len(out)]
    return fade_tail(out, 0.5)


def maud_end():
    """Shot 7 (4.2 s): the two of you and Boulder. The smallest warm thing: one pizz D2,
    then a single glockenspiel third (F#5 over D5, D major at last), let ring and gone."""
    out = np.zeros(int(3.6 * SR))
    place(out, pluck(midi_hz(38), 1.5, 0.35, seed=81), 0.3, 0.8)
    place(out, glock(midi_hz(74), 2.2), 0.9, 0.35)
    place(out, glock(midi_hz(78), 2.2), 0.9, 0.3)
    out = reverb(out, 1.3, 0.12)[: len(out)]
    return fade_tail(out, 0.8)


def breeze(seconds=40.0, seed=10):
    """A soft outdoor breeze, built to loop: pink-ish noise through a band that breathes
    with slow gusts, plus a quieter airy top. Every modulator completes whole cycles in
    `seconds`, so the loop point is seamless once the noise is crossfaded."""
    rng = np.random.default_rng(seed)
    n = int(seconds * SR)
    t = np.arange(n) / SR
    white = rng.standard_normal(n + 3 * SR)
    pink = lowpass(white, 900, 1)
    # gusts: a sum of slow sines with whole cycle counts over the loop
    g = (0.55 + 0.25 * np.sin(2 * np.pi * 3 * t / seconds + 0.4)
         + 0.15 * np.sin(2 * np.pi * 7 * t / seconds + 1.3)
         + 0.08 * np.sin(2 * np.pi * 13 * t / seconds + 2.1))
    body = bandpass(pink, 220, 1400, 2)[:n] * g
    air = highpass(white, 2500, 2)[:n] * (g ** 2) * 0.06
    x = body + air
    # crossfade the noise's own tail into its head so the noise texture loops too
    k = int(2.0 * SR)
    tail = (bandpass(pink, 220, 1400, 2)[n:n + k] * g[:k] + highpass(white, 2500, 2)[n:n + k] * g[:k] ** 2 * 0.06)
    r = np.linspace(0, 1, k)
    x[:k] = x[:k] * np.sqrt(r) + tail * np.sqrt(1 - r)
    return x
