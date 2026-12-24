# Appleloosa's sounds (world/apple_story.gd), synthesized, all but the train's: no pony noises.
#   python3 tools/synth/apple_sfx.py game/assets/audio/scenes/apple
# and assets/audio/ambient/bed_desert.ogg: 48 s that join up, a dry wind, crickets in the heat, and a
# signboard on its chains now and then.
import os, sys, wave
import numpy as np
SR = 44100
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
rng = np.random.default_rng(4)
# The train is a real one now (tools/cut_train_sounds.py): these are still worked out, so the rest come out as they
# were, and not written.
REAL = {"whistle", "freight_whistle", "rail_clack", "train_loop", "roof_wind", "steam"}
def save(name, x, peak=0.8):
    if name in REAL: return
    x = np.asarray(x, float); x = x / max(1e-6, np.abs(x).max()) * peak
    with wave.open(f"{out}/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())
def T(s): return np.arange(int(SR * s)) / SR
def noise(n, lo, hi):
    f = np.fft.rfft(rng.standard_normal(n)); q = np.fft.rfftfreq(n, 1 / SR)
    f *= np.exp(-(q / hi) ** 4) * (1 - np.exp(-(q / max(lo, 1)) ** 4)); x = np.fft.irfft(f, n); return x / np.abs(x).max()
# The bell in the tower: partials of a real bell, a hard strike.
t = T(4.2); x = 0
for r, a, d in ((.5, .6, .7), (1, 1, 1.0), (1.19, .7, 1.4), (1.5, .45, 1.7), (2, .6, 2.0), (2.66, .3, 3), (4.1, .2, 5)):
    x = x + a * np.sin(2 * np.pi * 294 * r * t) * np.exp(-t * d)
x[:900] += noise(900, 800, 6000) * np.linspace(.6, 0, 900)
save("clock_bell", x)
# The wrong bell: a dinner triangle.
t = T(1.1); save("dinner_bell", sum(np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, d in ((1870, 4), (2960, 5), (4410, 7))), .6)
# The clock's works.
t = T(.09); save("tick", noise(len(t), 900, 5000) * np.exp(-t * 90) + .5 * np.sin(2 * np.pi * 1250 * t) * np.exp(-t * 70), .5)
# A steam whistle: a chord that slides up into itself, breath round it.
def whistle(name, notes, s, bend=.94):
    t = T(s); env = np.minimum(t / .07, 1) * np.minimum((s - t) / .35, 1); g = bend + (1 - bend) * np.minimum(t / .22, 1) - .03 * np.clip((t - s + .4) / .4, 0, 1)
    x = sum(np.sin(2 * np.pi * np.cumsum(f * g * (1 + .003 * np.sin(2 * np.pi * 5.5 * t + i))) / SR) * (1 - .12 * i) for i, f in enumerate(notes))
    save(name, (x * .5 + noise(len(t), 500, 4500) * .5) * env, .7)
whistle("whistle", (392, 494, 587, 740), 1.5)
whistle("freight_whistle", (311, 370, 466, 554), 2.6, .9)
# Two wheels over a joint in the rails.
t = T(.5); x = np.zeros(len(t))
for at in (.02, .16):
    i = int(at * SR); n = len(t) - i; u = t[:n]
    x[i:] += (noise(n, 60, 900) * np.exp(-u * 26) + .8 * np.sin(2 * np.pi * 96 * u) * np.exp(-u * 20) + .15 * np.sin(2 * np.pi * 1730 * u) * np.exp(-u * 40))
save("rail_clack", x, .7)
# The train going by, two seconds that join up: chuffs over a low rumble.
n = SR * 2; x = np.zeros(n); r = noise(n, 30, 240)
for k in range(8):
    i = k * n // 8; u = np.arange(n) / SR; c = noise(n, 200, 2600) * np.exp(-u * 13) * np.minimum(u / .012, 1) * (1.0 if k % 4 == 0 else .7)
    x += np.roll(c, i)
save("train_loop", x + r * .55, .7)
# Wind on a car roof, joined up.
n = SR * 4; u = np.arange(n) / SR; save("roof_wind", noise(n, 120, 1500) * (.7 + .3 * np.sin(2 * np.pi * u / 4) * np.sin(2 * np.pi * u * .5)), .6)
# Steam let go; a pie landing; a pie in the air; the pin; the door; a pump's stroke; a throw.
t = T(1.0); save("steam", noise(len(t), 1500, 9000) * np.minimum(t / .03, 1) * np.exp(-t * 2.6), .6)
t = T(.5); save("splat", noise(len(t), 90, 1800) * np.exp(-t * 17) + .7 * np.sin(2 * np.pi * np.cumsum(190 * np.exp(-t * 14) + 50) / SR) * np.exp(-t * 12), .85)
t = T(.45); save("pie_fly", noise(len(t), 500, 2600) * np.sin(np.pi * t / .45) ** 2, .5)
t = T(.9); x = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, a, d in ((212, 1, 9), (547, .8, 7), (1310, .5, 9), (2230, .3, 14))); x[:1200] += noise(1200, 300, 5000); save("clunk", x)
t = T(1.1); save("door_slide", noise(len(t), 150, 1600) * (.5 + .5 * np.sin(2 * np.pi * 17 * t) ** 2) * np.minimum(t / .1, 1) * np.minimum((1.1 - t) / .08, 1), .6)
t = T(.36); save("pump", noise(len(t), 200, 2200) * np.exp(-t * 15) * .6 + np.sin(2 * np.pi * np.cumsum(330 - 420 * t) / SR) * np.exp(-t * 11), .6)
t = T(.5); save("flutter", noise(len(t), 700, 5000) * (.5 + .5 * np.sin(2 * np.pi * 21 * t)) * np.sin(np.pi * t / .5), .4)

def bed():
    n = SR * 48; u = np.arange(n) / SR
    br = .6 + .25 * np.sin(2 * np.pi * u / 48 * 3) + .15 * np.sin(2 * np.pi * u / 48 * 7 + 1)
    x = noise(n, 70, 520) * br * .8 + noise(n, 500, 1900) * br ** 2 * .22
    # Heat: thin chirring that comes and goes, high up.
    for f, k, ph in ((4300, 2, .3), (5150, 5, 2.0)):
        gate = np.clip(np.sin(2 * np.pi * u / 48 * k + ph), 0, 1) ** 1.5
        x = x + noise(n, f - 200, f + 200) * gate * (.5 + .5 * np.sin(2 * np.pi * 24 * u)) * .05
    for at, f in ((6.0, 610), (19.5, 560), (21.0, 640), (37.2, 590)):
        i = int(at * SR); m = int(.55 * SR); v = np.arange(m) / SR
        sq = np.sin(2 * np.pi * np.cumsum(f + 90 * np.sin(np.pi * v / .55)) / SR) * (.5 + .5 * np.sign(np.sin(2 * np.pi * 47 * v))) * np.sin(np.pi * v / .55) ** 2
        x[i:i + m] += sq * .035
    return x
import subprocess, tempfile
_o, out = out, tempfile.mkdtemp(dir=os.environ.get("TMPDIR"))
save("bed_desert", bed(), .28)
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f"{out}/bed_desert.wav", "-c:a", "libvorbis", "-q:a", "4", os.path.join(_o, "../../ambient/bed_desert.ogg")], check=True)
os.remove(f"{out}/bed_desert.wav"); os.rmdir(out)
