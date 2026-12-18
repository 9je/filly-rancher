# Cinema review, take 4 (owner, 2026-12-16 evening)
Picks from the decision page https://claude.ai/artifact/Xur5iwQ1pU4uCrGgCWKFZC. Owner's words verbatim; status per item.

| id | scene | owner's words | status |
|---|---|---|---|
| D1 | derpy | she is not flush to the floor as she falls she is misaligned and legs are floating | fixed d18: drop 0.58 and legs angled down, she lies flush with hooves on the ground |
| D2 | derpy | still stamp flickering | fixed d20: the letter texture is mipmapped and filtered; red-pixel count steady frame to frame |
| D3 | derpy | faces are kinda funny especially the open mouth expression | fixed d20: Oopsie is a goofy closed smile (dazed_goofy), the letter surprise a small 'oh' |
| D4 | derpy | right eye appears dark in some scenes | fixed derpy_v8: eyes keep 80% of the sun in the mane's shadow and are near-flat by N.L; both eyes gold |
| D5 | derpy | The stand up right from falling flickers kind of weirdly | fixed d19: two-stage get-up (chest onto forelegs, then hind end) over about 0.75 s, no overshoot |
| M1 | maud | There is a long pause between "this is not..." "boulder" | fixed m14: the line's trailing silence and the reveal push cut (shot 4 4.2->3.5 s, reveal 2.6->2.0, plonk at 0.35 s) |
| M2 | maud | Her eyes also look straight as she looks down at the rock | fixed m14: gaze sign was inverted (down is +y); her head bows to the rock during the line |
| F1 | fluttershy | Hair is clipping into floor peeking out of bush it looks bad | fixed f20: wider hedge, she hides 0.5 m down (not 0.75), so no tail in the grass |
| F2 | fluttershy | her eyelashes are weird | fixed f24: her lower lashes (the whisker look) are trimmed; uppers stay as corner flicks |
| F3 | fluttershy | hair moves a bit weird and clips | fixed f20: the duck takes 0.32 s, not 0.18, so her mane doesn't whip |
| F4 | fluttershy | her turn is unnatural | fixed f20: she walks one smooth curve round the hedge and eases her turn to you |
| F5 | fluttershy | player seems to be floating? | fixed: you stand on the ground a ray hits, not 5 cm over it |
| F6 | fluttershy | can be more epic too im not sure i love fluttershy very much | built f21: a flock bursts from the hedge as she ducks, bunnies pop up at her smile, butterflies follow her out |
| R1 | rainbow (REDO) | movement looks very bad and jank straight lines no flight like derpy | redone r8: one smooth curve (encounters/flight_path.gd), body along it, a real vertical loop upside down, flying pose (fly_pose.gd), braking flare into the hover |
| R2 | rainbow | this voice is the worst so far | retraining on all 81 min of her clean audio (was 32) |
| T1 | trixie | Horn fizzling out isnt as funny it can be more funny | fixed t8: swell, wobble, a sad spark drips off, silence, then it backfires: smoke, soot, a cough, smug again |
| T2 | trixie | maybe we can use a great and powerful trixie soundbite here for some audio | fixed t8: her show clips, 'the great and powerful Trixie!' (S1E6) and 'I hereby challenge you, Ponyvillians.' |
| O1 | octavia | scene doesnt make sense, shes looking at blank bars no notes | fixed o6: real notes (the opening chords of Smells Like Teen Spirit, title on the sheet: the owner's easter egg) |
| O2 | octavia | its not facing her its facing the camera feels unnatural | fixed o4: the stand faces her; the insert is over her shoulder |
| O3 | octavia | she doesnt have a cello | fixed o4: a cello stands at her shoulder |
| O4 | octavia | players might not know what a bow is | owner: players will know what a bow is; the bow-in-mane reveal is cut (it would solve the bow-trail quest) |

Voice picks: fs hi anxious_b; fs sorry neutral_b; fs bunnies happy_a; rd dare happy_a ("a little scuffed but this
tone is the best"); rd keepup neutral_b; rd awesome happy_a ("still a little artifacty, neutral a is decent").
Next: owner unsure; my call (DECISIONS.md): quick fixes, then Rainbow redo with real flight + retrained voice, then
the other fix lists.

## Take 5 notes (owner, verbatim)
| id | scene | note | status |
|---|---|---|---|
| T5F1 | fluttershy | bunnies look like shit | fixed: bunnies removed (fluttershy_v8) |
| T5F2 | fluttershy | butterflies clip thorugh her | fixed: orbit 1.15 m wide, 2.0 m up; v8 frames 500-627 clear of her |
| T5O1 | octavia | saying smells like teen spirit is too on the nose | fixed: title text removed, notes kept (octavia_v6) |
| T5O2 | octavia | the cello kinda floats | fixed: body lowered 13 cm on a 9 cm spike (octavia_v6) |
| T5O3 | octavia | ...help i dont love | fixed: no line; her eyes come to you and stay (octavia_v6) |
| T5D1 | derpy | its low res is that just preview? | fixed: finals now 1920x1080 crf 18 (derpy_v11) |
| T5D2 | derpy | still clipping on stamps | fixed: overlapping letters stack 2 cm apart; v11 frames 500-524 stamps steady |
| T5M1 | maud | shes clipping through a fucking fence | fixed: finals rendered at -60,20 where a fence crosses; now the stage spot (maud_v10) |
| T5M2 | maud | why does the rock fall from her direction like she put it down... it should be a glance at a random rock that was there before or something like a slow pan like thats a rock is taht boulder but no she says its just a rock | fixed: no dropped rock; slow pan face to a rock already there (maud_v10 shot 3) |
| T5M3 | maud | this is the happiest i ever been also doesnt really make sense... that should be when we give it to her | fixed: line cut; ends on a look and a blink (saved for the Boulder win) |
| T5T1 | trixie | redo: the flickering on her character looks terrible ytou clearly didnt vet this either | fixed: 13 Hz camera kick + elastic squash aliased, soot overlay lost depth test; smooth kick, damped 7% squash, soot in her materials (trixie_v7 flicker runs: only the intended poof/soot cuts) |
| T5R1 | rainbow | redo: why does the cloud move but not her | fixed: she rides the bump (rainbow_v8) |
| T5R2 | rainbow | her movment still a bit weird | worked: big loop against the sky, tracking camera clear of you, hover bob (rainbow_v8); owner to judge |
| T5R3 | rainbow | her lips not moving also weird | fixed (rainbow_v11): her pack's own mouth and lid shape keys kept via export_blend --face-map. Earlier: tried the DEF_Jaw bone; forced fully open it only drops her tongue below her chin, the muzzle skin is not weighted to it (take-6 test rdjaw2). Needs a mouth shape in the model. Eyes now shut asleep. |
| T5R4 | rainbow | feels off and could be better for such a hype character | worked: whooshes, wing flaps, bigger loop; owner to judge |
| T5V1 | rd voice | dare happy_a: these all sound bad this is the best but the pacing is bad | 3 faster takes (speed 1.08-1.15), ASR-exact, on take-6 page |
| T5V2 | rd voice | keepup happy_b: Still a bit artifacty | 3 lowest-hiss takes of 72, ASR-exact, on take-6 page |
| T5V3 | rd voice | awesome: a mix of neutral a and b emphasis on actually and awesome | spliced a/b mixes with gain on actually/awesome, plus 2 new takes, on take-6 page |


Take 6 review: https://claude.ai/artifact/TYsRdzME6m1teCEKVbTW3v (clips playtest/2026-12-16/take6/v).

## Take 6 notes (owner, verbatim, 2026-12-17)
| id | scene | note | status |
|---|---|---|---|
| T6F1 | fluttershy | redo: Feels short and weird she says um hi in the bush now it feels like it's missing more | redone: birds guard the hedge, "sorry", bunnies offer, birds stare (fluttershy_v9) |
| T6O1 | octavia | Pupils are spread out early so it looks weird it locks in at the end | fixed: gaze target the whole scene, music then you (octavia_v8) |
| T6O2 | octavia | the blinking looks bad | new arc blink, coat-color lid (octavia_v8); owner to judge |
| T6O3 | octavia | silent help doesn't tell the player to find the bow | fixed: "Would you be a dear and find it?" (octavia_v8) |
| T6D1 | derpy | 2 layers of music but otherwise I think this is solid now | fixed: scene music hushes the ranch score (scene_sound.gd; derpy_v12) |
| T6M1 | maud | The dock is sitting in-between them looks weird it should pan off to the side slow then back to her | fixed: rock off to her side, slow pan there and back; you hidden in the pan (maud_v11) |
| T6T1 | trixie | She remains darker after the fail yet is talking in confidence ... making her darker just looks bad instead of reading as a blowup | fixed: no soot; bigger burst, horn smoke wisp (trixie_v9) |
| T6R1 | rainbow | Eyes while sleeping are fucked you can see pupils or reflection whatever | fixed: eye-shine meshes hidden asleep; real lids (rainbow_v11) |
| T6R2 | rainbow | wings are stagnant so flying looks weird | fixed: spread-wing mesh exported (--unhide Base_Wings) and shown in flight (rainbow_v11) |
| T6R3 | rainbow | the flap noise is loud despite no flaps | fixed: quiet flap bed, stops when she leaves (rainbow_v11) |
| T6V1 | rd voice | dare: pick 12. Should be emphasis on you and me maybe this is good but missing tone | installed dare_12 as rainbowdash/1; emphasis not added (no word-timing tool) |
| T6V2 | rd voice | keepup: pick 06 | installed keepup_06 as rainbowdash/keepup.wav |
| T6V3 | rd voice | awesome: pick 03. Weird sound at start otherwise perfect | installed awesome2_03 with the breath trimmed as rainbowdash/awesome.wav |

Take 7 review: https://claude.ai/artifact/SgYqNstxtBBo5uBD8QJn24 (clips playtest/2026-12-16/take7/v). All clips now end on the last cutscene frame (the +8 tail showed gameplay).

## Take 7 notes (owner, verbatim, 2026-12-17)
| id | scene | note | status |
|---|---|---|---|
| T7F1 | fluttershy | Birds look bad | OPEN |
| T7F2 | fluttershy | her tail clips into bush | OPEN |
| T7F3 | fluttershy | butterfly's clip though players head | OPEN |
| T7O | octavia | keep | kept (octavia_v8) |
| T7D1 | derpy | Stars around head could be better | OPEN |
| T7M1 | maud | It pans past other identical rocks to see that one so it still reads weird | OPEN |
| T7T1 | trixie | The horn staying smoking while she brags doesn't read good it looks like buggy second cloud | OPEN |
| T7R1 | rainbow | Her eyes are fucked still when closed pupils on head or some shit | OPEN |
| T7P1 | pinkie | Too close to mailbox so it clips | OPEN |
| T7A1 | applejack | Clips into tree | OPEN |
| T7A2 | applejack | I want a "you can't eat all those fucking apples" reference and maybe soundbite from apples.mov | OPEN |
| T7Y1 | rarity | Looks really unnatural in bed with clipping | OPEN |
| T7Y2 | rarity | Could be funnier | OPEN |

### Take 8 plan (handoff for a fresh session; token-lean loop)
Loop: fix all, ONE batch of stage takes, measure (clearances/flicker), view only 2-4 frames per note, finals only for noted scenes, one page.
- T7F1 birds: primitive birds read cheap. Either drop the guard birds for a better-made critter, or rebuild critters.gd birds (bigger head, eyes, outline). Decide by one close-up still.
- T7F2 tail into hedge: her walk path round the hedge (fluttershy_hi.gd, `behind`/`round`) needs ~0.4 m more clearance; measure tail tip vs hedge clumps.
- T7F3 butterflies through your head: orbit_butterflies around her only, height 2.0 radius 1.15 passes your head once she stands by you; shrink radius or stop orbit when she reaches `front`.
- T7D1 Derpy stars: dazed_stars visuals in derpy_opening.gd (~line 157) to real 5-point toon stars on a tilted ring with a twinkle.
- T7M1 Maud: OWNER IDEA (2026-12-17, supersedes the old fix): pan to a literal huge BOULDER (taller than her, one of a kind, nothing like the scattered pebbles), held a beat as if "is that Boulder?", then back to her deadpan: "That's a rock. It's not Boulder." The joke, as in the show: her Boulder is a small pocket rock, not a boulder. Clear the scattered rocks from the pan's view so only the giant one reads.
- T7T1 Trixie: remove the horn smoke wisp (trixie_hi.gd shots[3]).
- T7R1 Rainbow asleep: still something on her closed eyes ("pupils on head"). Look at rainbow_v11 frames ~321-400 close; likely Base_Iris surfaces under other material names or a highlight mesh; list every eye-area material and hide while asleep.
- T7P1 Pinkie: mailbox at st.at - to_you*1.3 still clips her; move to 2.0 m and re-aim the side camera.
- T7A1 Applejack into tree: the near tree at at - to_you*1.05; move ~0.5 m further or turn her so the buck reaches the trunk without overlap.
- T7A2 Applejack APPLE.MOV nod: "You can't eat all those apples" line (owner wants the uncensored wording referenced) and an APPLE.MOV soundbite; owner allows fan audio (private use). yt-dlp is at ~/.local/bin/yt-dlp; find the clip, cut 1-3 s.
- T7Y1/Y2 Rarity: the 84-degree tip onto the couch clips and looks stiff. Restage the faint (hoof to brow, swoon back) and make it funnier, e.g. she checks the couch is behind her before fainting, or misses it.

---

## Take 8 notes (owner, 2026-12-17) and the take-9 plan

Page: https://claude.ai/artifact/BSVbSpS5ewLDSqqe3gGTfP (finals in playtest/2026-12-16/take8/v). Commit b8e611d.

| id | scene | verdict | owner note (short) | take-9 plan |
|---|---|---|---|---|
| T8F1 | Fluttershy | fix | tail still clips the bush while she stands in front of it | measure tail bones vs hedge (PATH_HEDGE on DEF_Tail* only), move her off the hedge or swing the tail |
| T8F2 | Fluttershy | idea | "doesn't feel special for my favorite"; the bunnies line goes nowhere | second cutscene: at the ranch she brings her bunnies to meet you (pays off the line). Make her first scene sing too |
| T8D1 | Derpy | keep | needs pizzazz; the town square floor at the end looks bad | map pass: the square's ground texture/material (not a cutscene fix) |
| T8M1 | Maud | fix | opening camera gets stuck behind the boulder; boulder looks (bad) | path check: camera from-points vs boulder; boulder model needs a better look (reference rocks) |
| T8T1 | Trixie | fix | the second plume cloud still looks bad; horn smoke cut out of frame, wider might read; "I love Trixie, make it shine" | rebuild the cough plume; widen that shot to show horn smoke; extra polish beat |
| T8R1 | Rainbow | keep | asleep, her legs have no cel shading: one mush | check toon outline/shading on legs at rest (normals or outline cull); fix if it looks good |
| T8P1 | Pinkie | fix | feels weird with no voice | voice takes for her lines (pinkie proof wavs) |
| T8A1 | Applejack | redo | APPLE.MOV belongs in a second cutscene; the hurt-leg beat doesn't read, tear is badly animated, "dumb" | redo the first scene without the hurt leg/tear; APPLE.MOV becomes its own later scene |
| T8Y1 | Rarity | fix | the flying-away bolts can't be read and clip; too small a detail | make the gust beat readable (bigger, closer insert) or cut it |
| T8Y2 | Rarity | fix | lying flat is right, but her head clips through the sofa back wall: "god awful" | fixed in take 9 prep: back rail removed (see below) |

Second-cutscene slot: Fluttershy's bunnies, Applejack's APPLE.MOV and the Maud/Pinkie seagulls bit (PLAN.md) all want a "later visit" scene type. Build that slot once, then the three scenes.

## Take 9 (2026-12-18, branch fb-take9): status of the take-8 notes
| id | scene | status |
|---|---|---|
| T8T1 | Trixie | rebuilt: every smoke is now an opaque outlined toon puff that billows and shrinks away (critters.gd `smoke`, no alpha). The horn insert is wider (4.3 m, 34 deg, aimed above the horn) so the backfire cloud is whole and your head is out of it. The cough is two small light puffs out of her mouth (muzzle measured off her head bone). The backfire cloud is gone before the cut (no leftover cloud over her horn in the next shot). Polish: on the closing rear her horn finally works, two bursts of gold and blue star sparks (critters.gd `sparks`); the two-shot looks higher so the rear stays in frame |
| T8F1 | Fluttershy | fixed: PATH_HEDGE now measures walk and standing, tail and wing apart. Hedge 0.72 deep (was 1.25) and 0.2 m nearer her mark, she stands at 2.25 m; the tail bone stays 0.10 m off the hedge's lower bulge (in-game frames: tail hangs in front of it, not in it; borderline at the tip). Walk round starts further back (wing was 0.3 m into the hedge top) |
| T8A1 | Applejack | redone: bucking (the bucket now shows its heap of apples; it was a capped cylinder that hid them), the last apple lands on the pile, a smug nod, then "Howdy! Ah'm Applejack. Best apples in all of Equestria, right here." (caption; her only proof take is the APPLE.MOV line). No hurt leg, tear or APPLE.MOV; applemov_cant and applejack/applemov kept for the later-visit scene |
| T8Y1 | Rarity | the gust has its own insert on the cart: bigger bolts (0.12 x 0.72) lift off one by one and sail up and away through the air (no ground to clip) |
| T8Y2 | Rarity | confirmed: lying, her head rests on the bolster, no back rail to go through (t9b frames) |
| T8M1 | Maud | fixed: boulder spot kept 1.9 m off the opening sight lines and 6 m from the pan camera; the boulder is a round layered toon rock (wide base, sunk off-center top stone, flank lump, pebbles) |
| T8R1 | Rainbow | fixed: a roll of cloud fluff along her belly hides the folded legs; she sits 6 cm deeper in the cloud |
| T8P1 | Pinkie | for now: synthesized cartoon sounds (boing on the pop-out and the exit bounce, a toy-squeak giggle captioned "(giggles)", a squeak on "Ooh!"); line now "Ooh! A new pony! Follow me!" as a caption. A real Pinkie voice still needs a voice model |

Finals (in-game walk-ups via cine_ingame.gd, 1920 wide, crf 18): playtest/2026-12-18/take9/<pony>.mp4 for trixie, fluttershy, applejack, rarity, maudpie, rainbowdash, pinkiepie.
Still open: T8F2 (Fluttershy's second scene, bunnies), the later-visit scene slot (APPLE.MOV, seagulls), T8D1 square floor (map), a real Pinkie voice.

## Polish pass (2026-12-18, branch fb-polish, before the friends build)
| scene | fix |
|---|---|
| Fluttershy's bunnies (visit) | bunnies read gray: Kit.brighten had never run (the balls' plain material_override hid the styler's toon surface overrides). Now toon with a warm shade lift, cream-white in her shade. The bunny on your head is 1.4x and the closing shot is past her shoulder onto you |
| Maud's rock (seagulls visit) | hoof_offer.gd is a held-up hoof now (upper leg forward, forearm folded up, hoof sole-up) on the camera-side leg; the rock rides the modifier's own hoof pose, toon slate gray; the gift shot is side-on, close on rock and both faces |
| Applejack (first meeting) | the bucket insert has no close-focus depth of field: apples sharp |
| Fluttershy (first meeting) | the apology close-up is 26 degrees off her eye-line (was 12): your head is out of the left edge |

Clips: playtest/2026-12-18/polish/ (in-game walk-ups). Left: the bucket's apple heap reads as one red lump with bumps (sharp, but not clearly separate apples); the rock is small in the side-on standoff wide.
