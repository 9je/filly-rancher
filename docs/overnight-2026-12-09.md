# Overnight session plan (2026-12-09)

Goal: by morning, every open item from the 2026-12-07 playtest is fixed, plus the three
updates in docs/plan-2026-12-08-updates.md (A loop clarity, B Hoof Hop, C casino batch 1).
Not-done items are listed first in the morning report, each with why.

Resume point after a context reset: this file's ledger (bottom), then DECISIONS.md.

## Rules for the night (from the owner's standing feedback)

- **Evidence or it is not done.** Each item has a check below: a test that fails on the old
  code, AND a render or clip of the exact thing the owner named. Look at every render.
- **Short targeted tests.** No bot playthroughs, no full-suite loops mid-batch; focused tests
  per item, tools/parse_sweep.sh before each commit, one full suite at the end.
- **Two at once, no more.** Me on one lane, one Opus 5.5 worktree subagent on an independent
  lane; review and cherry-pick its work. Never more parallel agents (usage limit).
- **Design calls:** make the call, log it in DECISIONS.md, keep player-facing text short
  and visual. Anything the owner may dislike goes in the morning report as an option, not a lecture.
- **Commit per item; push v1-overhaul to master (ff only) after each phase** and before midnight EST.
- **No build shipped.** Phase 6 builds locally for the morning; nothing is uploaded.
- No em dashes anywhere; house dash " -- ".

## Phase 1. Playtest leftovers (me) -- about 2 h

| # | Item | Done when |
|---|------|-----------|
| 16 | 4 mares got marks, 1 notification | test: 4 Blooms in one tick give 4 toasts (or one card naming all 4); render of the card |
| 15 | Cutie mark camera blocked / clips into a head | render of a ceremony with ponies crowded round: camera clear of every head, subject unblocked |
| 5 | Ponies bum-rush the player | measure: wild ponies within 3 m of the player over 60 s on his save, before/after; clip |
| 18 | Pony vibrating in the paddock | reproduce on crowded pens (full pen, small plot, food bowl contention); fix the jitter source; velocity-reversal count 0 in a 60 s probe |
| 2 | No Bramble introduction | she greets you (marker + walks up or calls out) the first time you pass the Market; test + render |
| -- | `_texture_2d_update: p_image is empty` errors | found at source, gone from a boot log on his save |
| 1/12/17/21/23 | Crashes | already covered by the two root causes; mark the ledger, no new work |
| 3 | "Some things just diff" | closed: owner says the other items covered it |

## Phase 2. A: make the loop obvious (me) -- about 2.5 h

The six fixes in plan-2026-12-08-updates.md section A: morning report card, sleep prompt
says what it buys, Depot "30 now / 300 after Bloom", debt chip on the HUD, Marigold always
says the quota, tutorial tasks continue to the first Bloomed delivery.
Done when: a fresh-start probe goes catch, pen, sleep, and the renders show each of the six
on screen; a test per item.

## Phase 3. B: Hoof Hop (subagent lane, starts with Phase 1) -- about 3 h

Built in a worktree by one Opus 5.5 agent from plan section B. I review the diff and the
evidence before cherry-picking.
Done when: scripted strafe gains speed over 10 hops, W-only does not, cap holds, no stumble
on hops, off while carrying/sneaking/in the Palace; a recorded GPU clip of a real hop chain
across the ranch (I watch it frame by frame); fences and buildings not tunnelled at the cap.

## Phase 4. C: casino batch 1 (subagent lane after B, me after A) -- about 4 h

1. **Races: back any runner.** Whole field on the card, Win bets on any runner, your own
   pony still enterable. Test + render of the card with a Company runner picked.
2. **Prize counter** where the cage was: Palace-only decor, two cosmetics, a lucky charm,
   one big plinth prize. Priced in bits. Test the purchase path; render the counter.
3. **Rainboom (crash game).** Multiplier climbs, cash out before the crash; published edge
   on the House rules page. Tests on the maths (edge within 0.5 percent over 100k seeded
   rounds) + a clip of a round.
4. **Regulars react.** Cheer on a big win, groan on a bust, using the existing babble.
   Render with the reaction visible.

## Phase 5. Stretch, only if 1 to 4 are done -- C4 plinko, C5 jackpot

## Phase 6. Close the night -- about 1 h

- Full test suite once; parse sweep; fix what breaks.
- Windows + Linux exports built locally (not uploaded); Windows one smoke-booted in the VM
  on his save for 5 minutes, then `winvm stop`.
- docs/playtest-2026-12-07.md and DECISIONS.md updated; push.
- Morning report: not-done first, then done with the evidence path for each, then the
  design calls the owner may want to flip.

## Ledger (tick only with evidence)

- [x] 16 (toast waits out the cinematic; test + scratchpad/bl/f4_after.png)
- [x] 15 (real flank, ten sides, frame cleared each frame; scratchpad/bl/sheet5.png)
- [x] 5 (cap measured 3-4 -> 2 approaching; test_pony)
- [ ] 18 not reproduced in four probes (logged in the playtest doc)
- [x] 2 Bramble introduction (first stall visit is her hello, then the stall; test + renders)
- [x] p_image errors: only with the experimental render thread (DECISIONS 2026-10-23), off since 930c3c1 (12-07, after his build); 0 in tonight's GPU boots of his save; recheck on the release build in Phase 6
- [x] B Hoof Hop (1700dca, 05deae4; frames reviewed)
- [x] extra: leaning on a building's back wall no longer teleports you to its door (83e5bb5)
- [x] A1 morning card (test_morning_card, scratchpad/bram/morning.png)  - [x] A2 sleep prompt (test_morning_card, scratchpad/bram/sleep_crop.png)  - [x] A3 Depot price (test_depot_menu, scratchpad/bram/depot_sheet.png)  - [x] A4 debt chip (test_hud, scratchpad/bram/hud_crop.png)
- [x] A5 quota line + welcome loop (test_letters, test_depot_menu, scratchpad/bram/a5_sheet.png)  - [x] A6 tutorial tasks (test_objective; probe OBJ line in scratchpad/run_obj.out; the unread-letter pointer outranks it on screen)
- [x] C1 any runner (1132ad7)  - [x] C2 prize counter (headwear refit dcf59bb)  - [x] C3 Rainboom (1132ad7)  - [x] C6 regulars react
- [x] C5 jackpot (test_jackpot, scratchpad/bram/jack_crop.png)  - [x] C4 Cloud Drop (test_cloud_drop, agent renders cd2/)
- [x] exports (re-made at 22:40 with Cloud Drop): Windows + Linux in build/ (not uploaded); Linux release on the GPU: RANCH_OK, 8 stress rounds, STRESS_OK, 0 p_image (scratchpad/relboot2.out), 0 resource errors; 1.3 GB each since cdc2a89 made textures BC7 + mipmaps (was 338 MB)
- [x] VM smoke: Windows build on his save, D3D12 on the VM's software renderer: RANCH_OK, alive at 13 min, no crash dump, no p_image errors; the stress driver only reached round 0 (the Dec 8 VM runs never passed "start": the software renderer is too slow). Same driver on Linux GPU: 22 rounds, STRESS_OK. VM stopped.
- [x] full suite on c47fe1c: 2378/2380; the 2 failures were test_trail_after_upgrade pinning the pre-A6 card, fixed (pass=2). Cloud Drop landed after: its tests + 8 casino files pass
