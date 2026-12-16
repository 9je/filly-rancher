# Scene audio: Derpy's opening and Maud's "Where Is Boulder"

Non voice sound for the two cinema proof scenes. This sheet lists every cue: its name, its file,
where it comes from, its licence, and the exact beat in the scene file it belongs to. The scene
files are not wired yet. The scene owners add the calls.

- Player: `game/encounters/scene_sound.gd` (`class_name SceneSound`). API at the end.
- Files: `game/assets/audio/scenes/derpy/`, `game/assets/audio/scenes/maud/`.
- Built by: `python3 tools/make_scene_sounds.py [--only name,name]`. Synthesis lives in
  `tools/scene_synth.py`. Recorded sources download to `tools/sound_cache/scenes/` (gitignored)
  and are fetched again if missing. WAV output is byte-identical from run to run. Ogg output
  differs only in Vorbis stream serials.
- After a rebuild, run `XDG_DATA_HOME=$PWD/scratchpad/xdg tools/bin/godot --headless --path game --import`.
  The five loop cues (homestead_day, wing_flaps, dazed_stars, river, breeze) have `loop=true` in
  their `.import`. SceneSound also forces a loop for any cue marked `loop` in its table, so a
  lost `.import` edit still loops.
- These files are not in `Sound.LIBRARY` or `tools/sound_manifest.txt`. That corpus is for the
  game's own world sounds, and its test only compares the manifest with the LIBRARY, so it does
  not see this folder.

## Timeline notes (read before wiring)

- `Cinematic.play` runs its letterbox bars for 1.0 s, then shot 1. All times below are seconds
  from the start of shot 1.
- Shot lengths, from the scene files as of 2026-12-15 evening. Derpy: 3.2, 2.4, 1.0, 2.6, 2.4,
  2.5, 3.6 (17.7 s). Maud: 6.4, 6.4, 2.2, 6.0, 2.2, 8.0, 4.2 (35.4 s). Both scenes were being
  edited while this was written: Maud's shots and rock drop were retimed mid-way, and the cues
  were rebuilt to match. If a `"time"` or `tween_interval` changes again, take the absolute times
  below as a guide. The beat anchors (the callbacks quoted) are what matter.
- The proof voice takes are loud: -13 to -16 LUFS integrated, -1 dBFS peak, on Master. Beds here
  are -27 LUFS (breeze -32). One shots sit at -16 to -24 LUFS momentary max. Music is -18 to
  -22 LUFS integrated, with an extra -3/-4 dB in the SceneSound table.
- The game's own ambience (Sound autoload beds) and score (Music autoload) keep playing under a
  cutscene. `homestead_day` duplicates the ranch's day beds. Either skip it while the world beds
  run, or quiet those first. `Music.play_context(&"")` fades the score to silence. Whether to call
  it is the scene owner's choice. I did not test it with these cues.

## Derpy's opening (game/encounters/scenes/derpy_opening.gd)

| t (s) | Beat in the scene file | Call | Cue file |
|---|---|---|---|
| before `cin.play` | after `var cin := Cinematic.shared(...)` | `var amb := SceneSound.bed(world, &"homestead_day", 0.0, 1.0)` | derpy/homestead_day.ogg |
| 0.0 | shot 1 `"call"` ("a speck of grey in the sky, coming in"), next to `derpy.glide(path, 7.2)` | `fx["flaps"] = SceneSound.bed(world, &"wing_flaps", -10.0, 0.5)`, then `SceneSound.fade(fx["flaps"], -4.0, 3.0)` so the flaps grow as she nears | derpy/wing_flaps.ogg |
| 0.0 | shot 1 `"call"` | `fx["music"] = SceneSound.music(world, &"derpy_theme")` | derpy/derpy_theme.ogg |
| 3.7 | shot 2 call: `derpy.speak("derpy_idx/3_a", "Special delivery!", cin)` | nothing new. Flaps and music carry on under the line | |
| 5.6 | shot 3 ("From the wall: she's coming straight at it"). This shot has no `"call"`, so add one | `SceneSound.play(world, &"whoosh_by")`. Its crest is 1.05 s in, 0.2 s before the bonk | derpy/whoosh_by.wav |
| 6.85 | shot 4 call, the impact callback (`face.look_weight = 0.0 ... derpy.stop() ... cin.kick(0.09); FlyingLetters.burst(...)`) | `SceneSound.play(world, &"bonk")`; `SceneSound.play(world, &"letters_burst")`; `SceneSound.play(world, &"letters_flutter")`; `SceneSound.stop(fx["flaps"], 0.0)`; `SceneSound.stop(fx["music"], 0.0)` | derpy/bonk.wav, derpy/letters_burst.wav, derpy/letters_flutter.ogg |
| 6.85 | same callback. The next tween is "Stuck to the wall, sliding a hand's width" (0.35 s) | `SceneSound.play(world, &"wall_slide")` | derpy/wall_slide.wav |
| 7.20 | shot 4: `tw.tween_callback(func() -> void: derpy.flight.land(0.25, false))` ("Peel off: wings fold, she tips back off the wall and drops, turning round") | `SceneSound.play(world, &"fall_whistle")`. Optionally also `SceneSound.play(world, &"spin_swish", -4.0)` for the half turn | derpy/fall_whistle.wav, derpy/spin_swish.wav |
| 7.70 | shot 4: "Bump: on her rump, a bounce, and still" callback (`derpy.clip(&"sit", 0.06) ... cin.kick(0.03)`) | `SceneSound.play(world, &"rump_thud")` | derpy/rump_thud.wav |
| 9.2 | shot 5 call: `fx["stars"] = _stars(world, derpy)` ("dazed, eyes every which way, little stars round her head") | `fx["stars_snd"] = SceneSound.bed(world, &"dazed_stars", 0.0, 0.3)` | derpy/dazed_stars.ogg |
| 10.2 | shot 5: `derpy.speak("derpy_idx/1_a", "Oopsie!", cin)` | optional `SceneSound.fade(fx["stars_snd"], -12.0, 0.2)` under the line | |
| 11.6 | shot 6 call, where `fx["stars"]` is freed and `derpy.clip(&"shake", 0.1)` runs ("She shakes it off") | `SceneSound.stop(fx["stars_snd"], 0.15)`; `SceneSound.play(world, &"head_shake")` | derpy/head_shake.wav |
| 12.15 | shot 6: `t2.tween_callback(... derpy.clip(&"idle", 0.15); derpy.express(&"grin", 0.08))`, just before "I'm okay!" (12.3) | `SceneSound.play(world, &"okay_sparkle")` | derpy/okay_sparkle.wav |
| 14.1 | shot 7 call ("Then she sees it: letters all over the farm"), with `derpy.express(&"gasp", 0.08)` | `SceneSound.music(world, &"derpy_tag")`. Its uh-oh notes fall at 0.15 and 0.55 s. Its bright pickup at 1.62 to 1.84 s lands on the shot's `express(&"grin")` at 1.6 s | derpy/derpy_tag.ogg |
| end | after `await cin.play(...)` | `SceneSound.stop(amb, 1.0)` | |

Music timing: `derpy_theme` is 140 BPM. Four bars end on beat 17 at 6.857 s, and the file is
silent from there. So the stop lands on the bonk even if `stop()` is never called. Calling
`stop(fx["music"], 0.0)` in the impact callback is a safety net. Bar 4's climbing run starts at
5.57 s, the cut to shot 3.

## Maud's "Where Is Boulder" (game/encounters/scenes/maud_boulder.gd)

The joke is the stillness, so the plan is mostly air: a low river and breeze, ridden down for the
face holds, a stone sound when a rock lands, and two tiny music stings.

| t (s) | Beat in the scene file | Call | Cue file |
|---|---|---|---|
| before `cin.play` | after `var cin := Cinematic.shared(...)` | `fx["river"] = SceneSound.bed(world, &"river", 0.0, 1.5)`; `fx["breeze"] = SceneSound.bed(world, &"breeze", 0.0, 2.0)` | maud/river.ogg, maud/breeze.ogg |
| 0.0 | shot 1 call ("The riverbank. A slow push in ... she turns her whole body to you"). The turn runs 2.6 to 5.2 s | `SceneSound.music(world, &"maud_open")`. It has low pizz notes at 0.4, 1.6 and 4.7 s, and one flat bassoon note at 2.7 s as the turn starts. Silent by about 6.0 s | maud/maud_open.ogg |
| 6.4 | shot 2 call ("Her face. A long hold. One slow blink. 'I have lost Boulder.' Then nothing.") | Near silence: `SceneSound.fade(fx["river"], -7.0, 1.2)`; `SceneSound.fade(fx["breeze"], -10.0, 1.2)` | |
| 13.3 / 13.5 | shot 3 call ("You set a rock down in front of her"): `drop.call(1.0, 1, 0.4)` at +0.5 s. In `drop`, the first `tw.tween_property(r, "global_position", rp, 0.2)` lands the rock 0.2 s later | In `drop`, after that first tween_property, add `tw.tween_callback(func() -> void: SceneSound.play(world, &"boulder_plonk" if size > 1.2 else &"rock_plonk"))`. The file already has the small second tap 0.12 s later, for the 3 cm bounce (0.06 + 0.06 s). Optionally lift the river for the insert: `SceneSound.fade(fx["river"], -3.0, 0.4)` in the shot 3 call | maud/rock_plonk.wav |
| 15.0 | shot 4 call ("Her face again, same frame ... The review") | `SceneSound.fade(fx["river"], -7.0, 0.8)` (back to the hold level) | |
| 21.5 / 21.7 | shot 5 call ("Later: a different rock goes down. Boulder."): `drop.call(1.3, 0, 1.1)`. The same `drop` callback plays `boulder_plonk` because size 1.3 > 1.2 | (as above), plus the optional river lift | maud/boulder_plonk.wav |
| 23.2 | shot 6 call ("She looks at Boulder. Nothing moves. Nothing.") | The quietest point: `SceneSound.fade(fx["river"], -10.0, 1.5)`; `SceneSound.fade(fx["breeze"], -14.0, 1.5)`. Nothing else until her line ends (it starts at about 28.1 s and runs 3.2 s) | |
| 31.2 | shot 7 (no `"call"`, so add one) ("The two of you and Boulder by the river, square to the line. Hold.") | `SceneSound.music(world, &"maud_end")`. One pizz D at 0.3 s, then a single glockenspiel third (D major) at 0.9 s, let ring. Also `SceneSound.fade(fx["river"], 0.0, 2.0)`; `SceneSound.fade(fx["breeze"], 0.0, 2.0)` | maud/maud_end.ogg |
| end | after `await cin.play(...)` | `SceneSound.stop(fx["river"], 1.5)`; `SceneSound.stop(fx["breeze"], 1.5)` | |

`fade()` targets are absolute dB. A cue's base level is its `db` in `SceneSound.CUES` (river and
the homestead bed 0, breeze -3), so 0.0 brings a bed back to normal.

## Files, sources, licences

Freesound sounds are CC0 1.0 (public domain dedication). I checked the licence on each sound's
page on 2026-12-15 (`creativecommons.org/publicdomain/zero/1.0/`). I used Freesound's HQ preview
(ogg, about 192 kb/s), which needs no account and carries the same CC0 licence. Attribution is
not required. Authors are listed as a courtesy. "Synth" means generated by this repo's code, with
no third-party material. Nothing comes from the BBC archive, which is licensed for personal,
educational and research use only.

| File | Len | Ch | Peak dBFS | Loudness | Made from | Licence |
|---|---|---|---|---|---|---|
| derpy/homestead_day.ogg | 34.0 s loop | 2 | -11.2 | I -27.0 | Freesound 562249 "Morning song birds" by HighPeakEmma (village centre on a Sunday morning, birds) + 440807 "Meadow.wav" by PuzzleAudio at -6 dB, lowpassed 6 kHz; highpass 120 Hz; crossfade loop | CC0 |
| derpy/wing_flaps.ogg | 4.5 s loop | 1 | -3.3 | M -25.4 | Freesound 71417 "wingflap_fast.wav" by philberts (a towel waved and sped up, per its author: not a real bird); 1.18x speed, highpass 450 Hz (4th order) | CC0 |
| derpy/whoosh_by.wav | 1.35 s | 1 | -4.6 | M -18.0 | Freesound 169867 "swoosh" by Halgrimm; 1.5x speed, highpass 300 Hz; padded so the crest is at 1.05 s | CC0 |
| derpy/bonk.wav | 0.90 s | 1 | -3.3 | M -16.0 | Freesound 882289 "Cartoon Bonk Head Hit" by Qvantor (a hollow wooden knock with a little boing, per its author) + 161122 "Cartoon Boing.wav" by reelworldstudio (jaw harp) at -9 dB; peak limited | CC0 |
| derpy/letters_burst.wav | 1.55 s | 1 | -4.4 | M -18.0 | Freesound 418634 "throwing a pile of paper series" by Mikes-MultiMedia (1.45 to 3.0 s) + a synth air puff | CC0 + synth |
| derpy/letters_flutter.ogg | 7.0 s | 1 | -3.3 | M -27.7 | Freesound 382654 "Paper Fluttering.wav" by bbrocer (first 7 s), highpass 400 Hz, decays over 3.5 s | CC0 |
| derpy/wall_slide.wav | 0.50 s | 1 | -3.3 | M -21.1 | Freesound 51047 "Window Opening Squeaks Slide.wav" by RutgerMuller (first 0.5 s, a squeak) | CC0 |
| derpy/fall_whistle.wav | 0.55 s | 1 | -18.1 | M -21.0 | Synth: descending slide whistle, 1900 to 520 Hz with breath and flutter (`scene_synth.slide_whistle`) | synth |
| derpy/spin_swish.wav | 0.49 s | 1 | -4.7 | M -22.0 | Freesound 683101 "quick woosh" by florianreichelt, twice, 0.22 s apart, the second 1.12x | CC0 |
| derpy/rump_thud.wav | 0.95 s | 1 | -5.2 | M -18.0 | Freesound 339114 "thud.wav" by xggw ("a little cartoon thud") + 383240 "Bounce" by Jofae at -7 dB | CC0 |
| derpy/dazed_stars.ogg | 1.8 s loop | 1 | -14.0 | M -24.0 | Synth: toy bird-whistle tweets in two 0.9 s cycles (the star ring in `_stars` turns once every 0.9 s), with a soft glock twinkle per cycle (`scene_synth.tweets`) | synth |
| derpy/head_shake.wav | 0.70 s | 1 | -11.9 | M -20.0 | Freesound 578405 "Cartoon Shake" by nomiqbomi (synth toms, per its author) | CC0 |
| derpy/okay_sparkle.wav | 1.30 s | 1 | -10.9 | M -20.0 | Synth rising glock arpeggio with shimmer (`scene_synth.sparkle`) + Freesound 511485 "cartoon_wink_magic_sparkle.wav" by MLaudio at -8 dB | synth + CC0 |
| derpy/derpy_theme.ogg | 7.11 s (stops at 6.857) | 1 | -3.0 | I -18.5 | Synth score: pizz bass (Karplus-Strong), xylophone and marimba (modal), shaker, woodblock; 140 BPM, F major; small synthetic room reverb (`scene_synth.derpy_theme`) | synth |
| derpy/derpy_tag.ogg | 3.4 s | 1 | -5.4 | I -19.0 | Synth: xylophone uh-oh, pizz plunk, glock pickup (`scene_synth.derpy_tag`) | synth |
| maud/river.ogg | 32.0 s loop | 2 | -10.6 | I -27.0 | Freesound 446019 "Gentle Stream Natural Stream Sound" by BurghRecords (6 to 40 s), band 90 Hz to 9 kHz | CC0 |
| maud/breeze.ogg | 40.0 s loop | 2 | -17.9 | I -32.0 | Synth: pink noise in a breathing 220 to 1400 Hz band plus airy top, gusts on whole-cycle LFOs (`scene_synth.breeze`). I tried and dropped Freesound 181252 "a gentle breeze, wind 3": it measured as low rumble (centroid 535 Hz, 84% under 250 Hz after filtering), which suggests mic wind | synth |
| maud/rock_plonk.wav | 0.54 s | 1 | -3.3 | M -22.1 | Freesound 325268 "Brick on soil.wav" by deleted_user_2104797 (the main hit, 1.08x) + a synth low modal "plonk" body at 240 Hz; a second tap at 0.12 s for the bounce | CC0 + synth |
| maud/boulder_plonk.wav | 0.65 s | 1 | -3.3 | M -19.8 | The same recipe, heavier: 0.86x, a stronger low body, louder | CC0 + synth |
| maud/maud_open.ogg | 6.2 s | 1 | -5.0 | I -22.0 | Synth: pizz D2, A1, D2 and one formant-filtered bassoon-ish D3 (`scene_synth.maud_open`) | synth |
| maud/maud_end.ogg | 3.6 s | 1 | -6.4 | I -22.8 | Synth: pizz D2, glockenspiel D5 + F#5 (`scene_synth.maud_end`) | synth |

"M" is the loudest 400 ms (EBU momentary, on the file padded with 1 s of silence, the same
measure `tools/fetch_sounds.sh` uses for its `mgain=` rows). "I" is integrated loudness. Peaks
are sample peaks. Transient cues go through a 2 ms look-ahead limiter with at most 6 dB of gain
reduction, held to -3.3 dBFS.

Freesound pages: `https://freesound.org/s/<id>/`.

No realistic horse vocals anywhere. The only animal recordings are songbirds in the beds. The
wing flaps are a towel, not a bird.

## Music: why it is synthesised and not ACE-Step

ACE-Step 1.5 (MIT) is still the research pick for music. I did not install it this round:

- Disk. Its Hugging Face repo (`ACE-Music/Ace-Step1.5`) is 10.1 GB: turbo DiT 4.79, 5 Hz LM
  1.7B 3.76, Qwen3-Embedding-0.6B 1.21, VAE 0.34. Every torch in `tools/voice/` is a CPU build,
  so the GPU path also needs a ROCm torch wheel of several GB. Both are over the 8 GB budget with
  17 GB free. A DiT-only, CPU-only install (about 6.3 GB of weights plus a CPU torch venv) would
  just fit, but would leave the disk near 10 GB free while other agents render.
- Timing. The Derpy cue has to stop on a frame (6.85 s). A generated clip cannot be aimed at that.
  It would need cutting, and I cannot listen to judge the cut.
- I cannot listen. A blind pick from generated takes is a coin toss. Composed cues are at least
  correct in time, key and density by construction.

The cues here are composed to the scene timings and rendered with simple physical-model
instruments. They will sound plainer than real players. Treat them as timing-correct temp music.
A/B them against no music at all. To replace them with ACE-Step later:

1. Free about 12 GB. Make `tools/music/`, add it to `.gitignore`, and make a venv there. Install a ROCm 6.4+
   torch build for gfx1201 (RX 9070 XT). Clone `https://github.com/ace-step/ACE-Step-1.5` into
   `tools/music/src` and download the checkpoints into `tools/music/models`.
2. Generate instrumental takes with these prompts:
   - Derpy: "bouncy whimsical cartoon underscore, pizzicato strings, xylophone, light woodblock,
     140 bpm, F major, playful, 2010s animated TV". Generate about 10 s, take the first 6.857 s,
     and cut dead at the bonk. Keep `derpy_tag` or generate a 3.4 s uh-oh sting.
   - Maud: "sparse dry deadpan comic underscore, solo bassoon and pizzicato double bass, long
     silences, D minor, slow". Keep the two-sting structure: `maud_open` for about 6 s and `maud_end`
     for about 4 s.
3. Save the takes over the same file names. Keep the prompts and seeds next to them. Re-import.

## Not verified (I cannot listen)

- None of these files has been heard. I checked each one only by its source's title and its
  author's description, duration, peak, momentary and integrated loudness, spectral centroid and
  band split, onset times, and loop seam continuity. Whether the bonk is funny, the flaps light
  and the river gentle is unconfirmed.
- I did not hear the preview-quality sources (lossy ogg, about 192 kb/s) for artefacts.
- `homestead_day` uses a recording of a real village centre on a Sunday morning. Its description
  mentions only birds, but a distant car or voice could be in it.
- `letters_flutter` is quiet by design (M -27.7). It may need +3 to +6 dB in the CUES table once
  heard over the bonk tail.
- The synth instruments (Karplus-Strong pizz, modal xylophone, marimba and glock, formant
  "bassoon") could sound thin or chiptune-like. They are not a substitute for the owner's ear.
- SceneSound was tested headless only, with Master muted by AudioSafety. The probe checked: the
  class parses and instantiates; all 21 cues load; loop flags match the table; players land on
  the Effects, Ambient and Music buses; one shots free themselves; `stop(p, 0.0)` and fade-out
  `stop()` free the player; unknown cues warn and return null. Levels inside a running scene
  against the voices were not checked.

## SceneSound API

`game/encounters/scene_sound.gd`, `class_name SceneSound`, all static:

- `play(parent, cue, volume_db := 0.0, pitch := 1.0) -> AudioStreamPlayer`: plays a one shot,
  which frees itself when it finishes.
- `bed(parent, cue, volume_db := 0.0, fade_in := 1.0) -> AudioStreamPlayer`: starts a loop with a
  fade in. Keep the player to fade or stop it.
- `music(parent, cue, volume_db := 0.0, fade_in := 0.0) -> AudioStreamPlayer`: plays a music cue
  once on the Music bus, and it frees itself at the end.
- `fade(player, to_db, seconds := 1.0)`: rides the volume to an absolute dB.
- `stop(player, seconds := 0.8)`: fades out, then frees. `0.0` cuts dead.
- `has(cue) -> bool`, `stream(cue) -> AudioStream`, `length(cue) -> float`.
- `CUES`: cue -> {path, bus, db, loop}. `volume_db` arguments add to the cue's `db`. Edit `db`
  here to rebalance a cue without touching the scene.

The players are plain AudioStreamPlayers, not positional. Each is parented to `parent` and
inherits its pause mode. The bus is Effects, Ambient or Music, falling back to Master if that bus
is missing. An unknown cue or missing file gives a warning and returns null, never a crash.
