# PS13 acceptance verdicts

Independent review of docs/ps13/packet.md against the owner's words, the owner's screenshots, the evidence renders and the code. The developer's ledger, PROGRESS.md and DECISIONS.md were not read.

## 1
**Verdict:** MET
**Looked at:** game/test_input/test_fullscreen_kept.gd; game/systems/settings.gd apply_graphics/apply_window (lines 503-545); game/world/ranch.gd line 2892.
**Why:** The ranch now calls `_settings.apply_graphics(get_viewport(), false)`, so apply_window is never run on ranch load; the only callers of apply_window are boot and the Settings menu. The real-input test does exactly the owner's sequence (New game, fullscreen during the load, assert still fullscreen after "This is me").

## 2
**Verdict:** MET
**Looked at:** build/ps_evidence/batch/ui/creator_look.png; game/ui/creation_screen.gd `_build_surprise_button` and `surprise()` (lines 1035-1051, 1165-1177).
**Why:** The render shows a "Surprise me" button in the creator's step row, and `surprise()` re-rolls race, mane style, coat, mane, eyes, streak, tail, motif, ink and talent and rebuilds the model. That is a Random button.

## 3
**Verdict:** MET
**Looked at:** build/ps_evidence/item3/creator_stamps.png, build/ps_evidence/item3/flank_stamped_mark.png; test names in game/test/test_mark_layout.gd and game/test/test_mark_canvas_stamps.gd.
**Why:** The cutie-mark step now has 36 stamp symbols, six inks, up to three stamps with drag/size/turn handles, brush sizes, eraser, undo and remove; the flank render shows the stamped note-star-moon mark on the pony's flank. The tests cover placing, moving, scaling, turning, recolouring, undo and the three-stamp limit.

## 4
**Verdict:** MET
**Looked at:** build/ps_evidence/batch/ui2/creator_hair.png.
**Why:** The "Mane and tail" tab opens with "Mane style" (Style 1 of 9 with arrows) as its first row, above Mane and Tail colours.

## 5
**Verdict:** MET
**Looked at:** build/ps_evidence/batch/ui2/creator_hair.png (style 1: no streak row), build/ps_evidence/batch/ui2/creator_hair_streak_style.png (style 5: "Mane streak" row shown).
**Why:** The streak row is absent for a style without a streak and present only for a style that has one.

## 6
**Verdict:** MET
**Looked at:** build/ps_evidence/item6/style_step_hat.png; test names in game/test/test_creation_style_step.gd.
**Why:** A new "Finishing touches" step offers markings (five), marking colour, three eye shapes and seven wear items, and the straw hat chosen in the render sits on the preview pony. That is materially more customisation than the three original tabs.

## 7
**Verdict:** MET
**Looked at:** build/ps_evidence/batch/ui2/creator_spin_b.png, creator_spin_c.png; game/ui/creation_screen.gd lines 1200-1205.
**Why:** The turntable now deactivates every SpringBoneSimulator3D on the preview model, so the spin cannot fling the hair; the spun renders show the mane lying as styled and the tail clear of the body. Note the two spin frames are almost the same angle, so they show one spun pose rather than a sweep.

## 8
**Verdict:** MET
**Looked at:** build/ps_evidence/item8/after/welcome_letter.png (the packet listed only the before renders; the after folder is on disk); game/test/test_letter_panel.gd test names.
**Why:** The welcome letter is now four icon-numbered rows (Catch, Pen, Collect, Sell) with short lines, the sheet is full width with no empty right half, and the only control is one "Back" button; no "Enter close" hint.

## 9
**Verdict:** NOT-MET
**Looked at:** build/ps_evidence/item9/tail_measure.txt; game/scenes/test/tail_frames.gd.
**Why:** The only before/after pair is the per-physics-tick run (--ticks: jerk/motion 0.312 new vs 0.451 old), which by the script's own comment strips out the 60 Hz steps a display adds. The per-rendered-frame run, which is what the eye sees, is far worse: TAIL_SPIKE 3.94, tail-on-screen jerk 3.72 m over 1.99 m of motion while the body's on-screen jerk is 0.0002 m, i.e. the body is interpolated smoothly and the tail still steps. There is no per-frame --old run to compare against. To satisfy: the per-rendered-frame tail jerk/motion brought near the body's (or at least a per-frame before/after showing a clear drop), or physics interpolation applied to the tail bones, plus a frame strip at 144 fps.

## 10
**Verdict:** MET
**Looked at:** build/ps_evidence/item10/crossing_strip.png, crossing_positions.txt; game/test/test_conversation_space.gd.
**Why:** The strip shows the wild pony that stood between Twilight and Old Fennel eased out to the side and kept there for the rest of the talk; the test drives a walker across the talk line and asserts it keeps outside TALK_RADIUS and still reaches the far side, and that the two talking are not pushed.

## 11
**Verdict:** MET
**Looked at:** git history of game/data/dialogue/pip_first_letter.tres (commit 9baf6a5); game/data/dialogue/pip_cloud_line.tres.
**Why:** The line the owner quoted ("Can't fly up high enough to see the Rainbow Factory myself. Cloudsdale says the cloud line's for staff only...") is gone from Pip's first-letter talk, replaced by "See the rainbow over the hills? Cloudsdale makes those." The act 2 cloud-line talk still uses the phrase but with its reason in the same sentence (a bundle he asked to fly up, "for my safety"), which reads clearly.

## 12
**Verdict:** MET
**Looked at:** game/test_input/test_pause_in_talk.gd.
**Why:** The real-input test waits for Marigold's welcome, presses pause mid-line and asserts the pause menu opens, the talk box steps aside, a second press closes the menu, the same conversation is back and the tree is unpaused. That is the owner's complaint end to end.

## 13
**Verdict:** MET
**Looked at:** build/ps_evidence/item13/join_strip.png, join_distances.txt; game/test/test_tumble_arrives.gd.
**Why:** She now appears 10 m off and trots in to 2.7 m over the strip, never inside the player; the test asserts > 6 m at the join, not inside a building, then within 4 m after four seconds. Note the strip shows her popping in with a sparkle in the middle of the shot ahead of the player, not "behind the camera" as the test's comment says; that is cosmetic and not what the owner complained about.

## 14
**Verdict:** MET
**Looked at:** owner's 32.png; build/ps_evidence/batch/shots/item14_shot32_fingerpost_day.png; game/test/test_place_sign_fade.gd.
**Why:** In the owner's shot the Pens board was a dark half-faded slab; in the render all four fingerpost boards (Depot, Home, Pens, Spectra Palace) are solid paper. The test asserts a board is either fully solid or fully gone at every distance, comes back only past SHOW_M (hysteresis against the camera breathing), and the lettering sits 15 mm off the face against the z-fight flicker.

## 15
**Verdict:** MET
**Looked at:** git diff of game/data/dialogue/fennel_first_pen.tres (commit de3f961); current Fennel lines.
**Why:** "You've got a Drifter in that satchel and nowhere to put her" is replaced by "Catch yourself a Drifter and she'll need somewhere to go", which is true whether or not the bag holds one. No remaining Fennel line claims a pony is in the bag.

## 16
**Verdict:** MET
**Looked at:** game/test/test_guide.gd (test_the_first_task_points_at_a_wild_pony, test_the_first_catch_beats_the_mail_and_the_news); build/ps_evidence/item16/item16_step5_catch_as_she_stands.png and item16_step5_catch_from_above.png (on disk, not listed in the packet).
**Why:** The guide now returns "catch" for the first lesson ahead of mail and news, and the renders show a "Catch a Drifter 7 m" card, the compass arrow with 7 m, and a mote trail on the ground leading to a ringed wild pony.

## 17
**Verdict:** MET
**Looked at:** owner's 21.png and 52.png; build/ps_evidence/item17/before_after_neck.png, before_after_neck_zoom.png, clips_after/walk_5.png; game/test/test_mane_six_neck.gd.
**Why:** The twisted pose in [21] (muzzle folded into the chest, neck kinked) matches the BEFORE graze/sleep frames; the AFTER frames carry the drop down the neck chain and the walk frame is upright and ordinary. The test measures every chest-to-head joint in every borrowed clip for all six and fails any bend over 45 degrees from the stand, while a second test keeps the graze's head drop over 40 degrees so the fix did not just freeze the neck.

## 17b
**Verdict:** MET
**Looked at:** owner's 19.png; build/ps_evidence/item17b/merge_compare.png, after_turn_rule_closest_pair.png; game/test/test_wild_no_merge.gd.
**Why:** The owner's shot has Twilight's rump inside a blue pony; the after render of the closest pair of ten wild ponies has them nose to nose with distinct bodies. The test runs ten wild ponies with the player walking through for a minute and fails on any overlap deeper than 0.15 m lasting three quarter-second checks, or any momentary overlap over 0.2 m, judged on drawn body size rather than the collision footprint.

## 18
**Verdict:** MET
**Looked at:** build/ps_evidence/item18/heel_after_swings.png, heel_positions.txt; game/test/test_heel_out_of_shot.gd.
**Why:** After each camera swing she is out of the aim cone by the 150-frame column (ahead -0.09 to +0.14 m, 2.5 to 3 m across, at the player's side), and test_at_catch_time_e_is_not_hers asserts no companion prompt while a wild pony is in the aim. The first second after a swing still shows her in the aim (turns 2 and 3 at +60 frames), which the test tolerates as under 1 s; acceptable but at the edge.

## 19/23
**Verdict:** MET
**Looked at:** build/ps_evidence/item19/close_rest_and_peak.png, pen_hops_from_beside.png, hop_count.txt; game/test/test_joy_hop.gd.
**Why:** Penned, fed, happy ponies now hop for joy on their own (21 hops in 150 s among 8 residents) and the test asserts the hop's landing drives the rump spring (> 0.02); the rest/peak pair shows the raised rump. The bounce no longer depends on a flop or a hard landing.

## 20
**Verdict:** MET
**Looked at:** owner's 22.png; build/ps_evidence/batch/hud/hud_busy.png.
**Why:** The owner's catch card has thick dark outlines round every word; the render's card ("Twilight Sparkle", the Unicorn / Night Owl / Loves daffodils / Tricky hold chips) and the toast are plain weight with no outline.

## 21
**Verdict:** MET
**Looked at:** build/ps_evidence/item21/drop_ticks.txt (on disk, not listed); game/test/test_rump_bounce.gd test_a_pony_dropped_from_a_height_bounces_on_landing.
**Why:** A pony let go 4 m up lands at tick 57 and the rump spring reads -0.127 three ticks later, wobbling for 13 frames; the test asserts the bounce moves on landing.

## 22
**Verdict:** MET
**Looked at:** owner's 22.png; build/ps_evidence/batch/hud/hud_busy.png.
**Why:** The sentence strip under the card ("...h your magic beam. (+20...") is gone; the lessons are three chips (Catch +20, Pen +30, Sell +50) in a "Getting started" card at top left, and the catch card sits at top right clear of it.

## 24
**Verdict:** MET
**Looked at:** owner's 23.png; build/ps_evidence/batch/hud/hud_busy.png, hud_toast.png.
**Why:** In the owner's shot the objective card sat across the chips; in the renders the objective card ("Somepony has news 11 m") hangs under the compass at centre top and the chips card is at top left with clear space between.

## 25
**Verdict:** MET
**Looked at:** owner's 24.png; build/ps_evidence/batch/shots/item24-26_shot24_plot_brambles_day.png and item17-65_shot52_pens_day.png.
**Why:** The field of smooth green spheres is replaced by a low tangle of leaf shapes with flower buds and a paper price board on a post.

## 26
**Verdict:** MET
**Looked at:** build/ps_evidence/item26/sign_at_10m_close.png; the quoted test_clear_sign_reads numbers (post top 2.25 m above a board bottom of 1.78 m before).
**Why:** The plot board is now a cream paper face with a coin and "115 bits" in dark ink, readable from 10 m, and the post no longer runs up through the board.

## 27
**Verdict:** MET
**Looked at:** owner's 25.png; build/ps_evidence/batch/shots/item25_shot25_yellow_blob_day.png.
**Why:** The owner's flat yellow blob lay on the grass beside the pens; the render of the same spot shows the pen, grass and trail motes with no blob.

## 28
**Verdict:** MET
**Looked at:** git diff of game/data/dialogue/fennel_bloom_hint.tres (commit 9baf6a5); all current Fennel lines.
**Why:** "Ponies out here come to themselves eventually... Mark comes right up on the flank" is replaced by "A Drifter who's settled finds what she's good at, all on her own. One morning her cutie mark's just there, like it always was. That's a Bloom." Neither odd phrase survives anywhere in the dialogue data.

## 29
**Verdict:** MET
**Looked at:** owner's 27.png and 31.png; build/ps_evidence/item29/item29_shot27_market_door_day.png, item29_shot31_depot_door_day.png, ramps_at_four_doors.png; game/test/test_doors_fit.gd.
**Why:** The Market's door is now about a pony and a half tall under a modest porch and the Depot's double door is pony sized over a low step, against the owner's tiny doors under oversized porches and ramps; the four-door sheet shows small ramps at Market, Depot, Barn and Home. The test asserts every painted door on the four buildings and the town row is 1.3 to 2.2 pony heights.

## 30
**Verdict:** MET
**Looked at:** owner's 28.png; build/ps_evidence/batch/ui2/pause_main.png, pause_compendium.png, depot_tab_2.png, market_open.png.
**Why:** The "Up Down scroll / Esc back" hints and the Close button are gone from the pause menu, Compendium, Depot and Market; each has one Back button; the Compendium has a real scroll bar; "The Strip: 0 of 0" is gone and every unknown row says where she lives ("??? lives in The Orchard") rather than a bare "???".

## 31
**Verdict:** MET
**Looked at:** owner's 29.png; build/ps_evidence/item31/lens_round_sheet.png (on disk, not listed); game/test_input/test_camera_terrain.gd header and checks.
**Why:** The eight-angle sweep against the Market wall never shows the hollow shell; the real-input test walks to building walls and ramps at 144 fps and asserts every rendered frame that the camera and its near plane are outside every building collider and the rig's legs cross nothing.

## 32
**Verdict:** MET
**Looked at:** owner's 30.png; build/ps_evidence/item32/item32_shot30_barn_yard_day.png, shed_coop_barn_lineup.png.
**Why:** The barn now sits on the ground with a low kerb instead of a tall brick plinth and long ramp; the shed, hay, cart and bag are grouped at pony scale beside it rather than scattered.

## 33
**Verdict:** MET
**Looked at:** build/ps_evidence/batch/ui2/depot_tab_2.png, build/ps_evidence/item8/after/welcome_letter.png; game/test/test_delivery_toast.gd.
**Why:** The statement now says "Bits settle the service charges. The principal is settled in stock", the welcome letter says "Bits do not settle that; ponies do", and the delivery receipt is asserted to read "N bits off your balance ... to go" plus "+N bits for you" (a handler's share paid into the purse), so a delivery both explains the debt and pays something.

## 34
**Verdict:** MET
**Looked at:** build/ps_evidence/item34/crosshair_townspony_vs_wild.png; game/test/test_townsfolk_read_as_people.gd.
**Why:** With the crosshair on Old Fennel a speech bubble sits beside the reticle with "E: talk to Old Fennel"; on a wild pony there is the catch ring and no bubble. The test asserts aiming_person at leg, middle and head height on a townspony and false on a wild pony.

## 35
**Verdict:** MET
**Looked at:** game/test/test_spike_tips.gd; build/ps_evidence/item35/spike_log.txt (on disk, not listed).
**Why:** E at Spike now asks him for the most useful tip (hungry ponies and an empty pantry first, an Escape Artist by name, where and when an unseen rare appears, and a different tip on a second ask); the log shows the "E: ask Spike for a tip" prompt and two different tips.

## 36
**Verdict:** MET
**Looked at:** owner's 33.png; build/ps_evidence/item36/item36_shot33_ponyville_row_day.png, st_street_north.png; game/test/test_street.gd, game/test/test_upright_and_seated.gd.
**Why:** The row houses stand plumb on level ground with white-fenced yards gated at their doors, the lamps are upright, and a paved street runs from a kerb into the Strip's circular paving; the tests assert plumb within 2 degrees for every building, prop and lamp, four gated yards, and the Strip's paving rim trimmed to the circle so the grey road meets the dirt cleanly.

## 37
**Verdict:** MET
**Looked at:** owner's 34.png; build/ps_evidence/item37/item37_shot34_strip_day.png; game/test/test_upright_and_seated.gd.
**Why:** The arcade cabinets stand square on the paved plaza, the lamps are upright, the race track lies on the ground with no dirt road painted across the paving; the test checks every Strip prop and lamp for plumb and every track corner within 0.12 m of the ground.

## 38
**Verdict:** MET
**Looked at:** game/test/test_guide.gd test_a_sighting_is_where_the_trail_goes; build/ps_evidence/item38/sighting_log.txt (on disk, not listed).
**Why:** A sighting is now a guide goal: the trail and compass go to the pony Tumble called out (after a full bag and the first lessons), and the log shows the toast "Follow the sparkles, quick!" with the guide target set to the sighted pony 34.8 m off and 12 motes laid.

## 39
**Verdict:** MET
**Looked at:** game/test/test_no_duplicate_ponies.gd; build/ps_evidence/item39/test_before_fix.txt.
**Why:** The test runs ten nights with a Grand Pen, a Paddock Escape Artist, a recatch and a save, and asserts no named pony ever has a second copy owned or in the wild, plus a guest never doubles a pony already standing there; the before-fix output shows those assertions failing ("bonbon x2", "lotusblossom x2").

## 40
**Verdict:** MET
**Looked at:** owner's 45.png; build/ps_evidence/item40/night_pair_after.png; game/test/test_sky_rig.gd test_rain_at_night_keeps_nine_tenths_of_the_light.
**Why:** The night-clear and night-rain pair are nearly the same brightness with thin sparse streaks instead of the owner's wall of pale rectangles; the test holds moonlight, fill and zenith at 90 percent or more of a clear night in rain.

## 41
**Verdict:** MET
**Looked at:** game/test/test_buildings_solid.gd (test_every_doorway_stops_a_walker, test_anyone_inside_a_building_is_set_down_outside_its_door).
**Why:** Every building's doorway is sealed and asserted to stop a walker, and anyone found inside a footprint is set down outside the door; nobody can stand inside the Depot, so there is no inside for it to rain in.

## 42
**Verdict:** MET
**Looked at:** owner's 36.png; build/ps_evidence/batch/hud/hud_toast.png.
**Why:** The same Pip newsletter line that ran as one screen-wide strip across the objective card is now wrapped into three lines in a bottom-centre box, clear of the compass and the objective card.

## 43
**Verdict:** NOT-MET
**Looked at:** owner's 37.png; build/ps_evidence/before/item43_shot37_palace_plinth_day.png; build/ps_evidence/batch/shots/item43_shot37_palace_plinth_day.png; game/test/test_buildings_solid.gd.
**Why:** The before and after renders of this spot are the same picture: the grey townspony stands against the plinth with his hindquarters behind (or in) the brick wall exactly as in the owner's shot, so nothing shows the complaint resolved. The only test offered is the building-footprint rescue, which does not cover the plinth. To satisfy: a render from the side showing all four of his legs on the ramp or the terrace, or an assertion that no townspony stand point lies inside the Palace plinth collider.

## 44
**Verdict:** MET
**Looked at:** owner's 38.png; build/ps_evidence/item44/hall_strip.png; game/test/test_casino_patrons.gd.
**Why:** The patron by the pillar is in a different pose in each of the four frames; the test steps two minutes of the hall and asserts every regular starts at least three clips, staff at least two, and a slot regular moves to another machine.

## 45
**Verdict:** MET
**Looked at:** owner's 39.png; build/ps_evidence/batch/casino/wheel_100_bets.png.
**Why:** One wheel of 1x/3x/5x/10x/20x pockets (20x on only two), bets placed on tiers with their own chips, no Colour or Number tabs, no clipped rules box, no empty lower half, a Spin button and one Back.

## 46
**Verdict:** MET
**Looked at:** owner's 40.png; build/ps_evidence/item46/slots_100_idle.png; game/test/test_slots_menu.gd.
**Why:** No "=====" log under the reels, symbols clipped inside their windows, the paytable fully in view, a lever on the right, bigger chips and a Spin button; the test asserts nothing is printed, the lever pulls on a full drag, and the windows clip.

## 47
**Verdict:** MET
**Looked at:** owner's 40.png and 42.png; build/ps_evidence/batch/casino/slots_100_win.png, item46/slots_100_idle.png; game/test/test_slots_menu.gd test_every_window_shows_three_different_symbols_after_every_landing.
**Why:** Each reel window now shows three different symbols with the result on the payline, and the test asserts that after every landing.

## 48
**Verdict:** MET
**Looked at:** owner's 41.png; build/ps_evidence/item48/blackjack_100_split.png; game/test/test_blackjack_menu.gd, game/test/test_blackjack_split.gd.
**Why:** A live hand offers Hit, Stand, Double and Split and the split render shows two hands in play; the tests assert a busting dealer is said to bust and the banner text fits its box at every text size.

## 49
**Verdict:** MET
**Looked at:** build/ps_evidence/batch/casino/slots_100_win.png; game/test/test_slots_menu.gd test_clicking_the_drawn_50_and_200_chips_changes_the_stake.
**Why:** The render shows the 50 chip selected and "Spin 50"; the test asserts clicking the drawn 50 and 200 chips changes the stake and a chip the purse cannot cover is greyed.

## 50
**Verdict:** MET
**Looked at:** game/test/test_hints_not_on_the_nose.gd; the quoted shipped lines.
**Why:** No letter and no first-hour happening may contain "yield" (asserted over every letter and happening toast); the yield letter now reads "Colour: very vivid!", and there is no Mayor line.

## 51
**Verdict:** MET
**Looked at:** owner's 44.png; build/ps_evidence/item8/after/mailbox_survey.png, mailbox_survey_hover.png; game/test/test_letter_panel.gd test names.
**Why:** The mailbox opens the letter itself (Employee Appreciation Survey) rather than "Saddlebag Copies", the survey carries answer buttons (Trixie, Fluttershy) under the sheet, and the letter text is plain ink on paper with no outline.

## 52
**Verdict:** MET
**Looked at:** build/ps_evidence/itemG17/market_buy_opens_at_top.png; game/ui/market_menu.gd open() (line 394) and the detail strip's Buy button; build/ps_evidence/item64/hud_pantry_hungry_empty.png.
**Why:** The Market opens straight on Buy when the pouch is empty, Hay is the first tile with a large "Buy 20" (a sack of twenty bales) in the detail strip, and feeding is automatic from the pantry with the stock and the hungry count on the HUD (item 64), which removes the fiddliness that made feeding feel not worth it.

## 53
**Verdict:** MET
**Looked at:** owner's 45.png; build/ps_evidence/item53/trail_0_past_first_pen.png, test_before_fix.txt; game/test/test_trail_after_upgrade.gd.
**Why:** With every plot a full Grand Pen the Bloom step's trail now goes to the pen holding the Drifter (the ring on her in the render), not the upgraded first Paddock; the test asserts the "0/2" card's place is slots[2] and not slots[0], and failed before.

## 54
**Verdict:** MET
**Looked at:** owner's 53.png; build/ps_evidence/batch/lod_sheet.png.
**Why:** Rarity's face at 6, 10, 14, 20 and 30 m shows the same eyes at every distance, present and the same shape, against the owner's eyeless far ponies.

## 55
**Verdict:** MET
**Looked at:** build/ps_evidence/item55/market_permit_orchard.png; game/test/test_permit_preview.gd, game/test/test_area_welcome.gd.
**Why:** The Orchard permit's detail strip lists everypony who lives there with a rarity shape and sun/moon hours before buying; a second test asserts opening the Orchard brings out an uncaught rare who lives there and makes her the trail's goal.

## 56a
**Verdict:** MET
**Looked at:** build/ps_evidence/item56/coat_and_clipboard.png; game/test/test_collector_walk_by.gd.
**Why:** The stallion now wears a grey coat and carries a clipboard, and the test asserts both kit pieces are on his skeleton.

## 56b
**Verdict:** MET
**Looked at:** build/ps_evidence/item56/walk_by_strip.png; game/test/test_collector_walk_by.gd.
**Why:** He crosses the yard at a brisk walk in the background and leaves; the test asserts walk speed at least 1.6, never within 6 m of the player, nothing narrating him, and gone afterwards.

## 57
**Verdict:** MET
**Looked at:** build/ps_evidence/item57/item57_hay_pony_height.png (on disk, not listed); game/test/test_buildings_solid.gd test_every_standing_region_prop_is_solid.
**Why:** Every region prop taller than a knee is asserted solid where it stands, so nothing spawns or walks inside a haystack; the render shows the Orchard haystack with the ponies standing outside it.

## 58
**Verdict:** MET
**Looked at:** game/test/test_companion_catch_up.gd.
**Why:** A companion held behind a fence and gaining nothing is set down just behind the player on the player's side of the fence, and one who is keeping up is never moved; that is the owner's stuck-on-the-Orchard-fence case.

## 59
**Verdict:** MET
**Looked at:** build/ps_evidence/item59/toast_strip.png (on disk, not listed); game/test/test_hud_layout.gd test_a_long_toast_stays_long_enough_to_read_and_waits_out_a_pause.
**Why:** The long flyer toast holds seven seconds, and the strip shows 5.90 s left when the pause menu opens and 5.80 s left when it closes five seconds later; the test asserts the hold is over 5 s and a menu up holds the line.

## 60
**Verdict:** MET
**Looked at:** owner's 47.png (not opened; the complaint is explicit); build/ps_evidence/batch/hud/hud_busy.png.
**Why:** The saddlebag card at 18 slots now draws two rows of pips (12 and 6) inside the card with "0 / 18" under them.

## 61
**Verdict:** MET
**Looked at:** owner's 48.png; build/ps_evidence/item61/after/lake_pony_at_shore.png; game/test/test_lake_shore.gd, game/test/test_buildings_solid.gd lake tests.
**Why:** The lake now has a sand bank round opaque water with ponies standing on the shore rather than sunk in it; the tests assert the ground meets the water at the shoreline on every heading, a bank climbs without a step, the floor is knee deep or less everywhere under the water, and the water is not see-through.

## 62
**Verdict:** MET
**Looked at:** build/ps_evidence/item62/statement_after_an_hour.png; game/test/test_statement_long_session.gd.
**Why:** After an hour the statement reads "Collections passed: 1", "Quota: 2 more to deliver (0 of 2)" and a reduced balance; the cause (the world clock stopping under every menu) is fixed and asserted: time at the tables and counters is time on the clock, the pause menu still stops it, and an hour is at least three cycles.

## 63
**Verdict:** MET
**Looked at:** owner's 51.png; build/ps_evidence/item63/deliver_owner_roster.png; game/test/test_deliver_tags.gd.
**Why:** On the owner's own roster only singletons carry "one of a kind: she asks before she goes" and each Scootaloo, Sweetie Belle and Rarity twin says "there are two of her here"; the test asserts exactly that split. The twins themselves come from the old save and new doubles are stopped by item 39.

## 64
**Verdict:** MET
**Looked at:** build/ps_evidence/item64/hud_pantry_hungry_empty.png, hud_pantry_stocked.png; game/test/test_pantry_shown.gd; item59 toast strip for Spike's "they eat on their own" line.
**Why:** A Pantry chip under the saddlebag shows the food in stock and the hungry count (warning when hungry meets empty), a hungry resident wears a hay bubble and a sad face, and Spike's tip says once hay is in the pantry they eat on their own.

## 65
**Verdict:** NOT-MET
**Looked at:** owner's 52.png; build/ps_evidence/item65/corner_compare.png, day_compare.png, day_after/grand_night_t75.png; build/ps_evidence/item17/pen_after_sheet.png; game/test/test_pen_spread.gd; game/test/test_ranch_penning.gd test_the_pony_that_fills_the_pen_is_told_it_is_now_full.
**Why:** The fence and the "moved into the pen ... now full" wording are covered, and the herd no longer heaps at the farmer's corner, but at 60 to 75 s the after renders still show the residents in one clump in the pen's middle with bodies crossing each other (the night sheet's t60 and t75 are one unreadable blob of six), which the owner will still read as a pile. The test forbids only a corner centroid (centre under 1.5 m) and a footprint overlap deeper than 0.15 m for two checks running, not a heap in the middle. To satisfy: a 60 to 90 s render with daylight between the residents, and an assertion on spread (for example mean nearest-neighbour distance above a body length, or no more than two residents within a 2 m circle).

## 66
**Verdict:** MET
**Looked at:** build/ps_evidence/batch/hud/hud_plain.png (compass strip enlarged), hud_busy.png, build/ps_evidence/item16/item16_step5_catch_as_she_stands.png.
**Why:** The strip carries drawn icons (crate, home, coin, star), compass letters along it (N with nw and ne; W with sw and nw when turned), the goal icon ringed and larger with its distance in a tag beneath, and the objective card under it repeats the distance.

## 67
**Verdict:** MET
**Looked at:** build/ps_evidence/item67/coy_then_passed.png; game/test/test_coy_look.gd.
**Why:** The look is now given at any distance inside COY_RADIUS including close up (the render's half-lidded eyes at 11 m, open again once the moment has passed at 7 m), shared by Drifters and shy ponies, held for COY_HOLD then rested; the tests assert each of those.

## 68
**Verdict:** MET
**Looked at:** build/ps_evidence/item68/put_inside_strip.png (on disk, not listed); game/test/test_buildings_solid.gd test_the_player_put_inside_the_depot_is_out_within_a_second.
**Why:** Put inside the Depot at t=0.04 s she is outside by the sign at 0.36 s, standing and able to walk off; the test asserts she is outside the Depot within a second, and item 41 seals the doorway so she cannot walk in.

## 69
**Verdict:** MET
**Looked at:** game/test/test_beam_weave.gd, test_flee_smarter.gd, test_repeat_delivery.gd, test_prices_halfway.gd, test_pacing_model.gd.
**Why:** Every wild pony now weaves off the aim and only crosshair time counts (two seconds minimum even for a common), shy ponies notice from further and fleeing ponies steer round props, repeat deliveries of the same kind pay 70/50/35 percent within a cycle, pens, permits, gear and decor cost about 15 percent more, and a replay of the owner's own first hour is asserted to credit well under two thirds of before with the debt still finishable. Whether it now feels right is the owner's next playtest, as the tests themselves say.

## 70
**Verdict:** MET
**Looked at:** game/test/test_no_duplicate_ponies.gd test_ten_nights_upgraded_pens_a_recatch_and_a_save_make_no_second_of_anyone.
**Why:** Ten nights with a Paddock upgraded twice to a Grand Pen (full) and a Paddock with an Escape Artist: the Grand Pen keeps all three every night, the Paddock's escapee is recaught, no second of anyone appears, and after save and load the slot still reads "pen_grand" with one of each in the save; a guest never doubles a wild pony. That covers (a) the tier surviving save, (b) nothing else freeing a Grand Pen's residents, and the owned-repeat spawn.

## M
**Verdict:** MET
**Looked at:** build/ps_evidence/itemM/greet_strip.png, greet_end.png; game/test/test_greet_out_of_shot.gd.
**Why:** Marigold comes in from the side and ends beside and ahead of the player, never across the line from the lens to the player; the test asserts, from every side of the yard and camera, more than 1 m clearance from that line and an end ahead of the player facing the camera. Note she ends close to the lens at the left edge of the frame, large but not blocking the player.

## G1
**Verdict:** MET
**Looked at:** build/ps_evidence/itemG1/after/chip_hover_pen_zoom.png; game/test/test_hud.gd test_hovering_a_lesson_chip_shows_its_sentence.
**Why:** Hovering the Pen chip shows "Move a pony into a pen. Worth 30 bits"; the test asserts each of the three chips takes the pointer and its tooltip is the lesson's sentence.

## G2
**Verdict:** MET
**Looked at:** build/ps_evidence/itemG2/fence_base_off_on.png; game/test/test_ground_contact.gd.
**Why:** With the mask on, the grass darkens under the fence posts and rails and carries a fine brushed grain; the test asserts contact over 0.5 under a fence base, a mean under 0.12 in the open, and the shader reading the mask and the grain.

## G3
**Verdict:** MET
**Looked at:** build/ps_evidence/item64/face_compare.png, hud_pantry_hungry_empty.png; game/test/test_pantry_shown.gd test_a_hungry_resident_looks_sad_and_a_fed_one_happy.
**Why:** The hungry Twilight's mouth turns down beside a hay bubble and the chip shows the sad count; the test asserts face.mood SAD while hungry and not SAD once fed.

## G4
**Verdict:** MET
**Looked at:** build/ps_evidence/itemG4/stumble_strip.png; game/test/test_player_stumble.gd.
**Why:** After a hard landing she pitches forward (rump up in frame 3) and recovers over the strip; the test asserts only a real drop stumbles, she is slowed under 0.8 and pitched over 0.2 rad for a moment, then stands straight at full speed.

## G5
**Verdict:** MET
**Looked at:** game/test/test_music_contexts.gd.
**Why:** The Market counter resolves to a "market" context and the Depot to "depot" (muffled through the glass), both with tracks, and DUCK_DB is asserted to be 4.0.

## G6
**Verdict:** MET
**Looked at:** build/ps_evidence/itemG6/after/buy_sheet.png; game/test/test_market_tiles.gd test names.
**Why:** The sheet shows the coin leaving the Daisies tile, arcing over the grid and landing on the purse at 365 ms with "-30 bits" rising beside it; the tests assert tile k+1 deals in 30 ms after tile k, the coin ends within 6 px of the purse, and a refused purchase flies nothing.

## G7
**Verdict:** MET
**Looked at:** build/ps_evidence/itemG7/after/payout_sheet.png (the packet listed only the before sheet; the after folder is on disk); game/test/test_depot_menu.gd test names.
**Why:** Each delivered tile rolls up its own card (+37, +49, +50 for Carrot Top, then Derpy, then Fluttershy) and the total "+220 bits" lands once on the balance (0 to 136 to 220); the tests assert three roll-ups queued one per tile, the card centred on the tile she left from, and a refused delivery rolling nothing.

## G8
**Verdict:** MET
**Looked at:** build/ps_evidence/itemG8/tiles_after_zoom.png; game/test/test_depot_menu.gd test_every_pony_tile_carries_her_rarity_shape.
**Why:** Every Depot tile carries a rarity shape beside her name (circle, diamond, star, crown by rarity), asserted one per tile with the shape matching her rarity.

## G9
**Verdict:** MET
**Looked at:** build/ps_evidence/itemG9/hoof_measure.txt.
**Why:** Measured in the 3D mix against the score (RMS -24.8 dBFS): hooves were -16.4 dB under it as shipped, and the shipped +2 dB brings them to -14.8 dB, inside the -16 to -10 target; +3 dB was also tried (-11.3 dB).

## G10
**Verdict:** NOT-MET
**Looked at:** docs/ps13/packet.md (state OPEN, no renders, no tests); git show --stat c2f0eac.
**Why:** The packet offers no evidence; the later commit that claims the batch passed 21/21 twice changed only PROGRESS.md and the ledger, which this review does not read. To satisfy: the two full-batch run logs (loading, pen_upgrade and sprint passing inside the batch) under build/ps_evidence.

## G11
**Verdict:** NOT-MET
**Looked at:** docs/ps13/packet.md (state OPEN).
**Why:** No measurement of p99 frame time with 60 ponies is offered. To satisfy: a perf log with the p99 at or under 16.6 ms and the pony count.

## G12
**Verdict:** NOT-MET
**Looked at:** docs/ps13/packet.md (state OPEN).
**Why:** No Proton smoke run of the Windows build is offered. To satisfy: a run log or screenshots of the Windows export booting to the ranch under Proton.

## G13
**Verdict:** MET
**Looked at:** build/ps_evidence/item8/after/welcome_letter.png, mailbox_survey.png, mailbox_survey_hover.png; game/test/test_letter_panel.gd test_every_button_on_the_sheet_is_ink_on_paper_not_white_on_cream.
**Why:** Back, Trixie and Fluttershy are dark ink on a paper button with a visible edge, the hovered one filled yellow.

## G14
**Verdict:** MET
**Looked at:** build/ps_evidence/itemG14/decor_icons_sheet.png; build/ps_evidence/item8/after/market_buy_decor_b.png; game/test/test_market_tiles.gd test_every_thing_for_sale_has_a_picture_not_a_blank_disc.
**Why:** Twelve drawn decor icons, and in the Market itself Hay Bales, Picnic Table, Farm Wagon, Wishing Well and Tetherball now show pictures rather than blank discs (the older item55 renders from 01:33 still show discs; the 09:52 renders are after the fix).

## G15
**Verdict:** MET
**Looked at:** build/ps_evidence/item55/market_decor_hay_bales.png; game/test/test_decor_buyable.gd.
**Why:** Hay Bales shows an enabled "Buy 345" with its price in the ordinary colour, and the test asserts a decoration's refusal is empty, the buy goes through and the bits come off, and an owned one is not sold twice.

## G16
**Verdict:** MET
**Looked at:** build/ps_evidence/item3/flank_stamped_mark.png; game/test/test_cutie_mark.gd test_the_mark_layer_goes_on_the_body_mesh.
**Why:** The stamped mark is on the pony's flank in the render, and the test asserts exactly one mesh takes the mark layer, that it is the body and not the head, and that every decal's box reaches the body.

## G17
**Verdict:** MET
**Looked at:** build/ps_evidence/itemG17/market_buy_opens_at_top.png; game/test/test_market_tiles.gd test_the_buy_tab_opens_with_its_first_row_in_view (commit 6cd439d, after the packet was written).
**Why:** The packet still says OPEN, but the Buy tab now opens with Hay, Apples and Carrots as the top row and Hay selected in the detail strip; the test asserts row 0 is the pick and lies inside the scroll view after opening.

## Totals
MET 83, NOT-MET 6: 9, 43, 65, G10, G11, G12.
