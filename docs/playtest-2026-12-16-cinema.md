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
