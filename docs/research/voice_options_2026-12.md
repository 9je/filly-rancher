# Voice options, December 2026: what can beat the "jank" takes

Written 2026-12-15. Web research only: nothing was installed, downloaded or run. It follows `voices.md` and `voice_bakeoff.md` in this folder. The owner heard Chollima 2 (Maud), Ponybook TTS (Derpy) and IndexTTS-2 zero-shot (Derpy) and said they were not good enough.

## The short answer

The takes the owner heard came from **zero-shot or multi-speaker models doing the acting themselves**, with only a few minutes of each pony behind them. More of the same won't fix that. IndexTTS-2.5, Fish S2 Pro and Chatterbox are better at reading, but they still guess at a cartoon voice from a few seconds of audio. Two things do fix it:

1. **The acting comes from a real performance.** That is either the show's own clip of that pony in that mood (used as the reference, or used as-is), or a human read.
2. **The timbre comes from a model trained on that one pony.** A per-character fine-tune, not a zero-shot guess.

## Ranked recommendation

| # | Option | Expected quality | Effort | Disk | Risk |
|---|---|---|---|---|---|
| 1 | **Per-character GPT-SoVITS fine-tune** (v2ProPlus, or V5 if it installs cleanly) on clean PPP clips. Each line uses a **show clip of that pony in the wanted emotion** as its reference. Make 6 to 10 takes, auto-filter, owner picks | Best realistic open option for leads with 10+ min of clean audio (Fluttershy, Twilight, Pinkie, Rainbow, Rarity, Applejack, Trixie, Spike). Close to the show on 1 to 8 word lines. Good for Maud. Weak for Derpy (too little data) | Medium: about a day to set up, then 30 to 90 min training per pony | About 4 to 6 GB for the tool and pretrained models, plus about 0.3 GB per pony | Medium: ROCm install friction (official `--device ROCM` flag, but no RX 9070 reports found); thin data for minor ponies |
| 2 | **Show-line reuse**: search the PPP transcripts for the exact line or a near one, and use the real clip (optionally trimmed or spliced) | Perfect: it *is* the show | Low: a text search over the transcripts | Only the clips used | Coverage: only common short lines ("Oopsie!", "Hi!", "Okay", gasps, laughs). Same fan-use caveat as everything else |
| 3 | **Performed read + RVC** (cheap fallback): a person (owner or friend) acts the line, and a per-pony RVC model supplies the timbre. Ready-made PPP RVC models exist for about 50 ponies | Acting as good as the reader. Timbre good when the reader's pitch and register are near the pony's; "voice changer" artifacts when a low voice is pushed up 12 semitones | Low: no training for ponies that already have models. RVC training about 1 h per new pony | About 1.5 GB for the tool and pretrained models, plus 50 to 150 MB per pony model | Low tech risk. Needs a willing performer and a quiet room. Kills the old failure (flat TTS acting) only if the read is good |
| 4 | **Newer zero-shot TTS** (IndexTTS-2.5, Fish S2 Pro, Chatterbox v3, Step Audio EditX) with emotion tags or vectors, as a source take for #3 or alone | A step up from IndexTTS-2 on reading, but the same family of sound the owner already rejected. Timbre stays approximate | Low to medium | 5 to 10 GB per model | High chance the ear verdict stays "jank" |
| 5 | **Hosted API** (ElevenLabs v3/v4, Fish Audio Drama 3) cloning from a show clip | Very good prosody and emotion. Timbre approximate on cartoon voices | Lowest | None | **Terms of service**: you must own or have permission for the voice. Cloning show voice actors breaks this and risks a ban. Option only, see section 6 |

**Top recommendation:** do #2 wherever a real clip exists, and #1 for every other line of the main cast. Use #3 for minor ponies with too little data (Derpy first), with the owner or a friend reading. Keep the ear test as the gate.

## 1. Open models, December 2026

| Model | Date | Cloning | Emotion control | Fine-tune on a few minutes? | AMD / ROCm | Licence | Size |
|---|---|---|---|---|---|---|---|
| **GPT-SoVITS** v2Pro / v2ProPlus / v4 / V5 | v2Pro 2025-06; V5 2026-10-05 (no release tag) | Zero-shot from 5 s; fine-tune from 1 min | Copies the reference clip's acting (good when the reference is the real pony in the right mood) | **Yes**, the main use case: SoVITS + GPT stages, a few minutes of data | Official `install.sh --device ROCM` | MIT | Small (hundreds of M params). Under 8 GB VRAM |
| **RVC** (WebUI / Applio) | Mature; Applio in maintenance mode | Voice conversion only, no TTS | None (keeps the source's acting) | **Yes**: 10 min recommended, 2 to 5 min workable | Official RVC README now points Linux AMD at the CPU set. Community ROCm builds exist. CPU inference is fine for short lines | MIT | about 55 MB per model plus index |
| **Seed-VC** V1/V2 | V2 2025; **repo archived 2025-11-21** | Zero-shot VC from one clip; V2 can also convert accent and emotion | `--convert-style` | Yes: 100 steps minimum, 1000 typical, from as little as one clip | Not stated | GPL-3.0 | 25M to 200M params |
| **IndexTTS-2.5** | 2026-08-10 | Zero-shot | 8-value emotion vector, text description, `emo_alpha`; timbre and emotion separate | No official recipe (12 community fine-tunes listed) | Not stated (NVIDIA only on the card) | bilibili Model Use License | 0.8B backbone, about 6 GB VRAM |
| **Fish Audio S2 Pro** | 2026-03-09 | Zero-shot, 10 to 30 s reference | Free-form inline tags (`[whisper]`, `[excited]`) | Not documented | A `compose.rocm.yml` exists in the repo | Fish Audio Research License (non-commercial) | 4B + 0.4B; `voices.md` noted about 24 GB needed |
| **Fish Audio Drama 3** | 2026-10-13 | Zero-shot | Inline tags, multi-turn direction | Not documented | Not stated | Fish Audio Community License | **35B MoE: too big for this PC** |
| **Chatterbox** v3 | 2026-06 (project marked retired research in Aug 2026) | Zero-shot, 5 s | Emotion exaggeration slider, paralinguistic tags (Turbo) | Not official | Not stated | MIT | 0.35 to 0.5B |
| **Step Audio EditX** | 2025-11, updated 2026-01 | Zero-shot | 14+ emotions, 30+ styles; edits an existing clip's emotion | Not documented | Not stated | Apache 2.0 | 3B, about 12 GB VRAM |
| Higgs Audio V3, Breeze TTS 2, Voxtral TTS | 2026 | Zero-shot | Tags or voice direction | Not documented | Not stated | Non-commercial weights | 3 to 4B, 12 to 16+ GB |
| F5-TTS, CosyVoice, XTTS-v2, StyleTTS2, Orpheus, Dia | 2024 to 2025 | Zero-shot (StyleTTS2 and F5 can fine-tune) | Weak or copy the reference | StyleTTS2 / F5 yes, but more data and effort than GPT-SoVITS | Plain PyTorch | Mixed, several non-commercial | Superseded for this job |
| Kokoro 82M | 2025-01 | **No cloning** (preset voices) | None | No | CPU ONNX | Apache 2.0 | under 2 GB |

Takeaway: for a canon cartoon voice, **fine-tuning on that character beats any zero-shot model**. GPT-SoVITS is the one tool that is built for "fine-tune on a few minutes, then copy the acting of a reference clip". It is MIT, light, and the PPP's own guide lists it. RVC is the standard for "keep this performance, change the voice".

## 2. The pony community today

- **Pony Preservation Project (PPP)**: a fan effort from /mlp/ since 2019. Its live hub is the Quick Start Guide Google Doc, which lists Hay Say, Controllable TalkNet, so-vits-svc 4.0, RVC, GPT-SoVITS, DeltaVox, RVC NG and, newest, **MOSS-TTS-1.7B-PNY**. 15.ai is still offline: its 2025 sequel 15.dev reportedly closed in 2026, and its models were never released.
- **The newest community TTS is what we already tried.** MOSS-TTS-PNY (ZDisket, 2026-06) and Ponybook TTS (a 58-voice fine-tune of it, including Derpy) are the "state of the art" pony TTS, with 12 emotions plus energy. Chollima 2 comes from the same developer. The owner heard these. There is no hidden better pony TTS.
- **Datasets**:
  - **Clipper's Master File**: the original cleaned, emotion-tagged show audio, split by episode. Linked from the PPP main doc (Mega); there is no stable public URL in the guide. **Derpy is only complete here.**
  - **Hugging Face mirror `synthbot/pony-speech`**: 64,783 clips, about 15 GB of Parquet, labelled MIT. Each clip has speaker, source episode, transcription, a **style** label (Neutral, Happy, Anxious, Annoyed, Smug, Sarcastic, Whispering, Shouting, Tired, combos like "Angry,Shouting"), and a **noise** label (blank = clean, "Noisy", "Very Noisy"). Clips average about 2.5 s.
  - **The whole mirror does not fit on disk (15 GB vs about 14 GB free).** Stream it (`datasets` streaming mode with a speaker filter) or fetch one Parquet shard at a time, keep only the wanted ponies, and delete each shard.
  - Rough data per pony (estimated from a partial index, clean clips only): Fluttershy, Twilight, Pinkie: hours. Trixie: about 10 to 20 min. Maud: about 6 min (bake-off figure). Derpy: a few minutes at most.
- **Ready-made models**:
  - [`therealvul/RVCv2`](https://huggingface.co/therealvul/RVCv2) (about 10 GB total; download single folders): Fluttershy, Twilight, Pinkie, Rainbow, Rarity, Applejack, Trixie, Spike and about 40 more.
  - [`hydrusbeta/hay_say_reuploaded_models`](https://huggingface.co/hydrusbeta/hay_say_reuploaded_models) `rvc/`: 49 ponies, **including Maud Pie**, plus Fluttershy, Rainbow, Spike, Celestia and Discord.
  - HazySkies [SV4-M](https://huggingface.co/datasets/HazySkies/SV4-M): **Derpy Hooves** (so-vits-svc 4.0, 2023). There is no public Derpy RVC model.
  - Hay Say wraps them all in one local Docker UI.

### Licensing and fan-use, plainly

- The characters and the show audio belong to Hasbro. The voices belong to real actors (Andrea Libman, Tabitha St. Germain, Ashleigh Ball and others). The "MIT" tag on the HF mirror covers the packaging, **not the rights to the audio**.
- PPP asks for prominent credit if you use their data, models or code.
- Ponybook and MOSS-PNY say non-commercial and personal use. MOSS-PNY's own card says commercial use would draw Hasbro's lawyers.
- Several US states now have voice-likeness laws (for example Tennessee's ELVIS Act, 2024). A free, non-commercial fan game that credits the actors and the show, and does not ship the trained voice models, is the low-risk shape. Selling the game, or shipping cloned-voice models, is not.
- Many MLP voice actors have spoken against AI clones of their voices. Expect some fan backlash whatever the pipeline. Crediting the PPP and the actors, and keeping it free, is the norm.

## 3. Recipe: the pipeline most likely to beat what was heard

### Main path: GPT-SoVITS per pony, with emotion-matched show references

1. **Install** (local PC, one venv): GPT-SoVITS from GitHub with `bash install.sh --device ROCM --source HF`, using the ROCm 7.x PyTorch wheels that the bake-off venv already proved on the RX 9070. Pretrained models (v2ProPlus: GPT, SoVITS, the speaker-verification model, Chinese BERT, HuBERT): about 3 to 5 GB.
   - If ROCm training fails, the fallback is to train on CPU. That is slow (hours per pony) but works for small data.
2. **Data per pony**: from PPP, take **clean clips only** (noise label blank). Include all style labels, because variety teaches the range. Aim for **10 to 30 min** for leads. 5 min is the floor and works, with more drift. Transcripts come with the dataset, so no ASR step is needed. Resample to 32 kHz mono and drop clips under 1 s.
   - Fluttershy, Twilight, Pinkie, Rainbow, Rarity, Applejack, Spike: plenty, so cap at about 30 min of the most varied clips.
   - Trixie, Maud: everything clean.
   - Derpy: everything, from the Master File. Expect it to be too little. Go to the fallback.
3. **Train**: SoVITS stage about 8 to 15 epochs, GPT stage about 10 to 20 epochs (project defaults). Rough time on the RX 9070: **30 to 90 min per pony** at 10 to 30 min of data (estimate from 4090-class reports, scaled for ROCm being slower; not measured). Output: about 0.2 to 0.3 GB per pony. Keep only the final weights.
4. **Reference bank**: for each pony, pick 2 to 4 clean show clips per mood we need (Whispering, Neutral deadpan, Happy, Shouting, Tired or Confused for "dazed"). Each is 3 to 10 s, with its transcript. Use the PPP style label to find them, then confirm by ear once. This is where the acting comes from: GPT-SoVITS strongly copies the reference's delivery. That was a weakness with a generic reference and is the strength here.
5. **Generate**: for each line, 6 to 10 takes across 2 references and 2 to 3 seeds. Temperature is around the default; raise it slightly for shouts.
6. **Filter** with the tools that already exist (`tools/voice_bakeoff.py`): Whisper word check plus CAM++ similarity to held-out show clips. Keep the top 3 and give them to the owner to pick.
7. **Optional polish**: if a take's acting is right but its timbre drifts, run it through the pony's RVC model at pitch shift 0. This is a polish only, never the source of the acting.

**Expected quality**: for leads, short lines should be hard to tell from the show on a laptop speaker, with the acting of the chosen show reference. Maud should be clearly better than Chollima 2 on timbre, because it is a dedicated model, but 6 min of data is thin. Weak spots: unusual words ("everypony", names), which need respelling; and lines whose mood has no good reference clip.

**Total cost** for 6 to 8 key ponies: about 1 day setup plus 1 evening of training plus listening. Disk peak: about 5 GB tools plus about 2 GB pony data plus about 2 GB weights, so it fits in 14 GB if the PPP data is streamed and not stored whole.

### Cheaper fallback: performed read + RVC (speech-to-speech)

1. A person reads each line with the acting wanted: whisper, deadpan, cheerful shout, dazed. A **higher, lighter voice** converts much better than a deep one. Get close to the pony's pitch, or record a speeded-up "cartoon" read. Use a quiet room and a USB mic, 3 to 5 takes per line.
2. Convert with the pony's existing RVC model (therealvul, Hay Say set): RMVPE pitch, index rate about 0.5 to 0.75, pitch shift as needed (+0 to +5 for a female reader, +10 to +12 for a male one).
3. For ponies without a model (Derpy, Octavia and others), **train RVC**: all clean PPP clips (2 to 10 min), about 200 to 300 epochs, about 30 to 60 min on GPU (estimate). On CPU it is much slower but workable overnight. Derpy can also use the HazySkies so-vits 4.0 model.
4. The same Whisper and similarity filter, then the owner picks.

This fixes the original Twilight failure (edge-tts acting was flat) **only because a human supplies the acting**. A TTS read into RVC brings back the same problem. If no human reader is available, the best TTS source is IndexTTS-2.5 with an emotion vector, or Fish S2 Pro with tags. Treat that as a weaker variant of this fallback.

## 4. Hosted APIs (option only)

| Service | Price | Fit for short emotive lines | Blocking issue |
|---|---|---|---|
| ElevenLabs v3 / v4 | $0.08 per 1,000 characters (Flash $0.04). A 30-character line is about $0.0024, so 10 takes x 1,000 lines is about $24. Instant cloning needs a paid plan | Excellent prosody, audio tags for whisper or shout | Terms require you own the voice or have permission. Professional cloning needs the speaker's own verification. Cloning show actors breaks the terms, and accounts have been suspended for it |
| Fish Audio API (Drama 3, S2 Pro) | Reportedly about $15 per million bytes (unverified, single source) | Strong tags and direction | Same consent terms. Non-commercial weights if self-hosted |

Honest read: hosted APIs are fine for **original (non-canon) voices** like the player OC, made by voice design. They are not a clean route for canon pony voices.

## 5. What to watch

- **ROCm on gfx1201**: AMD lists the RX 9070 as supported from ROCm 7.2.1 on Linux, but one report has RDNA4 training much slower than NVIDIA. Budget time for this. None of the voice repos mention RDNA4 by name.
- **Data hygiene matters more than the model**: drop "Noisy" and "Very Noisy" clips, clips with music or overlapping speakers, and clips with wrong transcripts. Bad clips are the usual cause of "jank" in fine-tunes.
- **Bus factor**: Seed-VC is archived, Applio is in maintenance, Chatterbox is retired. GPT-SoVITS and RVC are the long-lived, widely mirrored ones. Mirror the chosen weights locally with hashes.
- **The ear decides**: Whisper and CAM++ filter out broken takes. They do not judge the acting.

## Sources

- GPT-SoVITS repo (versions, ROCm install flag, 1-minute fine-tune, MIT): https://github.com/RVC-Boss/GPT-SoVITS
- GPT-SoVITS V5 write-up (2026-10-05, v5dev/v5turbo, similarity numbers): https://www.issoh.co.jp/md/tech/10320
- RVC WebUI README (10 min data, AMD on Linux): https://github.com/RVC-Project/Retrieval-based-Voice-Conversion-WebUI/blob/main/docs/en/README.en.md
- Applio (maintenance mode): https://github.com/IAHispano/Applio
- Seed-VC (V2, fine-tuning, archived 2025-11-21): https://github.com/Plachtaa/seed-vc
- IndexTTS-2.5 model card: https://huggingface.co/IndexTeam/IndexTTS-2.5 and report https://arxiv.org/abs/2601.03888
- IndexTTS-2.5 release news: https://comfyui-wiki.com/en/news/2026-08-10-indextts-2-5
- Fish Speech repo (S2 Pro, Drama 3, licences): https://github.com/fishaudio/fish-speech
- Drama 3 coverage: https://www.marktechpost.com/2026/10/14/fish-audio-drama-3-open-weight-tts-model/ and https://explainx.ai/blog/fish-audio-drama-3-open-weights-35b-a3b-word-level-editing-how-to-run-2026
- 2026 open TTS roundup (Speech Arena ranks, Chatterbox, Step Audio EditX, Higgs, Breeze, Voxtral): https://pinggy.io/blog/best_open_source_self_hosted_text_to_speech_models/
- Artificial Analysis open-weights leaderboard: https://artificialanalysis.ai/text-to-speech/leaderboard/open-weights
- PPP Quick Start Guide: https://docs.google.com/document/d/1PDkSrKKiHzzpUTKzBldZeKngvjeBUjyTtGCOv2GWwa0/edit
- PPP wiki page: https://openvoice-tech.net/wiki/Pony_Preservation_Project
- PPP HF dataset mirror: https://huggingface.co/datasets/synthbot/pony-speech
- MOSS-TTS-PNY: https://huggingface.co/ZDisket/MOSS-TTS-PNY
- Ponybook TTS: https://huggingface.co/ifuckinglovemares/ponybook-tts
- PPP RVC models: https://huggingface.co/therealvul/RVCv2
- Hay Say UI and models: https://github.com/hydrusbeta/hay_say_ui and https://huggingface.co/hydrusbeta/hay_say_reuploaded_models
- HazySkies so-vits (Derpy) and RVC sets: https://huggingface.co/datasets/HazySkies/SV4-M and https://huggingface.co/datasets/HazySkies/RVC2-M
- 15.ai status: https://www.wikiwand.com/en/articles/15_(programmer)
- ElevenLabs API pricing: https://elevenlabs.io/pricing/api
- ElevenLabs cloning restrictions: https://help.elevenlabs.io/hc/en-us/articles/13313778519057 and https://elevenlabs.io/terms
- ROCm 7.2.1 Linux release notes (RX 9070): https://www.amd.com/en/resources/support-articles/release-notes/RN-AMDGPU-LINUX-ROCM-7-2-1.html
