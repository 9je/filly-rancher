# Cloudsdale's sounds (world/cloud_feel.gd, cloud_shift.gd), synthesized: no recordings, no pony noises.
#   python3 tools/synth/cloudsdale_sfx.py game/assets/audio/scenes/cloud
# and assets/audio/ambient/bed_cloud.ogg: 40 s that join up, high air and far bells.
import os, sys, wave
import numpy as np
SR = 44100
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
rng = np.random.default_rng(12)
def save(name, x, peak=0.8):
    x = np.asarray(x, float); x = x / max(1e-6, np.abs(x).max()) * peak
    x[-200:] *= np.linspace(1, 0, 200) if not name.endswith("_loop") else 1
    with wave.open(f"{out}/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())
def T(s): return np.arange(int(SR * s)) / SR
def noise(n, lo, hi):
    f = np.fft.rfft(rng.standard_normal(n)); q = np.fft.rfftfreq(n, 1 / SR)
    f *= np.exp(-(q / hi) ** 4) * (1 - np.exp(-(q / max(lo, 1)) ** 4)); x = np.fft.irfft(f, n); return x / np.abs(x).max()
def sweep(f): return np.sin(2 * np.pi * np.cumsum(f) / SR)
def tail(x, s=.6, wet=.2):
    n = int(SR * s); ir = noise(n, 200, 5000) * np.exp(-np.arange(n) / SR * 6 / s); L = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, L) * np.fft.rfft(ir, L), L); return np.r_[x, np.zeros(n)] + wet * y / max(1e-6, np.abs(y).max()) * np.abs(x).max()
# Off a cushion: breath out of it, and under that a soft spring going up. C4, so the game can play it in tune.
t = T(.55); f = 261.6 * (.62 + .38 * (1 - np.exp(-t * 22))) * (1 + .035 * np.sin(2 * np.pi * 13 * t) * np.exp(-t * 7))
x = (sweep(f) + .35 * sweep(2 * f) * np.exp(-t * 9) + .12 * sweep(3 * f) * np.exp(-t * 14)) * np.minimum(t / .008, 1) * np.exp(-t * 6.5)
save("bounce", x + noise(len(t), 200, 1400) * np.exp(-t * 17) * .7, .75)
# The same with a bell on it: she hit it right.
t = T(1.1); x2 = sum(a * np.sin(2 * np.pi * 523.25 * r * t) * np.exp(-t * d) for r, a, d in ((1, 1, 4.5), (2, .5, 6), (3.01, .28, 9), (4.2, .12, 14)))
save("perfect", tail(x2, .6, .12), .6)
# Landing with nothing asked of it: a pillow.
t = T(.4); save("land", noise(len(t), 60, 700) * np.exp(-t * 15) * np.minimum(t / .006, 1) + .5 * sweep(90 - 60 * t) * np.exp(-t * 18), .7)
# A hoof in it.
for k in range(3):
    t = T(.13); save("hoof_cloud_%d" % (k + 1), noise(len(t), 120, 900 + 250 * k) * np.exp(-t * 34) * np.minimum(t / .01, 1), .5)
# Pushed: a long squeeze of down.
n = SR * 2; u = np.arange(n) / SR; save("push_loop", noise(n, 180, 1100) * (.75 + .25 * np.sin(2 * np.pi * u * 1.5)), .5)
# Bucked: thud, and it goes.
t = T(.6); save("buck", noise(len(t), 80, 1600) * np.exp(-t * 16) + .9 * sweep(150 * np.exp(-t * 6) + 55) * np.exp(-t * 11) + .25 * noise(len(t), 900, 5000) * np.exp(-((t - .12) / .1) ** 2), .85)
# Burst into bits.
t = T(.5); save("poof", noise(len(t), 300, 3800) * np.exp(-t * 11) * np.minimum(t / .02, 1) + .4 * sweep(420 * np.exp(-t * 5) + 80) * np.exp(-t * 13), .7)
# Rain out of one cloud; it joins up.
n = SR * 2; x = noise(n, 1200, 9000) * .35
for i in rng.integers(0, n, 170):
    m = 700; e = np.exp(-np.arange(m) / 90); x[(i + np.arange(m)) % n] += .5 * rng.uniform(.3, 1) * e * np.sin(2 * np.pi * rng.uniform(900, 3200) * np.arange(m) / SR)
save("rain_loop", x, .5)
# Snow out of one: small glass.
t = T(1.6); x = np.zeros(len(t))
for i in range(16):
    a = int(rng.uniform(0, 1.0) * SR); m = len(t) - a; v = t[:m]; f = 1046.5 * 2 ** (rng.choice([0, 2, 4, 7, 9, 12, 14, 16]) / 12)
    x[a:] += rng.uniform(.3, 1) * np.sin(2 * np.pi * f * v) * np.exp(-v * 9)
save("snow", tail(x, .8, .25), .5)
# Thunder small enough to stand by: a crack, then a barrel rolling off down stairs.
def thunder(name, s, lo, crack, pk):
    t = T(s); r = noise(len(t), 25, lo) * np.exp(-t * 2.3 / s * 1.6)
    for k in range(5): r *= 1 + .6 * np.exp(-((t - rng.uniform(.1, s * .7)) / .08) ** 2)
    save(name, r * np.minimum(t / .01, 1) + crack * noise(len(t), 1500, 9000) * np.exp(-t * 30), pk)
thunder("thunder", 1.5, 260, .8, .85)
thunder("thunder_big", 3.4, 170, 1.0, .95)
t = T(.22); save("spark", noise(len(t), 2500, 11000) * np.exp(-t * 20) * (rng.random(len(t) // 200 + 1).repeat(200)[:len(t)] > .4) + .3 * sweep(2600 - 7000 * t) * np.exp(-t * 26), .6)
n = SR * 2; u = np.arange(n) / SR; g = (rng.random(n // 300 + 1).repeat(300)[:n] > .82).astype(float); save("crackle_loop", noise(n, 2000, 9000) * np.convolve(g, np.ones(60) / 60, "same") + .1 * np.sin(2 * np.pi * 100 * u), .4)
# The press takes a bounce.
t = T(.9); x = noise(len(t), 100, 900) * np.exp(-t * 22) * .8 + sum(np.sin(2 * np.pi * 784 * r * t) * np.exp(-t * d) * a for r, a, d in ((1, .7, 7), (2.76, .3, 9), (5.4, .15, 16)))
save("stamp", tail(x, .5, .15), .7)
# A flake finished; a station finished.
def arp(name, notes, step, d, pk):
    t = T(step * len(notes) + 1.4); x = np.zeros(len(t))
    for i, m in enumerate(notes):
        a = int(i * step * SR); v = t[:len(t) - a]; f = 440 * 2 ** ((m - 69) / 12)
        x[a:] += (np.sin(2 * np.pi * f * v) + .35 * np.sin(4 * np.pi * f * v) * np.exp(-v * 5) + .12 * np.sin(2 * np.pi * f * 4.1 * v) * np.exp(-v * 12)) * np.exp(-v * d) * np.minimum(v / .004, 1)
    save(name, tail(x, 1.0, .18), pk)
arp("flake", (79, 84, 88, 91, 96), .07, 4, .6)
arp("done", (72, 76, 79, 84, 88, 91), .1, 3, .65)
arp("again", (74, 70), .13, 7, .5)
arp("pearl", (84, 91), .06, 6, .5)
# A gust; the draught you ride (joins up).
t = T(1.3); save("gust", noise(len(t), 250, 2200) * np.sin(np.pi * t / 1.3) ** 2, .6)
n = SR * 4; u = np.arange(n) / SR; save("wind_loop", noise(n, 200, 1300) * (.7 + .3 * np.sin(2 * np.pi * u / 4)), .5)
# A cloud herded through: a bell each.
t = T(1.2); save("bell", sum(a * np.sin(2 * np.pi * 659.3 * r * t) * np.exp(-t * d) for r, a, d in ((1, 1, 3.5), (2.4, .45, 6), (4.6, .2, 10))), .55)
# The winch: wood and rope, joins up; the vat set down; the lid; what is in it going out.
n = SR * 2; x = np.zeros(n)
for k in range(8):
    a = k * n // 8; m = int(SR * .2); v = np.arange(m) / SR; x[(a + np.arange(m)) % n] += noise(m, 300, 2400) * np.exp(-v * 45) + .6 * np.sin(2 * np.pi * (310 + 25 * (k % 2)) * v) * np.exp(-v * 40)
u = np.arange(n) / SR; x += .16 * sweep(190 + 30 * np.sin(2 * np.pi * u * .5) + 8 * np.sin(2 * np.pi * u * 3)) * (.5 + .5 * np.sin(2 * np.pi * u * 2)) ** 3
save("winch_loop", x, .55)
t = T(1.0); save("vat_down", noise(len(t), 40, 320) * np.exp(-t * 9) + .7 * sweep(74 - 14 * t) * np.exp(-t * 6) + .2 * sum(np.sin(2 * np.pi * f * t) * np.exp(-t * 7) for f in (412, 611, 930)), .85)
t = T(.9); save("lid", .6 * sum(np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, d in ((523, 5), (871, 6), (1340, 9))) + noise(len(t), 400, 2500) * np.exp(-((t - .05) / .05) ** 2), .5)
n = int(SR * 5); t = np.arange(n) / SR; x = noise(n, 200, 1800) * .5
for i, m in enumerate((60, 64, 67, 71, 74, 79)):
    a = int(i * .42 * SR); v = t[:n - a]; f = 440 * 2 ** ((m - 69) / 12); x[a:] += .32 * np.sin(2 * np.pi * f * v + 1.5 * np.sin(2 * np.pi * 4.5 * v)) * np.minimum(v / .5, 1)
save("pour", x * np.minimum(t / .3, 1) * np.minimum((5 - t) / 1.6, 1), .7)
# What is under it when nopony talks: one low warm note with a wrong one far inside it.
t = T(7); save("under", (np.sin(2 * np.pi * 98 * t) + .5 * np.sin(2 * np.pi * 147 * t) + .16 * np.sin(2 * np.pi * 207.7 * t) * np.minimum(t / 5, 1) + .1 * noise(len(t), 60, 300)) * np.sin(np.pi * t / 7) ** .6, .5)
# Somepony's wings, going by.
t = T(.9); save("whoosh", noise(len(t), 300, 3200) * np.exp(-((t - .35) / .16) ** 2), .7)
# The bed.
n = SR * 40; u = np.arange(n) / SR; x = noise(n, 120, 700) * (.55 + .25 * np.sin(2 * np.pi * u / 20) + .15 * np.sin(2 * np.pi * u / 8 + 1)) * .7
for i in range(9):
    a = int((i * 4.4 + rng.uniform(0, 1.5)) * SR); m = int(SR * 3); v = np.arange(m) / SR; f = 659.3 * 2 ** (rng.choice([0, 3, 5, 7, 10, 12]) / 12)
    x[(a + np.arange(m)) % n] += .035 * (np.sin(2 * np.pi * f * v) + .4 * np.sin(2 * np.pi * f * 2.4 * v) * np.exp(-v * 3)) * np.exp(-v * 1.8) * np.minimum(v / .01, 1)
bed = f"{out}/../../ambient/bed_cloud"
with wave.open(bed + ".wav", "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x / np.abs(x).max() * .5 * 32767).astype(np.int16).tobytes())
os.system(f"ffmpeg -v error -y -i {bed}.wav -c:a libvorbis -q:a 4 {bed}.ogg && rm {bed}.wav")
print("CLOUDSDALE_SFX_OK", len(os.listdir(out)))
