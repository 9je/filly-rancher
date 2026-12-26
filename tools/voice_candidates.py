"""THREE INVENTED VOICES FOR TUMBLE, the same four lines each, for the owner's ear (2026-12-26). No model, clip or likeness of any
person goes in: each voice is made from a written description, and then held to its own first clip.

    cd tools/voice (main checkout); PYTHONPATH= venv-sovits/bin/python <this file> <out dir> refs|lines|pick

What was wrong before: one flat reference sentence for every mood ("Siri"), or references of ten different moods and heights, one
picked per line ("ten different fillies"). Here each line has its own direction in words and one and the same voice under it.
refs: ten or twelve tries at each description; the one nearest its own height, clear and lively, is the voice.  lines: six takes a line.
pick: the words right (Whisper), then most like the voice, near its height, alive, no rush.
"""
import glob, json, os, re, sys
import numpy as np, soundfile as sf, torch
torch.backends.cudnn.enabled = False
V = os.getcwd(); out = os.path.abspath(sys.argv[1]); step = sys.argv[2]; HERE = os.path.dirname(os.path.abspath(__file__))
os.makedirs(out, exist_ok=True)
VOICES = {  # how she sounds, and her height in Hz
    "a": ("A bright sunny teenage girl playing a cheerful little pony in a cartoon, clear forward voice, bouncy and warm, big smiles, natural acting, American accent, clean studio recording", 330),
    "b": ("A scrappy twelve year old tomboy, low husky slightly raspy voice, warm and playful, quick, cheeky, American accent, natural conversational tone", 245),
    "c": ("A gentle shy girl of thirteen, soft airy breathy voice, sweet and sincere, a little unsure of herself, unhurried, American accent, natural", 290),
}
TEXT = "Oh, hi there! I know every single pony in this valley. Well, almost. Do you want to come and see the pens with me? It's not far, I promise!"
LINES = [  # name, words, what to do with them
    ("cheerful", "Hi! I know every pony in the valley!", "excited, beaming, proud of herself, energetic"),
    ("worried", "I went to visit. No pony was in.", "puzzled and a little worried, trying to sound fine, slower"),
    ("joke", "Fewer names! I'm getting faster!", "cheerful and proud, missing the point completely, bouncy"),
    ("quiet", "Oh. Okay! Maybe next time.", "quiet, disappointed, then making herself brave, soft"),
]


def vox():
    sys.path.append(V + "/models/vx_libs")
    from voxcpm import VoxCPM
    # Its layers are made small from the start: made in full and then halved, loading took over 9 GB of the PC's memory.
    for L in (torch.nn.Linear, torch.nn.Embedding):
        def slim(self, *a, _was=L.__init__, **k):
            k["dtype"] = k.get("dtype") or torch.bfloat16
            _was(self, *a, **k)
        L.__init__ = slim
    return VoxCPM.from_pretrained(V + "/models/voxcpm2", load_denoiser=False, optimize=False, device=os.environ.get("VOICE_DEV", "cuda"))


def measure(f):
    import librosa
    y, sr = librosa.load(f, sr=24000)
    f0 = librosa.pyin(y, fmin=90, fmax=800, sr=sr, frame_length=1200, hop_length=240)[0]; v = f0[~np.isnan(f0)]
    r = 20 * np.log10(librosa.feature.rms(y=y, frame_length=600, hop_length=240)[0] + 1e-7); on = np.where(r > np.percentile(r, 95) - 30)[0]
    hz = float(np.median(v)) if len(v) > 5 else 1.0
    return hz, float(np.std(12 * np.log2(v / hz))) if len(v) > 5 else 0.0, (on[-1] - on[0] + 1) * 0.01


if step == "refs":
    m = vox()
    for k, (d, hz) in VOICES.items():
        for seed in range(10):
            f = f"{out}/{k}/ref_{seed}.wav"; os.makedirs(os.path.dirname(f), exist_ok=True)
            if os.path.exists(f): continue
            torch.manual_seed(100 + seed)
            sf.write(f, np.asarray(m.generate(text=f"({d}){TEXT}", cfg_value=2.0, inference_timesteps=16), dtype=np.float32), m.tts_model.sample_rate)
        print("REFS", k, flush=True)
elif step == "lines":
    m = vox(); R = json.load(open(out + "/refs.json"))
    for k in VOICES:
        for name, words, how in LINES:
            for seed in range(6):
                f = f"{out}/{k}/{name}@{seed}.wav"
                if os.path.exists(f): continue
                torch.manual_seed(7 + seed)
                # (Told to be excited, the shy one jumped from 250 to 400 Hz: somebody else.)
                if (k, name) == ("c", "cheerful"): how = "happy, sincere, smiling softly, a little shy"
                sf.write(f, np.asarray(m.generate(text=f"({how}){words}", reference_wav_path=R[k], cfg_value=2.0, inference_timesteps=16), dtype=np.float32), m.tts_model.sample_rate)
        print("LINES", k, flush=True)
else:
    sys.argv = [sys.argv[0], V]; sys.path.insert(0, HERE)
    import difflib
    import voice_score as S
    from faster_whisper import WhisperModel
    ear = WhisperModel(glob.glob(V + "/models/whisper/models--*/snapshots/*")[0], device="cpu", compute_type="int8", cpu_threads=2)
    plain = lambda t: re.sub("[^a-z]", "", t.lower().replace("every pony", "everypony").replace("everybody", "everypony").replace("nobody", "nopony").replace("okay", "ok"))
    R = json.load(open(out + "/refs.json")) if os.path.exists(out + "/refs.json") else {}
    for k, (d, hz) in VOICES.items():
        if step == "pickrefs":
            got = []
            for f in sorted(glob.glob(f"{out}/{k}/ref_*.wav")):
                h, sd, secs = measure(f); said = " ".join(x.text for x in ear.transcribe(f, language="en")[0]); q = difflib.SequenceMatcher(None, plain(TEXT), plain(said)).ratio()
                u = S.mos(S.load(f)); rough = h < 1.2 * hz and h > hz / 1.2
                got.append((u + 0.25 * min(sd, 5) - 6 * abs(np.log2(h / hz)) - (3 if q < 0.93 else 0) - max(0, secs - 11), f)); print(f"{k} {os.path.basename(f)} {h:.0f} Hz spread {sd:.1f} {secs:.1f} s clear {u:.2f} words {q:.2f} -> {got[-1][0]:.2f}", flush=True)
            R[k] = max(got)[1]; print("VOICE", k, R[k])
        else:
            e = S.emb(S.load(R[k])); rh, _, _ = measure(R[k])
            for name, words, how in LINES:
                got = []
                for f in sorted(glob.glob(f"{out}/{k}/{name}@*.wav")):
                    h, sd, secs = measure(f); said = " ".join(x.text for x in ear.transcribe(f, language="en")[0]); q = difflib.SequenceMatcher(None, plain(words), plain(said)).ratio()
                    like = float(e @ S.emb(S.load(f))); u = S.mos(S.load(f))
                    got.append((6 * like + 0.5 * u + 0.15 * min(sd, 5) - 3 * max(0, abs(np.log2(h / rh)) - 0.2) - (5 if q < 0.93 else 0) - (1 if secs < 1.4 else 0), f, f"{h:.0f} Hz spread {sd:.1f} {secs:.2f} s like {like:.2f} clear {u:.2f} words {q:.2f} [{said.strip()}]"))
                got.sort(reverse=True); print("PICK", k, name, os.path.basename(got[0][1]), f"{got[0][0]:.2f}", got[0][2], flush=True)
                for g in got[1:4]: print("     then", os.path.basename(g[1]), f"{g[0]:.2f}", g[2])
    json.dump(R, open(out + "/refs.json", "w"), indent=1)
