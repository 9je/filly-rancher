#!/usr/bin/env python3
"""IndexTTS-2 zero-shot takes for the "derpy_idx" entry in tools/voice_bakeoff.py.

CPU on purpose (no ROCm fight); about half a minute per short line on this PC.
Run from the repo root:
  tools/voice/venv-index/bin/python tools/voice_indextts.py
then: tools/voice/venv-data/bin/python tools/voice_bakeoff.py derpy_idx --skip-gen
"""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from voice_bakeoff import PONIES, TAKES  # noqa: E402

VOICE = ROOT / "tools/voice"
sys.path.insert(0, str(VOICE / "src/index-tts"))
import torch  # noqa: E402
from indextts.infer_v2 import IndexTTS2  # noqa: E402

cfg = PONIES["derpy_idx"]
model_dir = VOICE / "models/indextts2"
tts = IndexTTS2(cfg_path=str(model_dir / "config.yaml"), model_dir=str(model_dir),
                use_fp16=False, device="cpu", use_cuda_kernel=False, use_qwen_emo=False)
refs = VOICE / "refs/derpy"
raw = VOICE / "out/derpy_idx"
raw.mkdir(parents=True, exist_ok=True)
for li, text in enumerate(cfg["lines"], 1):
    for ti, (spk, emo, alpha, seed) in enumerate(cfg["grid"]):
        out = raw / f"{li}_{TAKES[ti]}.wav"
        if out.exists():
            continue
        torch.manual_seed(seed)
        tmp = raw / "tmp22k.wav"
        tts.infer(spk_audio_prompt=str(refs / cfg["spk"][spk]), text=text, output_path=str(tmp),
                  emo_audio_prompt=str(refs / cfg["emo"][li]) if emo else None, emo_alpha=alpha,
                  do_sample=True, temperature=0.8, top_p=0.8, top_k=30)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(tmp), "-ac", "1",
                        "-ar", "48000", str(out)], check=True)
        print("gen", out.name, spk, emo, alpha, seed, flush=True)
