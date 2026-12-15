#!/usr/bin/env python3
"""Voice proof bake-off: generate, clean and check pony voice takes.

Runs the locally built vulkan-tts binaries (see docs/research/voice_bakeoff.md for the
install), writes raw candidates to tools/voice/out/<pony>/, then trims silence,
peak-normalises to -1 dBFS and saves 48 kHz mono 16-bit WAVs to
game/assets/audio/voice/proof/<pony>/<line>_<take>.wav. A faster-whisper transcript
check (CPU) ranks the candidates; the best N per line that pass are kept.

Usage (from the repo root, with the tools/voice/venv-data interpreter):
  tools/voice/venv-data/bin/python tools/voice_bakeoff.py maudpie
  tools/voice/venv-data/bin/python tools/voice_bakeoff.py derpy
  add --skip-gen to only re-run the clean/check/select step on existing raw takes
"""
from __future__ import annotations

import argparse
import json
import re
import shutil
import subprocess
from pathlib import Path

import numpy as np
import soundfile as sf

ROOT = Path(__file__).resolve().parents[1]
VOICE = ROOT / "tools" / "voice"
QWEN = VOICE / "src/vulkan-tts/qwen3_vulkan_tts/build/release/qwen3-tts"
MOSS = VOICE / "src/vulkan-tts/vulkan_tts/build/release/moss-tts"
PROOF = ROOT / "game/assets/audio/voice/proof"

# Candidate grid per pony: (emotion, energy) variants, each with a seed.
PONIES = {
    "maudpie": {
        "engine": "chollima2",
        "speaker": 15,  # Maud (0.10 h of show audio)
        "lines": [
            "I have lost Boulder.",
            "That's a rock. It's not Boulder.",
            "That one is igneous. Boulder is sedimentary.",
            "This is the happiest I have ever been.",
            "Boulder says thank you too.",
        ],
        # Neutral at low-to-mid energy is the flat Maud read; one Sad and one
        # low-energy Happy variant per line for range.
        "grid": [
            ("Neutral", 0.40, 11), ("Neutral", 0.40, 22), ("Neutral", 0.50, 33),
            ("Neutral", 0.50, 44), ("Neutral", 0.30, 55), ("Neutral", 0.60, 66),
            ("Sad", 0.35, 77), ("Happy", 0.35, 88),
            ("Neutral", 0.35, 99, "pause"), ("Neutral", 0.45, 111, "pause"),
        ],
        # "pause" candidates read these respellings: an ellipsis buys Maud's beat.
        "pause_text": [
            "I have lost... Boulder.",
            "That's a rock... It's not Boulder.",
            "That one is igneous... Boulder is sedimentary.",
            "This is the happiest... I have ever been.",
            "Boulder says... thank you too.",
        ],
    },
    "derpy": {
        "engine": "ponybook",
        "speaker": 56,  # Derpy (56 show utterances, Ponybook TTS)
        "lines": ["Oopsie!", "I'm okay!", "Special delivery!", "This one's for you!"],
        # MOSS emotion ids: 0 Neutral 1 Happy 6 Surprised. Fourth field: weight pack
        # (pb_base = plain Ponybook checkpoint exported to FP16; int8 and the
        # voice_patch LoRA merged at 1.0 both tested worse on intelligibility).
        "grid": [
            (1, 0.80, 11, "pb_base"), (1, 0.90, 22, "pb_base"), (1, 0.70, 33, "pb_base"),
            (6, 0.85, 44, "pb_base"), (0, 0.75, 55, "pb_base"), (1, 0.95, 66, "pb_base"),
            (1, 0.80, 77, "pb_base"), (1, 0.85, 88, "pb_base"),
        ],
        # Whisper hears Derpy's "Oopsie" as "Whoopsie" or "Oopsy": same word for this check.
        "aliases": {"whoopsie": "oopsie", "oopsy": "oopsie", "whoopsy": "oopsie"},
        # Lines the base grid fumbled get extra base-pack candidates, some respelled.
        "extra": {
            1: [(e, en, sd, "pb_base", t) for t in ("Oopsie!", "Oopsy!", "Oops-ee!")
                for e, en, sd in ((6, 0.85, 101), (1, 0.8, 102), (6, 0.75, 103), (1, 0.9, 104))],
            # "Speshul" at energy 0.75 was the only respelling that landed, so the
            # third block (which tried "Spe-shul") was swapped for more of it.
            3: [(e, en, sd, "pb_base", t) for t in ("Special delivery!",)
                for e, en, sd in ((1, 0.8, 201), (1, 0.9, 202), (6, 0.85, 203), (0, 0.75, 204),
                                  (1, 0.75, 205), (1, 0.85, 206))]
               + [(e, 0.75, sd, "pb_base", "Speshul delivery!")
                  for e, sd in ((0, 207), (1, 208), (0, 209), (1, 210), (0, 211), (1, 212))]
               + [(e, en, sd, "pb_base", "Speshul delivery!")
                  for e, en, sd in ((1, 0.8, 201), (1, 0.9, 202), (6, 0.85, 203), (0, 0.75, 204),
                                    (1, 0.75, 205), (1, 0.85, 206))],
        },
    },
    # Challenger for Derpy: IndexTTS-2 zero-shot clone of clean show clips (PPP
    # synthbot/pony-speech). Raw takes come from tools/voice_indextts.py (CPU);
    # this script only cleans and checks them. Fields: (speaker clip, emotion clip or
    # None, emo_alpha, seed). Clips live in tools/voice/refs/derpy/.
    "derpy_idx": {
        "engine": "indextts2",
        "lines": ["Oopsie!", "I'm okay!", "Special delivery!", "This one's for you!"],
        "spk": {"A": "25_1827_Happy_clean.wav",     # "I can't believe it worked..."
                "B": "26_505_Neutral_clean.wav"},   # "You okay Rainbow Dash? ..."
        "emo": {1: "26_523_Neutral_clean.wav",      # "Oops, my bad!"
                2: "26_516_Happy_clean.wav",        # "Nice work, Rainbow Dash!"
                3: "26_501_Happy+Shouting_clean.wav",  # "Yeah, Applejack! Whoo-hoo!"
                4: "25_1820_Happy_clean.wav"},      # "Like a million bits!"
        "grid": [
            ("A", "emo", 0.6, 1), ("A", "emo", 0.85, 2), ("A", None, 1.0, 3),
            ("B", "emo", 0.6, 4), ("B", "emo", 0.85, 5), ("B", None, 1.0, 6),
            ("A", "emo", 0.7, 7), ("B", "emo", 0.7, 8),
        ],
        "aliases": {"whoopsie": "oopsie", "oopsy": "oopsie", "whoopsy": "oopsie"},
    },
}
KEEP = 6
TAKES = "abcdefghijklmnopqrstuvwxyz"


def grid_for(cfg: dict, li: int) -> list:
    return cfg["grid"] + cfg.get("extra", {}).get(li, [])


def generate(pony: str, cfg: dict, raw: Path) -> None:
    raw.mkdir(parents=True, exist_ok=True)
    for li, text in enumerate(cfg["lines"], 1):
        for ti, (emo, energy, seed, *pack) in enumerate(grid_for(cfg, li)):
            out = raw / f"{li}_{TAKES[ti]}.wav"
            if out.exists():
                continue
            if cfg["engine"] == "indextts2":
                print("missing", out.name, "-- run tools/voice_indextts.py first")
                continue
            if cfg["engine"] == "chollima2":
                say = cfg["pause_text"][li - 1] if pack and pack[0] == "pause" else text
                cmd = [str(QWEN), "--assets", str(VOICE / "models/chollima2"), "--device", "gpu",
                       "--weights", "int8", "--speaker-id", str(cfg["speaker"]), "--emotion", emo,
                       "--energy", str(energy), "--seed", str(seed), "--text", say,
                       "--output", str(out)]
            else:
                # MOSS can run on past the line; cap frames (12.5 per second) near the line length.
                say = pack[1] if len(pack) > 1 else text
                frames = int(12.5 * (1.2 + 0.09 * len(text)))
                cmd = [str(MOSS), "--assets", str(VOICE / "models" / pack[0]), "--device", "gpu",
                       "--max-new-tokens", str(frames),
                       "--weights", "fp16", "--speaker-id", str(cfg["speaker"]),
                       "--style-emotion-id", str(emo), "--style-energy", str(energy),
                       "--audio-temperature", "0.8", "--audio-top-p", "0.92",
                       "--seed", str(seed), "--text", say, "--output", str(out)]
            r = subprocess.run(cmd, capture_output=True, text=True)
            if r.returncode != 0 or not out.exists():
                print("FAILED", out.name, r.stderr[-400:])
            else:
                print("gen", out.name, emo, energy, seed, flush=True)


def clean(src: Path, dst: Path) -> dict:
    audio, sr = sf.read(src, always_2d=True)
    audio = audio.mean(axis=1)
    raw_peak = float(np.abs(audio).max()) if audio.size else 0.0
    clipped = int((np.abs(audio) >= 0.999).sum())
    # Trim: 10 ms frames, threshold 40 dB below the loudest frame, keep 50 ms / 120 ms pads.
    hop = sr // 100
    frames = audio[: len(audio) // hop * hop].reshape(-1, hop)
    rms = np.sqrt((frames ** 2).mean(axis=1) + 1e-12)
    db = 20 * np.log10(rms / rms.max())
    voiced = np.where(db > -40)[0]
    start = max(0, voiced[0] * hop - int(0.05 * sr))
    end = min(len(audio), (voiced[-1] + 1) * hop + int(0.12 * sr))
    audio = audio[start:end]
    # 10 ms fades so the trim never clicks.
    fade = int(0.01 * sr)
    audio[:fade] *= np.linspace(0, 1, fade)
    audio[-fade:] *= np.linspace(1, 0, fade)
    audio = audio / np.abs(audio).max() * 10 ** (-1 / 20)
    dst.parent.mkdir(parents=True, exist_ok=True)
    sf.write(dst, audio, sr, subtype="PCM_16")
    return {"sr": sr, "dur": round(len(audio) / sr, 2), "raw_peak": round(raw_peak, 3),
            "clipped_samples": clipped}


def words(s: str) -> list[str]:
    return re.sub(r"[^a-z' ]", " ", s.lower().replace("-", " ")).split()


def wer(ref: str, hyp: str, aliases: dict | None = None) -> float:
    aliases = aliases or {}
    r, h = words(ref), [aliases.get(w, w) for w in words(hyp)]
    d = list(range(len(h) + 1))
    for i in range(1, len(r) + 1):
        prev, d[0] = d[0], i
        for j in range(1, len(h) + 1):
            cur = min(d[j] + 1, d[j - 1] + 1, prev + (r[i - 1] != h[j - 1]))
            prev, d[j] = d[j], cur
    return d[len(h)] / max(1, len(r))


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("pony", choices=sorted(PONIES))
    ap.add_argument("--skip-gen", action="store_true")
    args = ap.parse_args()
    cfg = PONIES[args.pony]
    raw = VOICE / "out" / args.pony
    if not args.skip_gen:
        generate(args.pony, cfg, raw)

    from faster_whisper import WhisperModel
    asr = WhisperModel("small.en", device="cpu", compute_type="int8",
                       download_root=str(VOICE / "models/whisper"))
    staged = VOICE / "out" / f"{args.pony}_clean"
    shutil.rmtree(staged, ignore_errors=True)
    report = []
    for li, text in enumerate(cfg["lines"], 1):
        cands = []
        for ti in range(len(grid_for(cfg, li))):
            src = raw / f"{li}_{TAKES[ti]}.wav"
            if not src.exists():
                continue
            info = clean(src, staged / src.name)
            segs, _ = asr.transcribe(str(staged / src.name), beam_size=5, language="en")
            hyp = " ".join(s.text.strip() for s in segs)
            emo, energy, seed, *pack = grid_for(cfg, li)[ti]
            if cfg["engine"] == "indextts2":  # (spk, emo ref, alpha, seed) -> report fields
                spk, emo_ref, alpha, seed = grid_for(cfg, li)[ti]
                pack = [f"idx-spk{spk}"]
                emo, energy = ("emoref" if emo_ref else "noemo"), alpha
            info.update(line=li, cand=TAKES[ti], emotion=emo, energy=energy, seed=seed,
                        pack=pack[0] if pack else "chollima2", said=pack[1] if len(pack) > 1 else "",
                        asr=hyp, wer=round(wer(text, hyp, cfg.get("aliases")), 2))
            cands.append(info)
        # Rank: transcript match first, then no clipping, then grid order.
        # Maud's ellipsis reads go first among equals: slow and paused is the brief.
        cands.sort(key=lambda c: (c["wer"] > 0.25, c["wer"], c["clipped_samples"] > 0,
                                  c["pack"] != "pause"))
        out_dir = PROOF / args.pony
        out_dir.mkdir(parents=True, exist_ok=True)
        for old in out_dir.glob(f"{li}_*.wav"):
            old.unlink()
        # Keep only takes whose transcript matches; if fewer than 3 pass, the best
        # failures fill in and are flagged so nobody mistakes them for clean reads.
        passing = [c for c in cands if c["wer"] <= 0.25]
        keep = passing[:KEEP] if len(passing) >= 3 else cands[:3]
        for c in keep:
            c["passed"] = c["wer"] <= 0.25
        for k, c in enumerate(keep):
            c["file"] = f"{li}_{TAKES[k]}.wav"
            shutil.copy(staged / f"{li}_{c['cand']}.wav", out_dir / c["file"])
        report += cands
    (VOICE / "out" / f"{args.pony}_report.json").write_text(json.dumps(report, indent=1))
    for c in report:
        c.setdefault("pack", "chollima2")
        print(f"L{c['line']} cand {c['cand']} -> {c.get('file', 'dropped'):10} {c['emotion']!s:8} "
              f"e{c['energy']} s{c['seed']} {c['pack']} dur {c['dur']:5.2f}s rawpeak {c['raw_peak']:.2f} "
              f"clip {c['clipped_samples']} wer {c['wer']:.2f} {c.get('said', '')!r} | {c['asr']}")


if __name__ == "__main__":
    main()
