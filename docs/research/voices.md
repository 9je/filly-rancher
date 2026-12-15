# Pony voices: research, December 2026

Researched 2026-12-15. Nothing was installed and nothing was listened to. Every quality claim below comes from model cards, papers or the community, not from my own ears. The bake-off in section 5 is how we find out.

Problem statement (from the owner's verdict on the old edge-tts -> RVC Twilight line): RVC kept the flat TTS acting. Timbre was never the main problem. **The acting has to come from the source take.** So every pipeline below is judged first on where its acting comes from.

---

## 0. Ranked recommendation

| Rank | What | Use it for | Why | Runs on the RX 9070 XT? |
|---|---|---|---|---|
| **1** | **Chollima 2** (ZDisket; Qwen3-TTS-1.7B fine-tuned on Pony Preservation Project show audio, 33 MLP speakers, 11 emotions + continuous energy) run through **vulkan-tts** | The 17 roster ponies it covers: Twilight, Rainbow, Pinkie, Fluttershy, Rarity, Applejack, Trixie, Starlight, Sunset, Spitfire, Maud, Cheerilee, Apple Bloom, Scootaloo, Sweetie Belle, Shining Armor (+ Pinkamena as Pinkie with Sad/Whispering) | The model learned the acting from the show itself, so a "Whispering" Fluttershy or a "Shouting" Trixie is the show's delivery rather than a flat TTS take wearing a mask. Released 2026-12-09, the newest pony TTS there is. 2 to 3.5 GB VRAM, about 9 to 10x realtime on an NVIDIA card | **Probably yes, with no ROCm needed**: it is a C++ Vulkan 1.3 runtime and this PC already has RADV Vulkan 1.4 on the 9070 XT. The README names AMD but benchmarks only NVIDIA. **Not tested on AMD** |
| **2** | **IndexTTS-2 / 2.5** zero-shot cloning, fed **emotion-matched PPP reference clips** (timbre from a clean neutral clip of the pony, emotion from a second clip, a vector or a text description) | Derpy and the minor ponies who have a handful of clean show clips; also a challenger to #1 on the leads | Best open separation of timbre from emotion: timbre from one clip, emotion from another, `emo_alpha` sets how strong. The PPP dataset already labels every clip's style (Whispering, Smug, Happy, Sad...), so we can pick the acting we want | Plain PyTorch, so it should run on ROCm 7.x PyTorch with the optional CUDA kernels and DeepSpeed off. **No AMD report found; not verified** |
| **3** | **Qwen3-TTS VoiceDesign** (Apache-2.0; designs a voice from a text description) then anchor-and-clone | The player's original pony and the background ponies with no show audio (Octavia, Lyra, Bon Bon, Carrot Top, Minuette...) | Designed voices, not clones. Generate candidates, the owner picks one, then lock it as a 10 to 15 s anchor and drive every line from that anchor with #2's emotion control | **Yes, reported working** on an RX 9070 XT (gfx1201) with ROCm 7.14 PyTorch ([guide](https://github.com/jamiepine/voicebox/issues/918)) |
| 4 | **seed-vc** (or the existing PPP RVC models) as a timbre polish only | Fixing timbre drift on a take whose acting is already right | Never the source of the acting again. That was the old mistake | PyTorch; a ROCm ComfyUI node exists ([link](https://comfy.icu/node/ROCmSeedVoiceConversion)); not verified here |
| Paid, comparison only | **ElevenLabs v3** (audio tags, Voice Design) | Only if the owner chooses to pay | Strong expressive acting out of the box. Its terms require rights to any voice you clone, so it should only be used for **designed** voices (OC, background ponies), not to clone the cast | n/a (cloud) |

**One-line verdict:** Chollima 2 is the most promising thing that exists today for "peak pony": a pony-native, emotion-conditioned model that runs on this GPU without fighting ROCm. Back it with IndexTTS-2 for the gaps and Qwen3-TTS VoiceDesign for the OC and the voiceless background ponies. Then let the owner's ears decide (section 5).

---

## 1. State of pony voice work (December 2026)

### Pony Preservation Project (PPP)
- Fan project started on 4chan /mlp/ on 2019-04-05 to build TTS for the show's characters. It has since spread to datasets, speech, text and animation tools ([openvoice-tech wiki](https://openvoice-tech.net/wiki/Pony_Preservation_Project), page edited 2025-10-21).
- **Quick Start Guide** (live Google Doc, [link](https://docs.google.com/document/d/1PDkSrKKiHzzpUTKzBldZeKngvjeBUjyTtGCOv2GWwa0/edit)). It lists Hay Say (haysay.ai plus a local Docker app wrapping TalkNet, so-vits-svc, RVC and GPT-SoVITS), Controllable TalkNet, so-vits-svc 4.0 ("most stable"), RVC (no TTS of its own), GPT-SoVITS (about 4 GB VRAM) and, newest, **MOSS-TTS-1.7B-PNY**. It says 15.ai is inactive and its models were never published. Rules: if you use PPP models, code or data, follow their licences and **"include citations for them somewhere prominent"**.
- **Data.** The source of truth is still "Clipper's master file" (per-episode folders, mega.nz), and the guide gives no URL. The easy-to-get mirror is [`synthbot/pony-speech`](https://huggingface.co/datasets/synthbot/pony-speech): 64,783 clips, 15 GB parquet, 0.2 to 10.6 s each, with **speaker, style/emotion label (Neutral, Happy, Anxious, Whispering, Smug, Shouting... 100 combinations) and a noise label (clean / Noisy / Very Noisy)** and a transcript. It is tagged MIT. That tag is the uploader's label: it does not grant rights to show audio. The Hugging Face statistics only index about 35% of rows (seasons 1, 2, 6 and 7 plus three EQG films). Counts below are therefore lower bounds.
- **Models on Hugging Face:**
  - [`therealvul/RVCv2`](https://huggingface.co/therealvul/RVCv2) (updated 2025-02-10): Twilight, Fluttershy, Pinkie, Rainbow, Rarity, Applejack, Trixie, Spike, Scootaloo, Sweetie Belle, Apple Bloom, Celestia, Cheerilee, Coco Pommel, Kerfuffle, Spitfire, Zecora, Granny Smith, Mrs Cake, Chrysalis, Gilda, Flim, Flam, Daring Do, Tree Hugger, Autumn Blaze and more, plus singing models.
  - [`therealvul/so-vits-svc-4.0`](https://huggingface.co/therealvul/so-vits-svc-4.0) (2023): includes **Maud Pie (speaking)**, Trixie, Discord, Luna, Cozy Glow and others.
  - HazySkies: [SV4-M](https://huggingface.co/datasets/HazySkies/SV4-M) includes **Derpy Hooves** (so-vits 4.0, 2023); [RVC2-M](https://huggingface.co/datasets/HazySkies/RVC2-M) includes **Lightning Dust** and **Nurse Redheart** (2024).
  - therealvul `parler-tts-pony-mini` experiments (2024; text-described style). Small and early.
- **These are all voice conversion (timbre) models.** They inherit whatever acting the source take has. That is exactly the trap the first attempt fell into.

### The new generation: pony-native TTS with emotion control (2026)
All of these are by ZDisket, a long-time PPP developer (TensorVox, TensorflowTTS):
- [**MOSS-TTS-PNY**](https://huggingface.co/ZDisket/MOSS-TTS-PNY) (created 2026-06-15, "Gemini epoch 3 emotion/energy" checkpoint 2026-06-30). It is a fine-tune of OpenMOSS MOSS-TTS. It has 43 speakers (33 MLP + TF2), **12 emotion IDs** (Neutral, Happy, Sad, Angry, Annoyed, Fearful, Surprised, Calm, Disgusted, Whispering, Nonverbal, Shouting) and a continuous energy value, with 48 kHz output. The PyTorch runner is CUDA-oriented, and it also has a CPU ONNX vocoder path. A **live demo Space**: [ZDisket/moss-tts-pny](https://huggingface.co/spaces/ZDisket/moss-tts-pny) (ZeroGPU, RUNNING on 2026-12-15). No licence is stated. The card says: "You probably can't use this for commercial purposes without Hasbro's lawyers objecting."
- [**Ponybook TTS**](https://huggingface.co/ifuckinglovemares/ponybook-tts) (2026-08-24): a community fine-tune of MOSS-TTS-PNY with 58 voices. It **adds Derpy**, Smolder, Gallus, Silverstream, Ember, Gilda, AK Yearling and others, plus a LoRA "delivery/pronunciation" patch. It wants an NVIDIA card with 9 to 12 GB. Tagged non-commercial, personal use.
- [**Chollima 2**](https://huggingface.co/ZDisket/Chollima-2) (2026-12-09): Qwen3-TTS-12Hz-1.7B-Base fine-tuned on the same speakers (33 MLP + 10 TF2 + Announcer), with **11 emotions + energy** (`--speaker Twilight --emotion Happy --energy 0.85`) and a 48 kHz iSTFTNet3 vocoder. The runtime is [**vulkan-tts**](https://github.com/ZDisket/vulkan-tts) (MIT, C++20, Vulkan 1.3 + CPU SIMD, Linux and Windows, Chollima Studio GUI with multi-take and dialogue-script modes; updated 2026-12-14). No licence is stated for the weights.
- Per-speaker training data (from Chollima 2's `speaker_id_map_44.csv`, clean clips):

  | Pony | hours | Pony | hours |
  |---|---|---|---|
  | Twilight | 3.20 | Sunset Shimmer | 0.38 |
  | Applejack | 2.22 | Celestia | 0.47 |
  | Rarity | 1.76 | Discord | 0.40 |
  | Rainbow Dash | 1.60 | Luna | 0.15 |
  | Pinkie | 1.32 | Shining Armor | 0.10 |
  | Fluttershy | 1.30 | **Maud** | **0.10 (6 min)** |
  | Spike | 1.10 | Spitfire | 0.09 |
  | Apple Bloom | 0.93 | Cheerilee | 0.08 |
  | Starlight | 0.89 | Zecora | 0.11 |
  | **Trixie** | **0.59** | Scootaloo / Sweetie Belle | 0.55 each |

### 15.ai
- Free web TTS from 2020-03-02 that covered the Mane Six, Derpy and more. It went **offline in September 2022**, a shutdown tied to AI and copyright legal issues. Its sequel **15.dev launched 2025-05-18 and was closed indefinitely on 2026-05-28** (cost; the author moved to an artist marketplace). The models were never released. Source: [Wikipedia, 15.ai](https://en.wikipedia.org/wiki/15.ai). I did not find a primary announcement.
- History worth knowing: in January 2022 Voiceverse (an NFT company) passed 15.ai output off as its own, which cost Voiceverse a partnership with Troy Baker. It is the community's standing example of why to credit your sources.

---

## 2. Open expressive TTS and cloning models (December 2026)

General context: list articles from [Cekura, 2026-11-20](https://www.cekura.ai/blogs/open-source-tts) and [Local AI Audio, 2026-09-25](https://localaiaudio.com/blog/best-open-source-tts-models). AMD fact for this PC: an **RX 9070 XT (gfx1201, RDNA4, 16 GB)** with **ROCm 7.2.0 installed** at `/opt/rocm-7.2.0`, Vulkan via RADV, no system PyTorch. AMD's ROCm docs list gfx1201 and the RX 9070 family, and PyTorch's ROCm wheels include gfx1201 ([ROCm 7.11 notes](https://rocm.docs.amd.com/en/7.11.0-preview/about/release-notes.html)).

| Model (date) | Acting control | Cloning | Licence | AMD / this PC | Notes for us |
|---|---|---|---|---|---|
| **Chollima 2** (2026-12) | 11 emotion classes + energy, per speaker | Fixed 33 pony speakers (no zero-shot) | Runtime MIT; weights no licence stated | Vulkan: should run without ROCm (untested on AMD) | Top pick for covered ponies |
| **MOSS-TTS-PNY / Ponybook** (2026-06 / 08) | 12 emotions + energy | Fixed speakers (Ponybook has Derpy) | None stated / "non-commercial personal" | Legacy MOSS also runs in vulkan-tts (4 GB, about 4.6x RT on NVIDIA); Ponybook only via PyTorch | Ponybook is the only pony-native Derpy |
| **IndexTTS-2** (2025-09) / **2.5** (2026-08-10) ([repo](https://github.com/index-tts/index-tts), [2.5 report](https://arxiv.org/abs/2601.03888)) | Separate emotion reference clip, an 8-value emotion vector, or text description; `emo_alpha`; duration control | Zero-shot from a few seconds | bilibili Model Use License: free unless more than 100M MAU or more than RMB 1bn revenue; you carry personality-rights liability | PyTorch; ROCm likely but **unverified** | Best fit for "timbre from clip A, acting from clip B" |
| **Fish Audio S2-Pro** (2026-03) ([card](https://huggingface.co/fishaudio/s2-pro)) | Free-form inline tags: `[whisper in small voice]`, `[laughing]`, `[sigh]`, word-level | Zero-shot, 10 to 30 s reference | Fish Audio Research License (non-commercial free) | Officially supports ROCm on RDNA4 via Docker ([install](https://speech.fish.audio/install/)), but **needs 24 GB**, and this card has 16 GB | Most expressive open tag control; VRAM is the blocker |
| **Qwen3-TTS** (2026-01) ([repo](https://github.com/QwenLM/Qwen3-TTS)) | Natural-language instruct; **VoiceDesign** model builds a voice from a description | 3 s zero-shot (Base) | Apache-2.0 | **Reported working on an RX 9070 XT** | Best for the OC and designed background voices |
| **MOSS-TTS family** (2026-02) ([card](https://huggingface.co/OpenMOSS-Team/MOSS-TTS)) | Token-level duration; **MOSS-VoiceGenerator** designs voices from text | Zero-shot | Apache-2.0 | PyTorch, unverified | Alternative to Qwen3 VoiceDesign |
| **Step-Audio-EditX** (2025-11) ([repo](https://github.com/stepfun-ai/Step-Audio-EditX)) | *Edits* emotion and style of existing audio (Whisper, Exaggerated, Happy...), with paralinguistic tags | Zero-shot | Apache-2.0 code | CUDA only, 12 to 16 GB | Interesting for "make this take sadder", but not on AMD |
| **CosyVoice 3** (2025-12) | Instructions for emotion and speed | Zero-shot | Apache-2.0 | PyTorch, unverified | Solid, Chinese-first |
| **Orpheus** (2025) | Inline tags `<laugh>` `<sigh>` | Not built for zero-shot | Apache (Llama terms) | Heavy | 8 preset voices; not useful for ponies |
| **Dia2** (1B / 2B) | Speaker-tagged dialogue, nonverbals | Audio prefix | Apache-2.0 | Unverified | English dialogue; 2-minute cap |
| **Chatterbox** | "Exaggeration" knob, tags in Turbo | Zero-shot | MIT | n/a | **Retired research as of August 2026** ([README](https://github.com/resemble-ai/chatterbox)); outputs watermarked |
| F5-TTS, XTTS-v2, StyleTTS2, GPT-SoVITS, Kokoro | Copies the reference's acting / little control / presets | F5, XTTS, GPT-SoVITS zero-shot or fine-tune | F5 weights CC-BY-NC; XTTS non-commercial | Mostly PyTorch | Superseded for acting. GPT-SoVITS still works well with a *matching-emotion* reference clip, and the PPP guide supports it |
| **seed-vc** ([repo](https://github.com/Plachtaa/seed-vc)) | v2 can convert accent and emotion | Zero-shot VC, 1 to 30 s; fine-tune from 1 clip (100 steps, about 2 min on a T4) | Not stated on the README | PyTorch; ROCm node exists | Timbre polish only |

---

## 3. Recommended pipeline

### 3.1 Principle
Acting first, timbre second. Use a model that *generates* the acting with the character's voice (pony-native emotion model, or a cloner given an emotion-matched show clip). Use voice conversion only to fix timbre, never to supply the performance. For each line, generate **several takes (4 to 8 seeds)** and pick the best: cinema is take selection.

### 3.2 Per tier

**A. Leads with enough data** (Twilight, Rainbow, Pinkie, Fluttershy, Rarity, Applejack, Starlight, Trixie, Sunset, the Crusaders; Pinkamena = Pinkie with Sad/Whispering and low energy):
1. Chollima 2 with an emotion + energy per line (the line script carries `emotion` and `energy` fields), 6 takes.
2. If a line needs acting the 11 classes can't express (sarcasm, smug, giggly), use IndexTTS-2 with a PPP clip whose style label matches (PPP has "Smug", "Sarcastic", "Amused") as the emotion reference.
3. Pick the best take. Loudness-normalise and trim, export 48 kHz -> Ogg for Godot.

**B. Thin-data canon ponies** (Maud 6 min, Spitfire, Cheerilee, Shining Armor; Derpy; Lightning Dust, Redheart, Coco Pommel, Kerfuffle, Braeburn, Night Light, Soarin):
- Covered by Chollima (Maud, Spitfire, Cheerilee, Shining Armor): try Chollima first, but expect timbre drift on 5 to 6 minutes of data. Challenger: IndexTTS-2 with the cleanest 10 to 15 s of that pony's clips as the speaker prompt.
- **Derpy**: Ponybook TTS (the only pony-native Derpy; PyTorch, CUDA-first, ROCm effort unknown) vs IndexTTS-2 cloned from clean Derpy clips (from the PPP master file; Derpy is not in the indexed 35% of the Hugging Face mirror). HazySkies' Derpy so-vits model is the timbre-polish fallback.
- Ponies with existing PPP RVC/so-vits models but no TTS (Lightning Dust, Redheart, Coco Pommel, Kerfuffle): IndexTTS-2 from their clips. If similarity is weak, use a designed voice close to them, then RVC with their model.

**C. Background ponies with little or no show audio** (Lyra, Bon Bon, Octavia, Vinyl, Carrot Top, Berry Punch, Caramel, Cloudchaser, Flitter, Doctor Hooves, Aloe, Lotus, Minuette, Pokey Pierce, Milky Way, Marble Pie, Limestone Pie, Mane Allgood):
- In the indexed part of the PPP mirror: Lyra 2 clips, Bon Bon ("Sweetie Drops") 2, Cloudchaser 2, Flitter 4. Octavia, Vinyl, Carrot Top and most others: 0 found. That is not enough to clone, so **design** them:
  1. Write a one-line voice brief per pony from her canon look and personality (for example Octavia: "low, dry, posh contralto, unhurried, faintly unimpressed").
  2. Qwen3-TTS VoiceDesign (or MOSS-VoiceGenerator) makes 6 candidates each. Show the owner the candidates side by side (owner prefers seeing options over solo calls).
  3. The chosen 10 to 15 s becomes the pony's **anchor** file in the repo. All her lines are cloned from the anchor with IndexTTS-2 emotion control, which keeps her consistent forever.
  4. Where 1 to 4 real clips exist (Lyra, Bon Bon), seed-vc toward those clips can nudge the designed voice toward canon.
- Vinyl Scratch is close to silent in the show (I could not verify this; the wiki blocks fetches). A nonverbal voice (laughs, "Yeah!", headphone bass) may be more canon than a designed speaking voice. That is an owner call.

**D. The player's original pony (OC)**: designed, not cloned. Use Qwen3-TTS VoiceDesign from a brief that sits clear of every canon voice (different age, pitch and texture from Twilight, whom the OC replaces). Generate 6 to 10 candidates for the owner to pick, then anchor-and-clone as in C. Optional paid comparison: ElevenLabs Voice Design.

### 3.3 Distinctness check
Unique voices are the brief. After anchors exist, run a speaker-embedding similarity matrix (for example the ECAPA embeddings seed-vc already ships) over all anchors and flag any pair that is too close. The ear check is what decides, though.

---

## 4. Risks

### Legal and ethical (brief)
- **What we'd be doing**: synthesising the recognisable voices of real, living voice actors without their consent, for a free, non-commercial fan game. There is no licence from Hasbro or the actors. The PPP data and models carry community tags (MIT, "non-commercial"), but those tags do not grant rights to the show audio or the performers' voices.
- **Community norms** (PPP, 15.ai, ZDisket's cards): non-commercial only; credit the tools and data prominently; never present lines as the real cast; don't sell anything made with the voices. 15.ai was never sued that we know of, but it went offline in 2022 over copyright and legal issues. The Voiceverse incident is the community's example of uncredited use.
- **Takedown history**: Hasbro sent C&Ds to fan *games* over the IP itself: *My Little Pony Online* (December 2012, [Engadget](https://www.engadget.com/2012/12/10/my-little-pony-online-put-out-to-pasture/)) and *Fighting is Magic* (February 2013, [Kotaku](https://kotaku.com/hasbro-lawyers-stable-my-little-pony-fighting-is-magic-5982987)), which became *Them's Fightin' Herds*. I found no Hasbro takedown aimed at PPP or 15.ai pony voices. That is absence of evidence, not permission. Hasbro is currently sensitive about AI voices: the June 2026 Peppa Pig AI-voice-clause backlash ([Euronews](https://www.euronews.com/2026/06/26/peppa-pig-backlash-as-us-company-hasbro-requires-child-actors-to-sign-voices-over-to-ai)). Vancouver voice actors (the MLP cast's home base) have publicly objected to cloning without consent ([CTV](https://bc.ctvnews.ca/vancouver-voice-actors-concerned-about-ai-cloning-voices-without-consent-1.6432234)). US state laws on voice likeness now exist, such as Tennessee's ELVIS Act (2024).
- **Plain read**: the game already carries the canon-IP risk (owner's call, see `canon-mlp-stays`). Cloned cast voices raise its profile and add an actor-consent problem on top. Mitigations: keep it free; put an end-credits line ("Pony voices are AI, made with Pony Preservation Project data and tools; not the show's cast") and credit the model authors; never clone the cast on a paid cloud service (its terms forbid cloning without rights); keep the OC and the background ponies as designed voices, which carry no consent issue.

### Quality
- **Thin data**: Maud has 6 minutes, Spitfire and Cheerilee about 5. Expect timbre drift and less range. Derpy and the background ponies have no pony-native model on AMD.
- **Emotion class imbalance**: Chollima's class weights hit the 5.0 cap for Fearful, Disgusted, Whispering and Nonverbal, which means few training examples. **The Fluttershy whisper is the hardest test line.**
- **Show audio noise**: in the indexed PPP data, about 59% of clips are labelled Noisy or Very Noisy. Zero-shot cloners copy music and room tone from the reference, so use clean-labelled clips only.
- **Pronunciation**: "everypony", "Equestria", pony names. Respell in the script (Chollima and MOSS take plain text).
- **Consistency across lines**: lock the seed and the energy per pony, and use anchors.
- **Bus factor**: Chollima, MOSS-PNY and vulkan-tts are one developer's work, with no licence on the weights. Mirror the weights locally with hashes as soon as they are chosen. Hugging Face repos can vanish.
- **AMD**: Chollima on RADV is untested. IndexTTS-2, seed-vc and Ponybook on ROCm are unverified. Fish S2-Pro needs 24 GB.
- **Chinese-first models** (IndexTTS, CosyVoice) can carry a slight accent or odd English prosody. Listen for it.

---

## 5. Ear-test bake-off

### Test lines (identical for every pipeline)
1. **Derpy, cheerful**: "Mail's here! I only dropped it twice! ...Okay, three times. But it's here!"
2. **Maud, deadpan**: "This is my favourite rock. I am having the time of my life. This is my excited face."
3. **Trixie, theatrical, third person**: "Behold! The Great and Powerful Trixie has come to bless your humble little ranch with her presence!"
4. **Fluttershy, whisper**: "Shh... it's okay, little one. Nopony is going to hurt you. ...Um, if that's alright with you."

### Pipelines
| | Pipeline | Derpy | Maud | Trixie | Fluttershy |
|---|---|---|---|---|---|
| **P1** | Chollima 2 via vulkan-tts (emotion + energy) | Ponybook TTS (Derpy id, Happy) if it runs on ROCm; else mark "no entry" | Maud, Neutral, energy about 0.4 | Trixie, Happy/Shouting, energy about 0.95 | Fluttershy, Whispering, energy about 0.3 |
| **P2** | IndexTTS-2 (or 2.5): speaker prompt = cleanest neutral PPP clip; emotion = PPP clip with matching style label (Happy / Neutral / Smug or Shouting / Whispering), `emo_alpha` 0.6 to 0.9 | Derpy clips from the PPP master file | Maud clips | Trixie clips | Fluttershy "Whispering" clips |
| **P3** | Acted source + timbre: Qwen3-TTS (VoiceDesign/instruct: "flat monotone, slow, no inflection"; "bubbly, bright, breathless"; "grand stage announcer, self-adoring"; "soft trembling whisper") -> seed-vc fine-tuned 100 to 300 steps on that pony's clean clips | yes | yes | yes | yes |
| ref | Old pipeline (edge-tts -> RVC), 1 line, as the floor | | | | |

Optional free pre-listen with no install: the [MOSS-TTS-PNY Space](https://huggingface.co/spaces/ZDisket/moss-tts-pny) covers Maud, Trixie and Fluttershy with emotion IDs (it is MOSS-PNY, not Chollima). Anonymous ZeroGPU quota may be limited; don't make an account for it.

### Protocol
- 6 takes per line per pipeline. The *pipeline's* best take is picked by a fixed rule (first take whose Whisper transcript matches the line and has no clipping), not by taste. That way the owner hears comparable best-of-6.
- One artifact page: each line shows the takes as shuffled, unlabelled A/B/C/D players. The owner rates character likeness, acting and cleanliness, and picks a favourite. Reveal the labels afterwards. This matches the owner's "show options" preference and the video-review-artifact habit.
- Decision rule: for each pony tier, the pipeline that wins the most lines becomes the default. Then repeat for the OC with 6 to 10 VoiceDesign candidates.

### What to install (in a scratch folder outside the game, local PC only)
- P1: `git clone ZDisket/vulkan-tts`, plus `cmake ninja-build libvulkan-dev glslang-tools` (some may already be present), `hf download ZDisket/Chollima-2` (about 7.2 GB). For Derpy: Ponybook checkpoint (about 5.6 GB) + MOSS-PNY codec/vocoder + a PyTorch ROCm venv with `transformers==4.55.0`.
- P2/P3 shared venv: PyTorch ROCm wheels for ROCm 7.x (about 4 to 5 GB), `index-tts` (from the git repo, IndexTTS-2 checkpoint about 5 GB), `qwen-tts` (1.7B VoiceDesign + Base, about 4 GB each), `seed-vc`, `openai-whisper` or `faster-whisper` for the transcript check (CPU is fine).
- PPP data: `synthbot/pony-speech` parquet (15 GB; or stream only the needed speakers), plus Derpy clips from the master file.
- Disk total: about 50 GB.

### Expected time on this machine (estimates, not measured)
| Step | Estimate |
|---|---|
| P1 build + download + 24 takes (4 lines x 6) | 30 to 45 min (synthesis itself a minute or two if RADV is near the NVIDIA numbers; +30 to 60 min if the Ponybook/ROCm Derpy path is attempted) |
| ROCm PyTorch venv (shared by P2/P3) | 20 to 60 min, most of it download and wheel/gfx1201 troubleshooting |
| P2 IndexTTS-2 setup + clip selection + 24 takes | 45 to 75 min (generation roughly realtime or better on GPU) |
| P3 Qwen3-TTS + seed-vc fine-tunes (4 ponies x about 5 min) + 24 takes | 60 to 90 min |
| Whisper check, loudness, review page | 20 to 30 min |
| **Total** | **about 3.5 to 5 hours** of wall time, mostly downloads and setup. CPU fallbacks (Chollima CPU path is about 1x realtime; RAM is 31 GB) mean no step is blocked if ROCm misbehaves, only slower |

---

## Not verified
- How any of this *sounds*: nothing was listened to.
- Chollima 2 / vulkan-tts on AMD RADV (only NVIDIA benchmarks published).
- IndexTTS-2, seed-vc and Ponybook (transformers 4.55 pin, Triton paths) on ROCm with gfx1201.
- Whether the full (unindexed) `synthbot/pony-speech` contains Derpy, Octavia or Lyra beyond the indexed 35%.
- Weight licences for MOSS-TTS-PNY, Chollima and Chollima 2 (none stated).
- 15.dev closure date (from Wikipedia only); Vinyl Scratch's line count (fan wiki blocked).
- ElevenLabs current prices: sources disagree (Starter about $5 to 6/month, Creator $22/month, v3 about 1 credit per character); check [elevenlabs.io/pricing](https://elevenlabs.io/pricing) if the owner considers it.
