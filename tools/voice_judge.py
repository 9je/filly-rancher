"""Measure every take voice_ready.py wrote for a pony, and rank them per line.

    cd tools/voice; venv-sovits/bin/python <this file> <pony> <lines.tsv> <takes dir> [wav=key ...]

Writes <takes dir>/<pony>/judge.tsv, best first: key, take, score, UTMOS, likeness to her show clips,
word match (Whisper large-v3-turbo), seconds, syllables a second, pitch spread in semitones,
noise floor in dB under the voice, clipped samples, what was heard. Extra wav=key arguments are
judged by the same rules (the takes in the game now, tag "old").
Marked down hard: words wrong, clipped, a held or rushed reading, a noise floor over -30 dB.
voice_install.py puts the best take of one tag into the game.
"""
import difflib, glob, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); V = os.getcwd()
pony, lines, out = sys.argv[1], os.path.abspath(sys.argv[2]), os.path.abspath(sys.argv[3])
extra = [a.split("=") for a in sys.argv[4:]]
sys.argv = [sys.argv[0], V]; sys.path.insert(0, HERE)
import voice_score as S
import numpy as np, torch, librosa
from transformers import WhisperForConditionalGeneration, WhisperProcessor
M = V + "/models/whisper_turbo"
T = torch.float32 if S.D == "cpu" else torch.float16
proc = WhisperProcessor.from_pretrained(M)
asr = WhisperForConditionalGeneration.from_pretrained(M, torch_dtype=T).to(S.D).eval()
J = {j[1]: j[2] for j in (l.rstrip("\n").split("\t") for l in open(lines) if l.strip()) if j[0] == pony}


def norm(t):
    t = re.sub(r"[^a-z' ]", " ", t.lower().replace("800", "eight hundred")).replace("'", "")
    for a, b in ((r"\b(no|every|some|any) (pony|body|ponies)", r"\1pony"), (r"\b(no|every|some|any)body\b", r"\1pony"), ("gonna", "going to"),
                 ("okay", "ok"), ("mauds", "maud is"), ("ponyvillains", "ponyvillians"), ("flier", "flyer"), (r"peek a boo", "peekaboo"), (r"ta da+h?", "tada"), (r"\bya\b", "you"), (r"\babout\b", "bout"), (r"\bmornin\b", "morning"), (r"\b(yer|youre)\b", "your")):
        t = re.sub(a, b, t)
    return "".join(t.split())


def syl(t): return max(1, sum(max(1, len(re.findall(r"[aeiouy]+", w)) - (w.endswith("e") and len(re.findall(r"[aeiouy]+", w)) > 1)) for w in re.findall(r"[a-z']+", t.lower())))


@torch.no_grad()
def heard(w):
    f = proc(w.numpy(), sampling_rate=16000, return_tensors="pt").input_features.to(S.D, T)
    return proc.batch_decode(asr.generate(f, language="en", task="transcribe", max_new_tokens=60), skip_special_tokens=True)[0].strip()


def shape(w):
    x = w.numpy(); r = librosa.feature.rms(y=x, frame_length=512, hop_length=160)[0]
    db = 20 * np.log10(r + 1e-7); top = np.percentile(db, 95); on = np.where(db > top - 30)[0]
    secs = (on[-1] - on[0] + 1) * 0.01; floor = np.percentile(db, 3) - top
    f0 = librosa.yin(x[on[0] * 160:(on[-1] + 1) * 160 + 1024], fmin=90, fmax=700, sr=16000, frame_length=1024, hop_length=160)
    e = db[on[0]:on[-1] + 1][:len(f0)]; v = f0[:len(e)][(e > top - 18)]
    v = v[(v > 100) & (v < 650)]
    return secs, floor, float(np.std(12 * np.log2(v / np.median(v)))) if len(v) > 8 else 0.0


m, sl, sm = S.bank(pony) if not os.path.exists(f"{out}/{pony}/bank.txt") else (None, [0], [3])
if m is None:
    es = torch.stack([S.emb(S.load(p)) for p in open(f"{out}/{pony}/bank.txt").read().split("\n") if p]); m = es.mean(0); m = m / m.norm()
print(f"SHOW\t{pony}\tmos {np.mean(sm):.2f}\tlike {np.mean(sl):.3f} (lowest {min(sl):.3f})", flush=True)
old = f"{out}/{pony}/judge.tsv"; done = {}
if os.path.exists(old):
    for l in open(old):
        c = l.rstrip("\n").split("\t"); done[c[1]] = c
rows = []
# On a processor the big ear takes 20 s a take. JUDGE_LAZY=n: a small one (small.en) hears them all, and the big one
# only from the best down, till n of a line are right by both.
LAZY = int(os.environ.get("JUDGE_LAZY", 0))
if LAZY:
    from faster_whisper import WhisperModel
    small = WhisperModel(glob.glob(V + "/models/whisper/models--*/snapshots/*")[0], device="cpu", compute_type="int8", cpu_threads=int(os.environ.get("VOICE_THREADS", 4)))
todo = [(os.path.basename(p).split("@")[0], p) for p in sorted(glob.glob(f"{out}/{pony}/*@*.wav"))] + [(k, p) for p, k in extra]
for key, p in todo:
    if key not in J: continue
    name = os.path.basename(p) if "@" in os.path.basename(p) else f"{key}@old@" + os.path.basename(p)
    if name in done: rows.append(done[name]); continue
    w = S.load(p); clip = int((w.abs() > 0.995).sum())
    try: secs, floor, wob = shape(w)
    except Exception as e: print("BAD", name, e); continue
    if len(w) < 4000: continue
    h = " ".join(x.text.strip() for x in small.transcribe(w.numpy(), language="en")[0]) if LAZY else heard(w); q = difflib.SequenceMatcher(None, norm(J[key]), norm(h)).ratio()
    u, s = S.mos(w), float(m @ S.emb(w)); rate = syl(J[key]) / secs
    rows.append([key, name, "0", f"{u:.2f}", f"{s:.3f}", f"{q:.2f}", f"{secs:.2f}", f"{rate:.1f}", f"{wob:.1f}", f"{floor:.0f}", str(clip), h])
top = float(np.mean(sm)) + 0.5  # past "as natural as the show" UTMOS only rewards a blander, more adult read
def total(r):
    u, s, q, secs, rate, _, floor, clip = map(float, r[3:11])
    return "%.3f" % (min(u, top) + 6 * s - 6 * max(0, 0.97 - q) - 0.6 * max(0, rate - 6.5) - 0.8 * max(0, 2.4 - rate) - (3 if clip > 8 else 0) - 0.15 * max(0, floor + 30))
for r in rows: r[2] = total(r)
rows.sort(key=lambda r: (r[0], -float(r[2])))
if LAZY:
    tries, good, path = {}, {}, {os.path.basename(p): p for _, p in todo}
    for r in rows:
        lost = max((float(x[5]) for x in rows if x[0] == r[0] and not x[11].endswith("(both)")), default=1) < 0.9 and r[0] not in good
        if lost: tries[r[0]] = 0  # a word the small ear never gets: the big one decides, on the best four
        if good.get(r[0], 0) >= LAZY or (float(r[5]) < 0.9 and r[0] not in tries) or tries.get(r[0], 0) >= 4: continue
        if not r[11].endswith(" (both)"):
            h = heard(S.load(path[r[1]])); q = difflib.SequenceMatcher(None, norm(J[r[0]]), norm(h)).ratio()
            if r[0] in tries: tries[r[0]] += 1
            else: q = min(q, float(r[5]))
            r[5] = "%.2f" % q; r[11] = f"{r[11]} / {h} (both)"; r[2] = total(r)
        good[r[0]] = good.get(r[0], 0) + (float(r[5]) >= 0.97)
    rows.sort(key=lambda r: (r[0], not (r[11].endswith(" (both)") and float(r[5]) >= 0.9), -float(r[2])))
open(old, "w").write("".join("\t".join(r) + "\n" for r in rows))
tags = {}
for r in rows: tags.setdefault(r[1].split("@")[1], {}).setdefault(r[0], []).append(r)
for t, k in tags.items():
    a = np.array([[float(x) for x in r[2:9]] for v in k.values() for r in v]); b = np.array([[float(x) for x in v[0][2:9]] for v in k.values()])
    f = lambda z: "score %.2f mos %.2f like %.3f words %.2f secs %.2f syl/s %.1f wob %.1f" % tuple(z.mean(0))
    print(f"{pony}\t{t}\tlines {len(k)} takes {len(a)}\n   all  {f(a)}\n   best {f(b)}", flush=True)
