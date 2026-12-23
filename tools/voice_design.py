"""A voice made from a description, for a pony nobody has a model of (no real person).

    cd tools/voice; venv-sovits/bin/python <this file> <out dir> [tumble|braeburn|scootaloo]
Writes <out>/<pony>/design_<look>_<seed>.wav: the same sentence in each invented voice. For all but Tumble it
also takes the clearest one nearest the wanted pitch as the reference (refs.json, bank.txt), for voice_ready.py.
"""
import os, sys
import numpy as np, soundfile as sf, torch
torch.backends.cudnn.enabled = False
V = os.getcwd(); out = os.path.abspath(sys.argv[1]) + "/" + (sys.argv[2] if len(sys.argv) > 2 else "tumble"); PONY = os.path.basename(out); os.makedirs(out, exist_ok=True); sys.path.append(V + "/models/vx_libs")
from voxcpm import VoxCPM
vox = VoxCPM.from_pretrained(V + "/models/voxcpm2", load_denoiser=False, optimize=False, device="cuda")
LOOKS = {  # "teenage" and "cartoon" came out at 450 to 550 Hz, a chipmunk; these sit near 300
    "bright": "A young woman in her early twenties, bright and clear natural voice, smiling, friendly and eager, American accent, natural conversational pace",
    "warm": "A young woman with a light, clear, smooth voice, warm and enthusiastic, American accent, natural pace",
    "guide": "A cheerful young tour guide, female, clear bright voice, energetic and welcoming, American accent",
}
HZ = 300
if PONY == "braeburn":
    HZ = 150
    LOOKS = {
        "stallion": "A young man in his twenties, light friendly tenor voice, strong Southern country accent, cheerful, proud, energetic, a born showman",
        "ranch": "A cheerful young cowboy, bright clear male voice, warm Southern drawl, grinning, welcoming, lively pace",
    }
if PONY == "scootaloo":
    HZ = 290
    LOOKS = {
        "kid": "A tomboy girl of about ten, slightly raspy husky voice, eager, natural, American accent",
        "small": "A spunky young girl with a scratchy natural voice, hopeful, American accent, conversational pace",
    }
TEXT = "Oh, hi there! I know every single pony in this valley, and I can't wait to show you around. Come on, follow me!"
if PONY == "braeburn":
    TEXT = "Well, howdy there! Welcome to our little town. We've got apples, we've got a train, and we've got the best pie you ever did taste!"
if PONY == "scootaloo":
    TEXT = "Hey, wait up! I can keep up, I promise. I've got my scooter and everything. So, where are we going first?"
for k, d in LOOKS.items():
    for seed in (3, 17, 23, 31, 47, 59):
        torch.manual_seed(seed)
        a = vox.generate(text=f"({d}){TEXT}", cfg_value=2.0, inference_timesteps=16)
        sf.write(f"{out}/design_{k}_{seed}.wav", np.asarray(a, dtype=np.float32), vox.tts_model.sample_rate); print(k, seed, flush=True)

if PONY != "tumble":
    import glob, json
    import librosa
    sys.argv = [sys.argv[0], V]; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import voice_score as S
    got = []
    for f in sorted(glob.glob(f"{out}/design_*.wav")):
        y, sr = librosa.load(f, sr=16000)
        f0 = np.nanmedian(librosa.pyin(y, fmin=70, fmax=600, sr=sr)[0]); secs = len(y) / sr
        got.append((float(S.mos(S.load(f))) - 3.0 * abs(np.log2(f0 / HZ)) - 0.5 * max(0, secs - 9), f)); print(f"{os.path.basename(f)} {f0:.0f} Hz {secs:.1f} s {got[-1][0]:.2f}", flush=True)
    best = max(got)[1]; print("PICK", best)
    json.dump({m: [[best, TEXT]] for m in ("Neutral", "Happy")}, open(f"{out}/refs.json", "w")); open(f"{out}/bank.txt", "w").write(best + "\n")
