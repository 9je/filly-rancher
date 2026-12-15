# Voice bake-off: Maud and Derpy proof takes (2026-12-15)

Follows the plan in `docs/research/voices.md`. Everything ran on this PC (RX 9070 XT, Pop!_OS), free and open tools only, no accounts, no sudo. **Nobody has listened to any of this.** Every judgement below comes from measurements: length, peaks, a Whisper transcript and a speaker-embedding similarity score.

## Result in one paragraph

**Maud** (5 lines x 6 takes): Chollima 2 on the GPU through vulkan-tts. All 30 takes transcribe word for word, and their timbre scores sit close to real Maud show clips. **Derpy** (4 lines x 5 to 6 takes, two pipelines): Derpy *can* be done on this PC. (a) **Ponybook TTS**, the only pony-native Derpy model, runs on the GPU after I exported it to vulkan-tts. It gets "I'm okay!" and "This one's for you!" right in 8 of 8 takes each and "Oopsie!" in 6 of 20, but stumbles on "Special": 0 of 14 takes with the real spelling came out right, and only the respelling "Speshul" worked (5 of 12). (b) **IndexTTS-2** cloned Derpy from clean show clips on the CPU. It transcribed correctly in 32 of 32 takes and scores slightly closer to real Derpy timbre. On paper, IndexTTS-2 is the stronger Derpy. Ponybook's acting comes from Derpy training data, though, so the ear test should decide. No designed-voice fallback was needed.

## Files

| Folder (`game/assets/audio/voice/proof/`) | Pony | Pipeline | Takes |
|---|---|---|---|
| `maudpie/` | Maud | Chollima 2 (vulkan-tts, GPU, int8 "Mixed-B") | `1_a`..`5_f`, 30 takes |
| `derpy/` | Derpy | Ponybook TTS (exported to vulkan-tts MOSS runtime, GPU, FP16) | 1: 6, 2: 6, 3: 5, 4: 6 (23 takes) |
| `derpy_idx/` | Derpy | IndexTTS-2 zero-shot clone (PyTorch CPU) | 4 x 6 = 24 takes |

All files are mono, 48 kHz, 16-bit PCM WAV. Silence is trimmed at 40 dB below the loudest 10 ms frame, with 50 ms of lead-in and 120 ms of tail kept and 10 ms fades. Each file is peak-normalised to -1 dBFS. The folders total about 13.5 MB. Line numbers follow the brief: Maud 1 "I have lost Boulder." to 5 "Boulder says thank you too."; Derpy 1 "Oopsie!", 2 "I'm okay!", 3 "Special delivery!", 4 "This one's for you!". Within a line, the letter is a rank and not the seed: `a` is the best by the check below.

A Godot instance was open on the project and created `.import` sidecars next to the WAVs while I worked. I did not touch them.

## How the takes were chosen (ear-free)

For each line, `tools/voice_bakeoff.py` generates 8 to 26 candidates and cleans them. It then transcribes each candidate with faster-whisper `small.en` (CPU, beam 5) and computes word error against the line. It keeps up to 6 candidates with WER <= 0.25, ranked by WER, then no clipping, then grid order. For Maud the ellipsis reads rank first among ties, because slow and paused is the brief. Whisper hears "Oopsie" as "Whoopsie" or "Oopsy" as often as "Oopsie", so those three count as one word. "Boulder" heard as "bolder" counts as a miss. A few good Maud takes may have been dropped for that, and nothing worse.

Raw candidates, cleaned candidates and per-candidate JSON reports (settings, transcript, WER, length, raw peak, clipped samples) are in `tools/voice/out/` (gitignored).

### Checks that passed
- **Words**: every kept take transcribes as the line. The only exceptions are Whisper's own punctuation and the "Oopsie" spellings.
- **Clipping**: 0 clipped samples in every raw take. Raw peaks run from 0.04 to 0.43, so the models never came near full scale.
- **Length**: right for the line in every take. Maud reads at 1.3 to 2.0 s for "I have lost Boulder." and 2.8 to 4.4 s for the igneous line. Her ellipsis takes (the `pause` reads) run 2.1 to 3.3 s on the short lines, which is the slow beat the brief asks for. Derpy runs 0.8 to 1.3 s for "Oopsie!" and 1.4 to 2.7 s for "Special delivery!".
- **Timbre proxy** (`tools/voice_setup/speaker_sim.py`): cosine similarity of CAM++ speaker embeddings against real show clips that were *not* used as cloning references. Clips come from PPP `synthbot/pony-speech`, clean only, at least 1 s long.

  | Takes | vs real Derpy | vs real Maud |
  |---|---|---|
  | (real Derpy clip vs other real Derpy clips) | 0.723 | |
  | (real Maud clip vs other real Maud clips) | | 0.785 |
  | `maudpie/` Chollima 2 | 0.385 | **0.744** (min 0.50, max 0.88) |
  | `derpy/` Ponybook | **0.623** (min 0.42, max 0.79) | 0.249 |
  | `derpy_idx/` IndexTTS-2 | **0.666** (min 0.52, max 0.80) | 0.248 |

  Read this as: Maud's takes sit almost as close to Maud as Maud's own clips do. Both Derpy pipelines are clearly Derpy-ish and clearly not Maud, with IndexTTS-2 a little closer. CAM++ is a Chinese-trained speaker model and very short clips score noisily. This is a proxy, not a verdict.

### What I can't tell you (unverified)
- Whether any take *sounds good*: the acting, the warmth, the comedic timing, whether Maud's flatness reads as Maud or as a robot.
- **Noise floor on quiet raw takes**: `maudpie/1_c` (raw peak 0.04), `derpy/1_d`, `derpy/2_c` and `derpy/4_e` (raw peaks 0.07 to 0.09) were boosted by 20 to 27 dB. Any hiss is now louder.
- `derpy/1_d` ("Oopsie!", 1.76 s) and `derpy/2_c` (1.92 s) are long for their words. They may carry a breath, a giggle or a stray syllable that Whisper ignored.
- Ponybook can tack extra words onto a line (one early test added "Oh!" after the line). The frame cap (see below) and the WER check should have removed those, but a soft non-word at the tail could slip through.
- IndexTTS-2 is Chinese-first and may carry slightly odd English prosody (the research doc flagged this).
- Ponybook's `voice_patch` LoRA was merged at full strength only (see below). Its intended per-speaker blend for Derpy is unknown.

## Pipelines and settings

### Maud: Chollima 2 via vulkan-tts (GPU)
- `qwen3-tts --assets tools/voice/models/chollima2 --device gpu --weights int8 --speaker-id 15 --emotion <E> --energy <x> --seed <n> --text "..."`
- Grid per line: Neutral at energy 0.3 / 0.4 / 0.5 / 0.6 over several seeds, plus Sad 0.35 and Happy 0.35, plus two **ellipsis reads** (Neutral 0.35 and 0.45) that use respelled text: "I have lost... Boulder.", "That's a rock... It's not Boulder.", "That one is igneous... Boulder is sedimentary.", "This is the happiest... I have ever been.", "Boulder says... thank you too."
- What got kept: almost all Neutral at 0.35 to 0.5, plus one Sad 0.35 (`2_f`). Sad and Happy mostly lost on transcript.
- Speed on the 9070 XT: about 1 to 2x realtime, roughly 1.4 s of generation per line plus 0.8 s of decode. That is far below the NVIDIA numbers but fine for this job.
- Maud has only 6 minutes of training audio, as the research warned. The timbre score says it held up anyway.

### Derpy (a): Ponybook TTS exported to vulkan-tts (GPU)
- Ponybook (`ifuckinglovemares/ponybook-tts`, tagged non-commercial, personal use) is a 58-speaker fine-tune of MOSS-TTS-PNY. Derpy is speaker 56, trained on only 56 utterances. It ships for an NVIDIA PyTorch server. I did not fight ROCm. Its checkpoint has the same tensor layout as the MOSS-TTS-PNY pack that vulkan-tts already runs, so I exported it with vulkan-tts's own `export_assets.py` (CPU torch, about 50 s) and relaxed the runtime's hard-coded 43-speaker check. It then ran on the GPU at about 1x realtime.
- `moss-tts --assets tools/voice/models/pb_base --device gpu --weights fp16 --speaker-id 56 --style-emotion-id <0 Neutral|1 Happy|6 Surprised> --style-energy <x> --audio-temperature 0.8 --audio-top-p 0.92 --max-new-tokens <12.5 * (1.2 + 0.09 * chars)> --seed <n> --text "..."`
- What moved the numbers:
  - **INT8 vs FP16**: with the INT8 pack only 1 of 12 "Oopsie" takes and 0 of 12 "Special delivery" takes passed. With the FP16 pack, lines 2 and 4 passed in 8 of 8 takes and Oopsie in 3 of 8 (6 of 20 with the extra candidates).
  - **voice_patch LoRA** merged at 1.0 (alpha/r = 2) was worse on lines 1 and 3 in the INT8 round. I deleted it and did not retest it in FP16.
  - **Lower temperature** (0.5 and 0.65) did not help.
  - **"Special delivery!"** came out as "Spill/Stealth/Swooze delivery" or worse in 14 of 14 takes with the real spelling. The respelling **"Speshul delivery!" at energy 0.75** passed in 5 of 12 takes, and every kept line-3 take uses it.
  - The **frame cap** stops MOSS running past the line (an early uncapped test appended an extra "Oh!").
- Takes that came out right (FP16): "Oopsie!" 6 of 20, "I'm okay!" 8 of 8, "Special delivery!" 5 of 26, "This one's for you!" 8 of 8. Up to 6 of the passing takes were kept per line.

### Derpy (b): IndexTTS-2 zero-shot clone (CPU)
- IndexTTS-2 (bilibili Model Use License) runs on PyTorch 2.8 CPU with Python 3.11. I chose CPU on purpose: no ROCm wheels, no risk, and about 43 s per short take on this 8-core CPU (RTF about 45). The whole batch of 32 took about 25 minutes.
- Speaker reference A: `25_1827_Happy_clean.wav` ("I can't believe it worked. These flameless fireworks look even better than flowers!", 5.2 s). Speaker reference B: `26_505_Neutral_clean.wav` ("You okay Rainbow Dash? Anything I can do to help?", 4.9 s).
- Emotion references per line, `emo_alpha` 0.6, 0.7 or 0.85, or none:
  - Oopsie: "Oops, my bad!"
  - I'm okay: "Nice work, Rainbow Dash!" (Happy)
  - Special delivery: "Yeah, Applejack! Whoo-hoo!" (Happy+Shouting)
  - This one's for you: "Like a million bits!" (Happy)
- Sampling: `do_sample=True, temperature 0.8, top_p 0.8, top_k 30`, `torch.manual_seed(seed)`. The 22.05 kHz output is resampled to 48 kHz with ffmpeg.
- The PPP mirror's indexed statistics showed no Derpy, but scanning every parquet shard's speaker column turned up **57 Derpy clips** (47 clean). I fetched only those rows' audio.

## What I installed (all under `tools/voice/`, gitignored, about 29 GB)
- `src/vulkan-tts` at `7916c49` with `tools/voice_setup/vulkan-tts-amd.patch`. The patch makes three changes:
  1. **AMD fix**: on RADV the Chollima code-predictor graph needs more than its 928-dispatch reusable command budget. The patch raises the global cap from 2048 to 8192 and triples the talker/code-predictor recording budgets. Without it, every GPU run dies with "Vulkan dispatch exceeds descriptor, push, or dispatch limits".
  2. The MOSS runtime accepts speaker tables of any size (58 for Ponybook).
  3. The dispatch-limit error now says which shader and which limit.
- Build tools without sudo: `glslang` (Khronos `main-tot` Linux release) and `ninja` (pip, in `venv-build`).
- Weights:
  - `models/chollima2`: int8 + vocoder + decoder, no FP16, 3.4 GB
  - `models/mossvk`: MOSS codec + vocoder only, 1.8 GB
  - `models/ponybook`: raw checkpoint, 6 GB
  - `models/pb_base`: the FP16 export, 6 GB
  - `models/indextts2`: GPT, s2mel, w2v-bert-2.0, MaskGCT semantic codec, CAM++, BigVGAN; 7.6 GB
  - `models/whisper`: small.en
- Venvs:
  - `venv-data`: faster-whisper, soundfile, pyarrow; `av<16`, because av 17 breaks faster-whisper 1.2.1
  - `venv-export`: CPU torch, used for the Ponybook export
  - `venv-index`: Python 3.11, CPU torch 2.8, IndexTTS-2 deps
- `refs/derpy` (57 clips) and `refs/maud` (60 clean clips): PPP show audio, local only.
- Not downloaded: Chollima 2 FP16 weights, the IndexTTS-2 Qwen emotion-text model and the full 15 GB PPP parquet set.
- Disk was already at 98% before I started. There are now about 13 GB free. Deleting `tools/voice/models/ponybook` (6 GB) is safe: the setup script re-downloads it.

## Re-run

From the repo root:

```sh
tools/voice_setup/setup.sh                                    # build + download everything (idempotent)
tools/voice/venv-data/bin/python tools/voice_bakeoff.py maudpie   # Chollima 2, GPU, about 2 min + Whisper
tools/voice/venv-data/bin/python tools/voice_bakeoff.py derpy     # Ponybook FP16, GPU, about 5 min + Whisper
tools/voice/venv-index/bin/python tools/voice_indextts.py         # IndexTTS-2, CPU, about 25 min
tools/voice/venv-data/bin/python tools/voice_bakeoff.py derpy_idx --skip-gen
tools/voice/venv-index/bin/python tools/voice_setup/speaker_sim.py # timbre proxy table
```

Raw takes are cached: delete `tools/voice/out/<pony>/` to regenerate. The grids, seeds and respellings live in `PONIES` at the top of `tools/voice_bakeoff.py`. Each pipeline prints `RADV is not a conformant Vulkan implementation` on start. That warning is harmless.

New committable files: `tools/voice_bakeoff.py`, `tools/voice_indextts.py`, `tools/voice_setup/` (setup.sh, the patch, export_ponybook.py, scan_ppp.py, extract_ppp.py, speaker_sim.py), this note, and the `tools/voice/` line in `.gitignore`.

## Next steps
1. Ear test: A/B `derpy/` against `derpy_idx/` per line, and pick the Maud takes. The ellipsis reads (`*_a`, and `*_b` on lines 1, 2, 4 and 5) are the slowest.
2. If IndexTTS-2 wins Derpy, try it on the GPU (ROCm PyTorch) before scaling up. On the CPU it is about 45x slower than realtime.
3. Credits line for anything shipped (see voices.md section 4). Ponybook and Chollima carry no clear weight licence, and Ponybook is tagged non-commercial.
