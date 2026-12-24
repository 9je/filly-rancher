#!/usr/bin/env python3
"""THE TRAIN, cut from real narrow gauge steam (owner 2026-12-24: "Train noises read as scary and suspenseful not train").

  python3 tools/cut_train_sounds.py      -> game/assets/audio/scenes/apple/*.wav   (played by world/train_sound.gd, apple_story.gd)

Sources: BBC Sound Effects archive (https://sound-effects.bbcrewind.co.uk; the same source and terms as the rest of the
game's ambience, tools/sound_manifest.txt), kept in tools/sound_cache:
  07038212  Narrow-Gauge Light Railway, exterior, train leaves station          chuff_1..6, hiss, steam
  (train_loop and roof_ride, the freight's: chuffs, clacks and coach of these, laid out on one even beat)
  07038228  Narrow-Gauge Light Railway, whistles from moving train              whistle (a chime: G, C, E)
  07038211  Narrow-Gauge Light Railway, exterior, whistles and leaves station   freight_whistle (F sharp major, lower)
  07038220  Narrow-Gauge Light Railway, into constant run, in closed coach      coach
  07041121  Blaenau Ffestiniog Light Railway, train slows and stops             clack_1..4, rail_clack
  07041052  Steam Train, screech of brakes                                      brakes (its gentle end)
  07012070  Hand bell ringing (medium note)                                     station_bell
The synthesized ones they took the place of: _archive/train_sounds_2026-12-24.
"""
import os, subprocess, numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfiltfilt
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE, OUT, SR = R + "/tools/sound_cache/", R + "/game/assets/audio/scenes/apple/", 44100
URL = "https://sound-effects-media.bbcrewind.co.uk/wav/%s.wav"
def load(i):
    f = CACHE + i + ".wav"
    if not os.path.exists(f): subprocess.check_call(["curl", "-sfo", f, URL % i])
    sr, x = wavfile.read(f); assert sr == SR, sr
    x = x.astype(float) / 32768
    return x.mean(1) if x.ndim > 1 else x
def hp(x, f): return sosfiltfilt(butter(2, f, "high", fs=SR, output="sos"), x)
def lp(x, f): return sosfiltfilt(butter(2, f, "low", fs=SR, output="sos"), x)
cut = lambda x, a, b: x[int(a * SR):int(b * SR)]
def fade(x, i, o):
    x = x.copy(); a, b = int(i * SR), int(o * SR); x[:a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2; x[-b:] *= np.cos(np.linspace(0, np.pi / 2, b)) ** 2; return x
def rms(x): return np.sqrt(np.mean(x * x))
def put(name, x, peak=None, level=None, keep=False):
    """To a peak, or to an RMS with nothing over -1.5 dB (soft knee)."""
    if level is not None:
        x = x * 10 ** (level / 20) / rms(x); c = 10 ** (-1.5 / 20); x = np.where(abs(x) > .6 * c, np.sign(x) * (.6 * c + .4 * c * np.tanh((abs(x) - .6 * c) / (.4 * c))), x)
    else: x = x * 10 ** (peak / 20) / abs(x).max()
    wavfile.write(OUT + name + ".wav", SR, (x * 32767).astype("<i2")); print("%-16s %5.2f s  peak %6.1f  rms %6.1f" % (name, len(x) / SR, 20 * np.log10(abs(x).max()), 20 * np.log10(rms(x))))
def room(x, wet=.35, secs=.5):
    """The inside of a hill: soft on top, a short round echo."""
    n = int(secs * SR); r = np.random.default_rng(3).standard_normal(n) * np.exp(-np.arange(n) / SR * 9 / secs * .8); r = lp(r, 1400); r /= np.sqrt((r * r).sum())
    y = np.convolve(x, r) if len(x) < 40000 else np.fft.irfft(np.fft.rfft(x, len(x) + n) * np.fft.rfft(r, len(x) + n))
    z = np.zeros(max(len(y), len(x))); z[:len(x)] += lp(x, 1300); z[:len(y)] += lp(y, 1300) * wet; return z
def loop(x, a, secs, join):
    """`secs` of it from `a`, the end laid into the beginning with equal power."""
    n, j = int(secs * SR), int(join * SR); y = x[int(a * SR):int(a * SR) + n + j].copy(); t = np.linspace(0, np.pi / 2, j)
    y[:j] = y[:j] * np.sin(t) + y[n:n + j] * np.cos(t); return y[:n]

# CHUFFS: single ones, as it gets under way (it stands alone by then: the drain cocks are shut).
dep = hp(load("07038212"), 150); w = cut(dep, 11.2, 19.6); e = np.convolve(w * w, np.hanning(int(.05 * SR)), "same"); at = []
for i in np.argsort(e)[::-1]:
    if e[i] < e.max() * .06: break
    if all(abs(i - k) > .22 * SR for k in at): at.append(i)
at = sorted(at); print("chuffs at", [round(11.2 + i / SR, 2) for i in at])
chuffs = []
for i in at[2:]:
    if len(chuffs) == 6 or i + .3 * SR > len(w): break
    c = fade(w[max(0, i - int(.075 * SR)):i + int(.26 * SR)], .02, .15); chuffs.append(c / rms(c))
for k, c in enumerate(chuffs):
    put("chuff_%d" % (k + 1), c, level=-15); put("chuff_tunnel_%d" % (k + 1), fade(room(c)[:int(.6 * SR)], .004, .25), level=-19)
# CLICKETY-CLACK: a pair of wheels over a joint, twice. No thud under it: that was the knock in the dark.
ff = hp(load("07041121"), 230); w = cut(ff, 3.5, 20); e = np.convolve(w * w, np.hanning(int(.16 * SR)), "same"); at = []
for i in np.argsort(e)[::-1]:
    if len(at) == 4: break
    if .3 * SR < i < len(w) - .4 * SR and all(abs(i - k) > .9 * SR for k in at): at.append(i)
print("clacks at", [round(3.5 + i / SR, 2) for i in sorted(at)]); clacks = []
for k, i in enumerate(sorted(at)):
    c = fade(w[i - int(.2 * SR):i + int(.24 * SR)], .05, .12); clacks.append(c / rms(c)); put("clack_%d" % (k + 1), clacks[-1], level=-20)
put("rail_clack", clacks[0], level=-17)
# The run of it, from a seat inside.
co = hp(load("07038220"), 170); bed = loop(co, 224.0, 14.0, 1.2); put("coach", bed, level=-24)
y = room(np.tile(bed, 3), .3); put("coach_tunnel", y[len(bed):2 * len(bed)], level=-26)
# WHISTLES. Two notes, up: toot, toooot; the low one the same pull a fourth down.
wh = hp(load("07038228"), 500); a = cut(wh, 7.78, 8.32); lo = np.interp(np.arange(0, len(a) - 1, .749), np.arange(len(a)), a); b = cut(wh, 5.34, 7.25)
x = np.zeros(int(2.55 * SR)); lo = fade(lo, .015, .22); x[:len(lo)] += lo / rms(lo) * .85; k = int(.46 * SR); b = fade(b, .02, .3)[:len(x) - k]; x[k:k + len(b)] += b / rms(b)
put("whistle", x, level=-15)
# (After a second and a half of it there are voices on the platform: that much, laid end into beginning.)
fw = hp(load("07038211"), 380); y = np.concatenate([cut(fw, 42.05, 42.45), loop(fw, 42.45, .75, .35), loop(fw, 42.45, .75, .35), cut(fw, 42.45, 43.2)])
put("freight_whistle", fade(y, .05, .5), level=-16)
# Steam let go: at the start and the stop; and the short one of the roofs.
raw = load("07038212"); put("hiss", fade(hp(cut(raw, 6.3, 9.3), 700), .05, 2.0), level=-20); put("steam", fade(hp(cut(raw, 1.2, 2.3), 700), .02, .7), level=-17)
put("brakes", fade(lp(hp(cut(load("07041052"), 11.6, 13.4), 600), 3200), .35, .7), level=-24)
put("station_bell", fade(hp(cut(load("07012070"), .5, 4.6), 300), .005, 1.6), level=-22)
# THE FREIGHT, one even beat that joins up: four chuffs to a turn of the wheels, the first the loudest, over its clacks.
def beat(n_chuffs, secs, chuff_db, clack_at, soft=None):
    n = int(secs * SR); x = np.zeros(n)
    def lay(y, t, db):
        i = (int(t * SR) + np.arange(len(y))) % n; x[i] += y * 10 ** (db / 20)
    for k in range(n_chuffs):
        c = chuffs[(k * 5) % len(chuffs)]; lay(lp(c, soft) if soft else c, k * secs / n_chuffs, chuff_db - (0 if k % 4 == 0 else 3.5))
    for k, t in enumerate(clack_at): lay(clacks[k % 4], t * secs, chuff_db - 2)
    return x
bed = loop(co, 232.0, 6.4, 1.0); u = np.arange(len(bed)) / SR
put("train_loop", beat(28, 6.4, 0, [k / 8 + .02 for k in range(8)]) + bed / rms(bed) * .30, level=-17)
wind = loop(hp(load("07038220"), 900), 90.0, 6.4, 1.0)   # (air past the coach: no howl in it)
put("roof_ride", beat(32, 6.4, -4, [k / 8 + .02 for k in range(8)], 2600) + bed / rms(bed) * .30 + wind / rms(wind) * .22, level=-19)
