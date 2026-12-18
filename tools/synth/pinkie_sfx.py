# Pinkie's cartoon sounds (no voice model; no realistic pony vocals): a spring BOING and a
# toy-squeak GIGGLE (five quick rising slide-whistle chirps), synthesized.
import numpy as np, wave, sys
SR = 44100
out = sys.argv[1]
def save(name, x):
    x = x / max(1e-6, np.abs(x).max()) * 0.8
    with wave.open(f"{out}/{name}", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
def tone(freq, env):
    ph = 2 * np.pi * np.cumsum(freq) / SR
    return (np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph)) * env
# BOING: 0.55 s, pitch sweeps up then wobbles down with a spring vibrato.
n = int(SR * 0.55); t = np.arange(n) / SR
f = 180 + 260 * np.exp(-t * 7) * 0 + 120 * np.minimum(t / 0.04, 1) + 90 * np.sin(2 * np.pi * 14 * t) * np.exp(-t * 4)
f = f + 200 * np.exp(-((t - 0.03) / 0.03) ** 2)
env = np.minimum(t / 0.005, 1) * np.exp(-t * 5.5)
save("boing.wav", tone(f, env))
# GIGGLE: five chirps, each rising like a slide whistle, getting a little higher, quick.
parts = []
for k in range(5):
    n = int(SR * 0.085); t = np.arange(n) / SR
    f0 = 900 + 70 * k
    f = f0 + 500 * (t / t[-1]) ** 1.5
    env = np.sin(np.pi * t / t[-1]) ** 0.7
    parts.append(tone(f, env) * (1.0 - 0.08 * k))
    parts.append(np.zeros(int(SR * 0.045)))
save("giggle.wav", np.concatenate(parts))
# SQUEAK: one quick toy squeak for her bounce.
n = int(SR * 0.16); t = np.arange(n) / SR
f = 1300 + 700 * np.sin(np.pi * t / t[-1])
save("squeak.wav", tone(f, np.sin(np.pi * t / t[-1])))
