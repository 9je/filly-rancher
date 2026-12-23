"""Tumble's voice: an original one, made from a description (no pony, no real person).

    cd tools/voice; venv-sovits/bin/python <this file> <out dir>
Writes <out>/tumble/design_<look>_<seed>.wav: the same sentence in each invented voice, to choose from.
"""
import os, sys
import numpy as np, soundfile as sf, torch
torch.backends.cudnn.enabled = False
V = os.getcwd(); out = os.path.abspath(sys.argv[1]) + "/tumble"; os.makedirs(out, exist_ok=True); sys.path.append(V + "/models/vx_libs")
from voxcpm import VoxCPM
vox = VoxCPM.from_pretrained(V + "/models/voxcpm2", load_denoiser=False, optimize=False, device="cuda")
LOOKS = {  # "teenage" and "cartoon" came out at 450 to 550 Hz, a chipmunk; these sit near 300
    "bright": "A young woman in her early twenties, bright and clear natural voice, smiling, friendly and eager, American accent, natural conversational pace",
    "warm": "A young woman with a light, clear, smooth voice, warm and enthusiastic, American accent, natural pace",
    "guide": "A cheerful young tour guide, female, clear bright voice, energetic and welcoming, American accent",
}
TEXT = "Oh, hi there! I know every single pony in this valley, and I can't wait to show you around. Come on, follow me!"
for k, d in LOOKS.items():
    for seed in (3, 17, 23, 31, 47, 59):
        torch.manual_seed(seed)
        a = vox.generate(text=f"({d}){TEXT}", cfg_value=2.0, inference_timesteps=16)
        sf.write(f"{out}/design_{k}_{seed}.wav", np.asarray(a, dtype=np.float32), vox.tts_model.sample_rate); print(k, seed, flush=True)
