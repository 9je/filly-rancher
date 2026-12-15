# Cinema references (2026-12-15)

The owner asked for "pure cinema, peak pony" and asked me to research the references myself. Show stills and GIFs come from Derpibooru's screencap tag (safe only, edits excluded) via `tools/fetch_refs.py`. They land in `playtest/refs/<moment>/` (gitignored: study material, never shipped) with an `index.json` of source links. Contact sheets: `playtest/refs/sheet_<moment>.jpg`.

Moments fetched: derpy flying/face/smile/crash/muffin/mail, maud deadpan/boulder/with pinkie, rarity faint, applejack buck, pinkie pop, trixie stage, fluttershy shy, rainbow flying, twilight magic, octavia cello.

## Derpy, what the show does
- **Flight pose.** Body level, hind legs tucked up and back, forelegs reaching forward (one often pointing or waving), wings held high in a V with fast small beats, mane and tail streaming straight back. She bobs, not glides.
- **The bonk.** She flies into the bakery sign with eyes squeezed shut, the sign swings, she drops a little and carries on, unbothered. A held squash frame on impact.
- **Face.** Wall-eyed: pupils pointing apart (left eye up and out). A huge open smile with the tongue showing; eyes squeezed into happy arcs when she laughs. Ears perk with every emotion.
- **Hover/talk.** Wings up and spread, forehooves together at the chest or waving, little bounce.

What the game needs: a flight cycle (wing beat + body bob + legs tucked), a bonk reaction with squash, independent pupils (wall-eye) and happy-arc eyes, a big smile, ear perks.

## Maud, what the show does
- **Face is everything.** Heavy half-lidded eyes, flat brows, a tiny mouth. Emotion lives in 1 to 2 frame micro-changes: one slow blink, eyes sliding sideways, the smallest mouth curve. She almost never moves her head.
- **Body.** Upright and still, a slight forward lean; she turns her whole body slowly rather than her head.
- **Comedy.** The joke is the stillness: a held deadpan stare over a beat of silence while everything around her is loud. The rare "action Maud" (smashing rock) is fast and fierce, then instantly still again.

What the game needs: a lids-half-closed rest face, slow blink, eye slides, micro mouth shapes, long holds; cameras that hold on her face and let the silence play.

## Shot grammar to copy
- The show is pose-to-pose with holds: strong silhouettes, snappy moves between poses (2 to 4 frames), then a still hold. Avoid floaty smooth motion.
- Reaction close-ups (face fills the frame) after every gag; wide establishing shot at each new place; quick push-in on a realisation; a static held camera for deadpan.
- 3D anchors for camera movement: restrained, readable cutscenes in the style of modern cartoon action games (Ratchet & Clank: Rift Apart, It Takes Two): mostly locked-off or slow dolly shots, one bold move per scene, cuts on the music.

## Music
- **Recommendation: ACE-Step 1.5** (open source, MIT licence, runs locally on AMD Radeon via ROCm; instrumental mode). Generate short cues per encounter: an entrance sting, a chase loop, the payoff swell. Pick by ear, keep prompts and seeds in the repo so cues are reproducible.
  Sources: https://github.com/ace-step/ACE-Step-1.5 ; https://www.amd.com/en/blogs/2026/commercial-grade-ai-music-generation-on-amd-ryzen-ai-and-radeon-ace-step-1-5.html
- Not recommended: LeVo 2 (research-only licence), Stable Audio Open (revenue-capped community licence), MusicGen (weights licence to verify).
- Fallback: hand-picked CC0/CC-BY cues for stingers if generated cues don't land.

## Voices
See `docs/research/voices.md`. Owner (2026-12-15): voices must be AI powered and unique per pony.
