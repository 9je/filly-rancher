"""Sounds of the seven games made over on 2026-12-30, worked out by sums (no recordings, no voices):
python3 tools/make_games3_sfx.py   writes game/assets/audio/scenes/fun/g3_*.wav"""
import os
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "game", "assets", "audio", "scenes", "fun")
rng = np.random.default_rng(3)


def save(name, x, peak=0.8):
    x = x / np.max(np.abs(x)) * peak
    n = 300
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def ts(s):
    return np.arange(int(SR * s)) / SR


def band(x, lo, hi):
    f = np.fft.rfft(x)
    q = np.fft.rfftfreq(len(x), 1 / SR)
    f *= np.exp(-np.maximum(0, lo - q) / (lo * .25 + 1)) * np.exp(-np.maximum(0, q - hi) / (hi * .3))
    return np.fft.irfft(f, len(x))


# A pea whistle: two close tones the pea chops up.
t = ts(.52)
env = np.minimum(1, t / .015) * np.where(t < .1, .55, 1) * np.exp(-np.maximum(0, t - .42) * 40)
pea = .62 + .38 * np.sin(2 * np.pi * 38 * t + np.sin(2 * np.pi * 7 * t))
f = 2850 + 60 * np.sin(2 * np.pi * 38 * t)
ph = 2 * np.pi * np.cumsum(f) / SR
save("g3_tweet", (np.sin(ph) + .5 * np.sin(ph * 1.07) + .12 * np.sin(2 * ph)) * pea * env + band(rng.normal(size=len(t)), 2500, 6000) * .12 * env, .7)

# A rocket, three seconds: catches, roars, coughs out.
t = ts(3.2)
r = band(rng.normal(size=len(t)), 60, 420) * 2.2 + band(rng.normal(size=len(t)), 500, 2600) * .7
env = np.minimum(1, t / .12) * (1 + .25 * np.sin(2 * np.pi * 11 * t + 2 * np.sin(2 * np.pi * 1.7 * t))) * np.exp(-np.maximum(0, t - 2.5) * 5)
save("g3_rocket", np.tanh(r * env * 1.4), .85)

# Air out of a balloon through its neck: a flapping buzz that climbs and drops as it goes round.
t = ts(3.0)
f = 210 + 120 * np.sin(2 * np.pi * .9 * t) + 60 * np.sin(2 * np.pi * 2.3 * t) + 90 * t / 3
ph = 2 * np.pi * np.cumsum(f) / SR
buzz = np.sign(np.sin(ph)) * .5 + np.sin(ph * 3) * .3 + np.sin(ph) * .4
flap = .55 + .45 * np.sign(np.sin(2 * np.pi * np.cumsum(24 + 8 * np.sin(5 * t)) / SR))
env = np.minimum(1, t / .03) * np.where(t < 2.55, 1, np.maximum(0, np.sin((t - 2.55) * 40)) * np.exp(-(t - 2.55) * 3))
save("g3_raspberry", band(buzz * flap * env, 180, 2400) + band(rng.normal(size=len(t)), 1500, 5000) * .15 * env, .6)

# A crack running through something that is only light.
t = ts(.6)
x = np.zeros(len(t))
for k in range(16):
    a = int(SR * (.02 * k * (1 + .4 * rng.random())))
    d = ts(.1)
    q = 1500 + 4200 * rng.random()
    s = np.sin(2 * np.pi * q * d) * np.exp(-d * 55) + rng.normal(size=len(d)) * np.exp(-d * 130) * .7
    m = min(len(s), len(x) - a)
    x[a:a + m] += s[:m] * (1 - .045 * k)
save("g3_crack", x, .7)

# A very small sneeze in a very big light: a squeak of a toy, then the light.
t = ts(.75)
f = np.where(t < .16, 1500 + 3800 * t, 2100 * np.exp(-(t - .16) * 5) + 500)
ph = 2 * np.pi * np.cumsum(f) / SR
bell = sum(np.sin(2 * np.pi * q * t) * np.exp(-np.maximum(0, t - .16) * d) for q, d in ((1318, 6), (1976, 7), (2637, 9))) * (t > .16)
save("g3_bless", np.sin(ph) * np.where(t < .16, np.minimum(1, t / .02), np.exp(-(t - .16) * 14)) + .4 * bell, .7)
