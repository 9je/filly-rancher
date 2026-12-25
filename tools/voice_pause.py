"""A real pause between two sentences of a take that ran them together.

    cd tools/voice (main checkout); PYTHONPATH= venv-sovits/bin/python <this file> <in.wav> <out.wav> <words before the pause> [seconds, 0.35]

Whisper says where the word before it ends and the next begins; the quietest place between is opened up (or, longer
already, left alone), with 12 ms fades so that nothing clicks. Prints how long the pause was and where it is now.
"""
import glob, os, sys
import numpy as np, soundfile as sf
from faster_whisper import WhisperModel
src, dst, n = sys.argv[1], sys.argv[2], int(sys.argv[3]); want = float(sys.argv[4]) if len(sys.argv) > 4 else 0.35
y, sr = sf.read(src, dtype="float32", always_2d=True); y = y.mean(1)
ear = WhisperModel(glob.glob("models/whisper/models--*/snapshots/*")[0], device="cpu", compute_type="int8", cpu_threads=int(os.environ.get("VOICE_THREADS", 2)))
words = [w for s in ear.transcribe(src, language="en", word_timestamps=True)[0] for w in s.words]
print(" ".join("%s@%.2f-%.2f" % (w.word.strip(), w.start, w.end) for w in words))
a, b = words[n - 1], words[n]
h = sr // 100; r = np.sqrt(np.convolve(y ** 2, np.ones(h * 2) / (h * 2), "same")[::h]); top = r.max()
lo, hi = int((a.start + a.end) * 50), int((b.start + b.end) * 50)  # between the middles of the two words
mid = lo + int(np.argmin(r[lo:hi + 1])); q = max(r[mid] * 1.5, top * 0.02)
i, j = mid, mid
while i > lo and r[i - 1] < q: i -= 1
while j < hi and r[j + 1] < q: j += 1
have = (j - i) / 100; add = max(0.0, want - have)
f = int(0.012 * sr); c = mid * h; head, tail = y[:c].copy(), y[c:].copy()
if add > 0:
    head[-f:] *= np.linspace(1, 0, f); tail[:f] *= np.linspace(0, 1, f)
    y = np.concatenate([head, np.zeros(int(add * sr), "float32"), tail])
sf.write(dst, y, sr)
print("PAUSE at %.2f s: was %.2f s (%.0f dB under the voice), now %.2f s, take %.2f s" % (mid / 100, have, 20 * np.log10(top / (r[mid] + 1e-7)), have + add, len(y) / sr))
