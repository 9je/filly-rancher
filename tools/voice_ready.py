"""Takes of the lines in a list with ready-made voices (see docs/notes-voice.md, 2026-12-22).
VOICE_DEV=cpu VOICE_THREADS=2 runs it (and voice_judge.py) without the graphics card. SPEED=0.85: slower speech (sovits).

    cd tools/voice (main checkout); PYTHONPATH= venv-sovits/bin/python <this file> sovits <pony> <lines.tsv> <out dir> <tag> <gpt.ckpt> <sovits.pth> [takes]
    ... vox <pony> <lines.tsv> <out dir> <tag> [takes]

Reference clips are the pony's own show clips in the line's mood, the cleanest and most like her
first (refs.json in the out dir). Every take is written; voice_judge.py measures and picks.
"""
import glob, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); V = os.getcwd()
mode, pony, lines, out, tag = sys.argv[1:6]
rest = sys.argv[6:]
lines, out = os.path.abspath(lines), os.path.abspath(out)
os.makedirs(f"{out}/{pony}", exist_ok=True)
import numpy as np, soundfile as sf, torch
torch.set_num_threads(int(os.environ.get("VOICE_THREADS", 4)))
torch.backends.cudnn.enabled = False  # MIOpen compiles a kernel for every new length: minutes
DEV = os.environ.get("VOICE_DEV", "cuda")  # cpu: slower, and the card stays free
J = [l.rstrip("\n").split("\t") for l in open(lines) if l.strip()]
J = [j[1:] for j in J if j[0] == pony]
if os.environ.get("KEYS"): J = [j for j in J if j[0] in os.environ["KEYS"].split(",")]


def refs():
    f = f"{out}/{pony}/refs.json"
    if os.path.exists(f): return json.load(open(f))
    argv, sys.argv = sys.argv, [sys.argv[0], V]
    sys.path.insert(0, HERE); import voice_score as S; sys.argv = argv
    m, _, _ = S.bank(pony)
    d = {"rainbowdash": "rainbowdash2"}.get(pony, pony)
    base = "data" if os.path.exists(f"data/{d}.list") else "vast/data"
    R = {}
    for l in open(f"{base}/{d}.list"):
        p, _, _, t = l.rstrip("\n").split("|", 3)
        p = f"{V}/{base}/{d}/{os.path.basename(p)}"
        if not os.path.exists(p): continue
        n = sf.info(p).duration
        if 3.1 <= n <= 9 and len(t.split()) >= 5: R.setdefault(os.path.basename(p).split("_")[2].split("+")[0], []).append((p, t))
    import random; random.seed(3)
    for k in R:
        c = []
        for p, t in random.sample(R[k], min(60, len(R[k]))):
            w = S.load(p); c.append((S.mos(w) + 4 * float(m @ S.emb(w)), p, t))
        R[k] = [x[1:] for x in sorted(c, reverse=True)[:4]]
    json.dump(R, open(f, "w"), indent=1); return R


R = refs()
print("REFS", {k: len(v) for k, v in R.items()}, flush=True)
def picks(moods, n):
    have = [m for m in moods.split(",") if R.get(m)] or (["Neutral"] if R.get("Neutral") else list(R)[:1])
    per = max(1, -(-n // len(have)))
    return [(m, i % min(3, len(R[m])), 11 + 37 * i) for m in have for i in range(per)]


if mode == "sovits":
    gpt, vits = map(os.path.abspath, rest[:2]); n = int(rest[2]) if len(rest) > 2 else 12
    G = V + "/src/GPT-SoVITS"; os.chdir(G); sys.path[:0] = [G, G + "/GPT_SoVITS"]; sys.argv = sys.argv[:1]
    from TTS_infer_pack.TTS import TTS, TTS_Config
    from process_ckpt import get_sovits_version_from_path_fast as ver
    P = "GPT_SoVITS/pretrained_models"; vv = ver(vits)[1]; print("VERSION", vv, flush=True)
    tts = TTS(TTS_Config({"custom": {"device": DEV, "is_half": DEV != "cpu", "version": vv, "t2s_weights_path": gpt, "vits_weights_path": vits,
        "bert_base_path": f"{P}/chinese-roberta-wwm-ext-large", "cnhuhbert_base_path": f"{P}/chinese-hubert-base"}}))
    def say(text, ref, rt, seed):
        a = []
        for sr, c in tts.run({"text": text, "text_lang": "en", "ref_audio_path": ref, "prompt_text": rt, "prompt_lang": "en", "top_k": 15,
            "top_p": 1, "temperature": 0.9, "text_split_method": "cut0", "batch_size": 1, "speed_factor": float(os.environ.get("SPEED", 1)), "seed": seed,
            "parallel_infer": False, "return_fragment": False}): a.append(c)
        a = np.concatenate(a).astype(np.float32)
        return (a / 32768 if np.abs(a).max() > 2 else a), sr
else:
    n = int(rest[0]) if rest else 9
    sys.path.append(V + "/models/vx_libs")
    from voxcpm import VoxCPM
    vox = VoxCPM.from_pretrained(V + "/models/voxcpm2", load_denoiser=False, optimize=False, device=DEV)
    def say(text, ref, rt, seed):
        torch.manual_seed(seed)
        a = vox.generate(text=text, prompt_wav_path=ref, prompt_text=rt, reference_wav_path=ref, cfg_value=float(os.environ.get("CFG", 2.0)), inference_timesteps=int(os.environ.get("STEPS", 16)))
        return np.asarray(a, dtype=np.float32), vox.tts_model.sample_rate

for key, text, moods in J:
    for m, i, seed in picks(moods, n):
        p, t = R[m][i]; f = f"{out}/{pony}/{key}@{tag}@{m.lower()}{i}_{seed}.wav"
        if os.path.exists(f): continue
        try: a, sr = say(text, p, t, seed)
        except Exception as e: print("ERR", key, repr(e)[:200], flush=True); continue
        sf.write(f, a, sr)
    print("LINE", pony, tag, key, flush=True)
print("DONE", pony, tag, flush=True)
