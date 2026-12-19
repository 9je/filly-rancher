# Map audit: the RnL valley (friends build, 2026-12-18)

The owner's bar: "I want the map to be spotless ... good scenery ... whatever it takes."

## How it was rendered
- Probe: `game/scenes/test/map_audit.gd`. It shoots 30 places from the game's own third-person camera, plus 6 aerials and a straight-down orthographic view of the whole valley. Each one is shot at noon and at dusk.
  - Run: `bash scratchpad/gpu_run.sh <name> "<out>/zz_done.png" -s res://scenes/test/map_audit.gd -- --out=<abs dir> [--only=a,b] [--phases=day,dusk]`
  - `scratchpad/gpu_run.sh` is the main checkout's copy, pointed at this tree. It takes the same GPU lock.
- Frames:
  - before: `playtest/2026-12-18/map_before/<label>_<day|dusk>.png`
  - after: `playtest/2026-12-18/map_after<N>/`
  - The PNGs are not committed (playtest/ is local).
- Helpers:
  - `game/scenes/test/map_probe.gd` (headless) lists the props near a point.
  - `game/scenes/test/map_dump.gd` (headless) rasterizes the ground into water / path / grass classes.
  - `game/scenes/test/valley_dress_bake.gd` (headless) places the extra scenery into `game/world/data/valley_dressing.json`.

## Defects
| id | where | what | frame (before) | fix | status |
|---|---|---|---|---|---|
| M1 | Town square and every street | RnL's "cartoon concrete" paving is a flat mint grey. Under the game's light it reads as a washed-out pale green sheet with white blots, and as slate blue at dusk. This is the owner's "why does the floor look weird". | map_before/square_floor_day.png, square_floor_dusk.png, town_west_day.png, library_day.png, air_town_day.png | Warm toon flagstones (`tools/textures/town_paving.py` -> `game/assets/ground/town_paving.png`) replace the concrete. They go both on the concrete brush and on the grass brushes that blend into it, at one stone size (`rnl_world.gd _pave_town`, toon shader `albedo_uv_scale` / `blend_uv_scale`). | FIXED. After: map_after2/square_floor_day.png, square_floor_dusk.png, library_dusk.png, air_town_day.png |
| M2 | Valley edge, all four sides | The edge is bare. Smooth pale hill faces rise straight off the grass, and the invisible walls stand in open ground: a cheap "end of the map" look. | edge_west_day.png, edge_east_day.png, edge_sw_day.png, edge_south_day.png | A tree belt runs along the inside of the walls (22 m deep) and on up the hill faces outside them (34 m), in the map's own tree models (`valley_dress_bake.gd`, built by `rnl_world.gd _dress`). There are 1000 belt trees, weighted to the light models, in 48 m chunks culled past 190 m. | FIXED on the west, south-west, south and north-east. After: map_after3/edge_west_day.png, edge_sw_day.png, edge_south_day.png, map_after4/edge_east2_day.png. LEFT: the east cliff where the river leaves the valley (map_after3/edge_east_day.png), a steep backdrop face on the waterline with no room for trees. Also the pale hill face behind the homestead (map_after4/hollow2_day.png): the homestead clearing leaves the belt only 4 m there. ROUND 2: the pale hill faces (hollow2, the north and west skyline) were the old map's `valley_rim.glb`, still standing behind the RnL hills in flat pale leaf greens. It now wears the meadow paint (M11; `valley_frame.gd _paint_rim`), so it reads as a green hill with patches and tufts. After: r2_b2/hollow2_day_g0.png, r2_b2/air_north_day_g0.png. The east cliff at the river mouth is unchanged. |
| M3 | Open meadows: North Meadow, Night Meadow, East Field, West Hollow, South Orchard | 50 to 100 m of plain grass with nothing on it. Every meadow looks the same. | north_meadow_day.png, nightmeadow_day.png, east_field_day.png, west_hollow_day.png | Copses and scattered dressing, clumped by a noise field. Each region gets its own mix: apple trees and hay in the west/south farmland, flowers, roses and stones in the Night Meadow, hay in the East Field, Everfree trees and plants by the woods. Hay comes as heaps or stacks of three bales, never a lone crate (round 3 had lone crates that read as litter). | FIXED. After: map_after4/meadow_ne_day.png, nightmeadow2_day.png, south_orchard_day.png, west_hollow_day.png (map_after3), north_meadow_day.png. East Field (map_after4/east_field_day.png) is still open grass in the foreground. That is intended: the RACE and catch play needs room. |
| M4 | Under any tree (square, orchard) | The camera swings into tree crowns: one giant leaf and a branch fill the screen. RnL trees only collide at the trunk. | square_s_day.png, orchard_day.png | Each tree crown gets a ball on the CANOPY layer, which only the camera probes, as the old map had (`rnl_world.gd _canopy`). | FIXED. After: map_after2/orchard_day.png. square_s_day.png now frames the trunk at close range: the player was posed against the tree, and the camera rightly stops there. |
| M5 | Strip / Spectra Palace | The paved disc sits on bare dark Everfree green, like a cut-out pasted on. | air_strip_day.png | A ring of trees round the rim, open toward town. Round 3 used low hedges, which read as pale stepping stones from the air, so round 4 swapped them for trees. | FIXED (partly). After: map_after4/air_strip_day.png. The south half is ringed. The north half is open on purpose (the street and the river). |
| M6 | Town Hall bridge | The bridge deck is a flat purple slab with a glassy sheen. It reads as a plastic plinth from the street. | townhall_day.png, townhall_dusk.png | None needed. That frame stood the player hard against the bridge's end. From the street and from above it reads as a grey stone bridge with pink rails. | WON'T FIX. map_after2/air_town_day.png shows the bridges reading right |
| M7 | Night Meadow slope | The camera sinks into the hill: see-through hill faces. | nightmeadow_day.png | Two causes. The toon shader screen-doors anything within 1 m of the lens (dither_clip_near), so a slope the lens rested on turned into a mesh screen; ground surfaces (ground_var > 0) no longer do. The lens guard read the height only under the lens; it now also samples 0.5 m round it (`camera_rig.gd SLOPE_PROBES`). | FIXED. After: r2_grid/nightmeadow_day.png |
| M8 | Fluttershy's cottage fence | The fence collider pins the camera against the pony's face. | cottage_day.png | The pose put the player's back to the fence, and the camera correctly refuses to pass through it. Normal play turns the camera away. | WON'T FIX (pose artifact) |
| M9 | North-west hill (air view) | Dark scratch marks and fence stubs on the hillside. | air_north_day.png | The "broken fence" is the game's own Night Meadow ring (`region_fence.gd`): straight 6 m rails on a round crown sank into the hill or hung over it. A segment now splits at extra posts until its rails stay within 0.22 m of the ground (`_follow_ground`). The dark marks were the rim's and hill's flat shading; the meadow paint replaces them. | FIXED. After: r2_b2/air_north_day_g0.png (the ring follows the crest) |
| M10 | South-east, past the river (x 0 to 138, z over 100) | Walking south of the river puts the player under the backdrop's Everfree canopy. That shows its black underside and a pale wall. | map_after4/edge_south2_day.png (pose at z 104) | Walls at the south bank (round 1), and the canopy mesh is now cut over Rect2(0, 95, 140, 30) (`rnl_world.gd CANOPY_CUTS`; only the canopy, not the backdrop trees there). | FIXED. Before: map_after5/edge_south2_day.png. After: r2_b2/edge_south2_day_g0.png, edge_south2_dusk_g0.png, southbank2_day_g0.png: green hill, no underside. |
| M11 | Every open meadow, the town verges, the far hills | Washed out: the RnL grass textures are flat fills, so under the noon sun the open ground read as one pale lime wash (204, 231, 122), and the far hills as mint. | map_after4/meadow_ne_day.png, north_meadow_day.png | `toon.gdshader ground_paint`, on every grass material (`rnl_world.gd _paint_grass`): a deeper base (GRASS_TINT), world-space patches of a darker and a sunnier green with crisp toon edges, and near the lens small ink tufts like the RnL trees' sketch marks. Paving and dirt texels are left alone. Tuned on three settings side by side (r2_grass1, suffix _g0 = old, _g1, _g2). | FIXED. After: r2_grid/meadow_ne_day.png, meadow_ne_dusk.png, square_e_day.png, orchard_day.png |
| M12 | North Meadow, (-30, -100) | Flat pastel and pink, no texture (encounters agent). It was three things: the old rim's pale slope reaching over the north edge, three small copies of the skybox's lavender snow-capped mountain 40 m past the meadow (45 m tall), and an undressed skyline. | r2_grass1/north_meadow2_day_g0.png, map_after4/air_north_day.png | The rim takes the meadow paint (M2). The three near mountains become green hills painted like the meadow (`rnl_world.gd _green_near_mountain`); the far purple peaks stay on the horizon. | FIXED. After: r2_b2/north_meadow2_day_g0.png, air_north_day_g0.png, r2_grid/north_meadow_day.png |
| M13 | North meadows, East Field, valley edges | The camera (and the player) passed through houses and big bushes. RnL's 3D skybox was converted at full scale and part of it stands inside the walls: a row of 11 skybox houses along the north meadows and about 45 small trees, none with a collider. | (reported from clips) | Each backdrop mesh inside the valley gets a collider: a house its own mesh on PROPS, a tree a trunk and a CANOPY crown ball (`rnl_world.gd _solid_backdrop`). Checked with a new headless sweep, `scenes/test/cam_solid_probe.gd`: lens-height rays from 8 sides at 3 heights against the camera's probe mask, for all 1729 tall things. | FIXED. Open before: 81 (55 inside the walls). After: 29, all outside the walls or a pinned banner and boulder. |
| M14 | South-west corner, and wherever the old rim rose inside the walls | The screen went one flat green: at the corner the rim's surface stood above the RnL walkable ground, so the player was under the hill and the lens started inside it. Round 1 hid it behind the near-lens dither as a see-through smear. | r2_grid/edge_sw_day.png (and map_after3/edge_sw_day.png) | Every rim vertex inside RnlLayout.BOUNDS is pressed 0.6 m under the RnL ground (`valley_frame.gd _press_rim`, 13345 vertices), so the rim begins at the wall; ridge trees skip the pressed faces. The rim is also solid to the lens alone (CANOPY, RimLensStop). Checked headless with `scenes/test/lens_probe.gd`: before, the forward ray hit the rim 0.30 m from the lens; after, 7.2 m. | FIXED. After: r2_final2/edge_sw_day.png, edge_sw_dusk.png. This also took away the last pale face behind the homestead (M2; r2_final2/hollow2_day.png). |
| M15 | Every meadow at dusk | With the deeper grass base, ground in shadow under the low dusk fill read as muddy olive. | r2_grid/north_meadow_dusk.png, orchard_dusk.png | Grass and rim take a lighter shadow fill (0.48 against a prop's 0.34; `GRASS_SHADOW_FILL`). | PARTLY. The shadowed patches lift (r2_final/meadow_ne_dusk.png), but most of the olive is the lit dusk color on the deeper green (r2_final/orchard_dusk.png barely changed). It reads as evening; left as it is. |
| M16 | North edge, about (0 to 30, -130) | A flat pale teal sheet under the belt trees reads as shallow water. Present since round 1. | r2_final2/edge_north_day.png, map_after4/edge_north_day.png | Round 3 found it with `scenes/test/ray_material_probe.gd`: the ground there is the brush `rnl_ponyville_grass_noise_01_04_blend_nosprite`, which blends into `grass_noise_04`, a blue teal fill (82, 131, 154, hue 0.55). The paint's green mask skipped it. Every grass material now remaps that hue to the meadow's yellow green (`rnl_world.gd GRASS_TEAL_REMAP`, toon.gdshader `hue_remap`). | FIXED (round 3). Before: r3/before_edge_north_day.png. After: r3/after_edge_north_day.png (pixel (1000, 600) went from (87, 141, 142) to (92, 131, 75)). |

## Round 3 (branch fb-map3, 2026-12-18): the independent review (docs/MAP_REVIEW_R2.md)
Frames: `playtest/2026-12-18/r3/` (local). `triage/` is the review's grid re-shot on this build before any round 3 change (from a clean checkout of e596cf7), with the real gameplay camera: the CameraRig with its collision on, and the player placed and turned by `map_audit.gd`. `first_view.png` is new: the first frame of a new game as the boot leaves it, no pose. The pairs are `r3/before_<view>.png` / `r3/after_<view>.png`, 1280 wide.

### Triage: real or artifact
| review item | verdict on this build | why |
|---|---|---|
| square_s: camera in a tree, player not visible | REAL | Not a canopy pose: a small tree stands right behind her, its crown ball stopped the lens, the arm pulled in to her head and her own close-up fade hid her. Any tree behind her in play does the same. |
| strip_gate: head in a canopy | POSE, with a real part | The pose stands her inside a 2.8 m tree. The real part: the crown and trunk between the lens and her hid her. |
| strip_gate: tan square decal under her | POSE | The square bed of the small tree she is posed inside. |
| north_meadow2: brown slab, floating roof | POSE | She is posed against one of the skybox houses inside the north meadow (solid since M13); the slab is its roof eave at the lens. |
| home_spawn: sign in the lens, camera on a wall, door halo | POSE for the wall and the halo; REAL for the sign | The real first view (`triage/first_view.png`, at (-75, 11)) is clean: signpost, two ponies, the street. The pose stands her against the Depot wall. But the 4.4 m Sunny Acres Homes board stayed solid 2 m from the lens. |
| nightmeadow: giant pale jagged shapes | REAL | Not the grass texture: the pale lime `PadUnderlay` sheet (`rnl_world.gd _pad_underlay`, a StandardMaterial at the height grid minus 6 cm) broke through the bank, where the grid's smooth sample stands above the brush's big flat triangles. |
| edge_north/edge_sw/edge_west: flat green wall, block shadows, big strokes | REAL | The rim faces are plain and pale; belt-tree shadows land on them as hard dark blocks; the ink tufts are laid out flat in x and z, so on a bank they stretch into long strokes. |
| edge_north: pale teal sheet (M16) | REAL | See M16. |
| lake: flat teal, blurry shore | NOT REPRODUCED | `triage/lake_day.png` and `a4/air_lake_day.png` show the lake and the river in the same crisp toon water with a hard bank. |
| river_bridge: flat purple slab | DESIGN | It is the glazed skybridge of the `rnl_bridged_b_revamp` house, not a bridge deck. Left as it is. |
| "Spectra Palace" twice | DESIGN, LEFT | The dome's own lettering plus the marquee board (`strip.gd`). The board's headline and sponsor lines are pinned by test_strip.gd and casino_test.gd. |
| everfree: pony in a trunk, square decal | POSE/AI | A wild pony walking past a trunk. Not on this build's frame. |
| everfree: bright orange stump, root flares | REAL | The sunlit faces of the brown bark read flat orange. |
| hollow2: jagged foliage shards | DESIGN | The weeds on the unbought plot (Slot 4, the "290" marker). |
| hollow2: floating purple leaf and cube | REAL, LEFT | Far backdrop pieces, a few pixels. |
| Dusk: NPCs bright, lamps unlit | LEFT | Not map geometry. |
| Hay bales near white | REAL (mild) | The bale texture averages (209, 189, 125); at noon it washed out. |
| air_town: gray apartment block | LEFT | Severity 1/2, aerial only. |

### Fixes
| id | what | fix | before / after |
|---|---|---|---|
| R3-1 | Nothing between the lens and her | toon.gdshader `see_through` (a global, set by camera_rig.gd every frame while the gameplay lens is live): anything that is not ground and stands in a tube along the line from the lens to her chest screen-doors away. Her own meshes are exempt (`see_exempt`). | before/after_strip_gate_day.png |
| R3-2 | The lens passes trees | Tree trunks moved to their own body (`TreeTrunks`, still PROPS for her) and, with the crown balls, joined the `lens_passes` group, which the rig's sweeps leave out. Tree materials (leaves and boughs) are `foliage`: they screen-door away within 3.4 m of the lens (not 1 m), so a lens inside a crown looks out of a hollow, not into a leaf or a bough. | before/after_square_s_day.png, _dusk.png, before/after_orchard_day.png, _dusk.png |
| R3-3 | Night Meadow shards | The pad underlay sinks by the local relief of the height grid (1.5x the spread over one cell), so it stays under a bank; a level pad keeps its 6 cm. The rim is also pressed under the lowest ground within 12 m, not just under its own vertex. | before/after_nightmeadow_day.png, _dusk.png |
| R3-4 | Wide signs | A board wider than 3.2 m steps aside within 1.2x its half width (the Depot's 2.7 m), and its hanging arm goes with it (it was a black bar across the sky). | before/after_home_spawn_day.png |
| R3-5 | World edges | Ink tufts fade out on ground steeper than about 40 degrees (slope from the triangle itself: the brushes carry smoothed normals); belt-tree shadows on the rim are a light wash (`RIM_SHADOW` 0.35); the rim tint is a little deeper. | before/after_edge_north_day.png, edge_west_day.png, edge_sw_day.png |
| R3-6 | M16 teal | See M16. | before/after_edge_north_day.png |
| R3-7 | Orange bark, white hay | `rnl_world.gd RETINT`: trunk, stump and hay albedo multiplied down once per shared material. | before/after_everfree_day.png |
| R3-8 | Fallen logs | A big fallen log gets a box (it was under SOLID_MIN_HEIGHT, so she walked into it); the two baked dressing logs are dropped. | (no frame) |

Probes added: `scenes/test/ray_material_probe.gd` (which mesh surface a fan of rays meets), `scenes/test/mat_probe.gd` (an RnL prop's materials), `scenes/test/water_probe.gd` (where a ground surface stands over the walkable ground).

Performance (`--perf`, after all fixes, RX 9070, 1600x900): the town square at dusk is still the slowest view at 110 fps (7.5 ms GPU); square_s 129 to 145 fps, home_spawn 172, orchard 206 to 212, every edge view over 260. No geometry was added (about 380 fewer dressing draws; trunks only moved body).

### Left after round 3
- The rim faces behind the belt (edge_west, edge_sw) are still large plain slopes: softer and deeper in tone now, but no extra tree lines on them.
- A long thin shadow line on the Depot lawn (a rope or pole), the skybox houses inside the north meadow seen up close, the floating far leaf and cube at hollow2, the duplicated Spectra Palace name, the gray apartment block from the air, NPC brightness at dusk.
- The review's top 5 item 4 (lake toon water) did not reproduce on this build.

## Round 4 (branch fb-map4, 2026-12-18): first view floor, yard border, dusk light, lamps

Bookmarks: `tools/shots.sh [first_view,yard] [out]` (scenes/test/bookmark_shots.gd) shoots the same two frames every time, on the shared GPU lock, into `playtest/<date>/shots/`. `FR_ROOT=<checkout>` shoots another checkout with the same script (the before tree here was a13927d's shader and yard). Pairs: `playtest/2026-12-18/r4/shots/first_view_before_after.png`, `yard_before_after.png` (local).

| # | What | Fix | Frames |
|---|------|-----|--------|
| R4-1 | Owner: "the floor in the first view still looks like shit": the lawn at her hooves in the first frame of a new game was one flat smeared fill. | `toon.gdshader ground_near` (every painted grass material, within 26 m of the lens, on ground flat enough to stand on): crisp-edged darker tussock clumps about a metre across, a two-scale mottle, three layers of fine blades (deep, mid, sunlit) at 0.27 to 0.55 m cells, three-leaf clover with the odd white bloom, and small stones. All world space and toon flat; every stroke fades before it is thinner than a pixel, using one pixel width taken before any per-cell branch (a derivative inside the branch drew dotted lines along cell edges). | `shots/first_view_before_after.png` |
| R4-2 | Owner: the round "lollipop" flowers round the family yard "look like shit". | `family_yard.gd _bed`: a cottage border of the meadow's own five-petal flowers (`ground_cover.gd _flower_mesh`, one MultiMesh) in deeper colors along the back and side fences, a low RnL bush in each back corner and a few RnL flower-cluster patches. The stem-and-ball flowers remain only as the fallback for a build without the RnL props. | `shots/yard_before_after.png` |
| R4-3 | Dusk: white and pale ponies stayed full bright in a building's or tree's shadow while the ground round them darkened. Cause: pony materials take no cast shadow from the sun's map (`toon_styler.gd` pony `cast_shadow` 0). | `world/character_shade.gd`: one ray toward the sun from each character's back (group `shaded`: player, ponies, townsfolk) five times a second within 90 m of the lens; the instance uniform `world_shade` (declared in `hair.gdshaderinc`, so its slot lines up on the toon, outline and eye materials sharing her mesh) eases 0 to 1 and caps the sun's lit term in `toon.gdshader`. The rim's lens stop is left out of the ray. | r4/after1 `orchard_dusk.png`, `edge_sw_day.png` against r4/before |
| R4-4 | Street lamps unlit at dusk and night. | `rnl_world.gd`: the 67 lampposts' lantern glass is one shared emissive material, lit by `night_lights.gd` with the porch lamps (0.6 at dusk, 1 at night); a pool of 10 shadowless warm OmniLights with halos follows the lanterns nearest the camera. Energy lowered 2.2 to 1.5 after after1 (not re-rendered). | r4/after1 `square_e_dusk.png`, `square_e_night.png` |
| R4-5 | The thin shadow line on the Depot lawn. | The Day 1 and 2 bunting cord (`sunny_dressing.gd`) casts no shadow now; the RnL banner strings and wire arch neither (`NO_SHADOW_KEYS`). Not re-rendered after the cord fix (after1 still shows the line: it was the cord, not the banners). | r4/before `home_spawn_day.png` |
| R4-6 | West and south-west edges: plain green slopes past the walls. | `valley_frame.gd _plant_foot` (RnL trees and bushes seated by ray on the hills past the west and south-west walls, 454 in 25 chunks) is written but switched OFF: its first version showed nothing (the trees sat on the rim, under the hills) and the ray version was never seen in a render. | none |

Performance, GPU ms at 1600x900 (before / after1; other agents shared the machine): edge_west day 3.65 / 4.51, edge_sw day 3.22 / 4.13, square_e dusk 8.07 / 8.87, orchard dusk 4.62 / 6.88, home_spawn dusk 6.03 / 6.99. after1 had the foot woods on (now off); the near-ground paint was added after and not timed.

### Left after round 4
- Re-render and judge the foot woods (R4-6), then turn them on if they read right.
- Re-render home_spawn_day for the bunting line and square_e for the softer street lamps.
- The pony eyes keep their own near-flat light by design; in deep shade the eye whites stay a touch bright.
- From round 3: the skybox houses in the north meadow seen up close, the floating far leaf and cube at hollow2, the duplicated Spectra Palace name, the gray apartment block from the air.

## Performance (round 2, item 6)
Measured by `map_audit.gd --perf`: 120 frames per view with vsync off, at 1600x900 on the RX 9070. GPU time comes from the viewport's measured render time. Wall-clock frame time is CPU-noisy (other agents share the machine), so the GPU column is the comparison.

| view (noon) | GPU ms, no dressing | GPU ms, with the round-1 dressing | draws, without / with |
|---|---|---|---|
| square_s | 6.45 | 6.58 | 2796 / 3166 |
| square_e (town square) | 7.10 | 7.27 | 3147 / 3466 |
| orchard | 5.57 | 5.66 | 1193 / 1497 |
| home_spawn | 5.23 | 5.62 | 2198 / 2577 |
| north_meadow | 3.77 | 4.00 | 893 / 1195 |
| edge_west | 4.35 | 4.63 | 513 / 729 |
| meadow_ne (across the valley) | 4.24 | 4.68 | 1067 / 1419 |

The 1234 placements in 317 chunks cost 0.1 to 0.45 ms of GPU time per frame and 300 to 400 draw calls. Left as they are. With everything on, the whole grid (r2_grid) ran at 97 to 219 fps at noon, and the slowest view was the town square at dusk at 73 fps (13.6 ms; shadows are longer at dusk).

## Fresh-eyes grid (round 2, item 7)
`r2_grid/` (16 eye views and 2 aerials, noon and dusk). This was my own pass on fresh renders, not an independent reviewer. What still looked cheap:
- edge_sw: the lens inside the rim. Fixed (M14).
- Every meadow at dusk: muddy olive shadows. Fixed (M15).
- home_spawn: the pose stands her against the Depot wall, and the "Sunny Acres Home" sign board fills the right third. A pose artifact (the lens is correctly stopped by the wall).
- meadow_valley (r2_b2): the lens pinned against her face by the Night Meadow fence behind her. A pose artifact, like M8.
- north_meadow3 (r2_b2): a thin blue seam line in the grass near (-50, -110). The source map's dev_blue1 brush. Not fixed (minor).
- Everfree: very saturated flat purple crowns. That is the show's Everfree palette. Left as it is.
- River bridge: M6, won't fix.

## Rounds
- **map_before**: the audit, 74 frames.
- **map_after1**: first paving (pale, large stones) and a sparse dressing.
- **map_after2**: darker, warmer, smaller paving, and canopy balls. The dressing crashed on a chunk-key bug, fixed in 8c6ceeb.
- **map_after3**: the full dressing (1198 items).
- **map_after4**: no lone crates, bale stacks, a tree ring at the Strip, denser meadows (1234 items), and six more viewpoints.
- **map_after5**: the south-east walls, re-checked.
- **Round 2** (branch fb-map2, frames in `/home/admin/Documents/fr-wt-map2/playtest/2026-12-18/`):
  - **r2_grass1**: the grass paint at three settings (_g0 off, _g1, _g2), noon and dusk.
  - **r2_b2**: the rim and near mountains repainted, backdrop solids, the south-bank cut, the fence that follows the hill.
  - **r2_grid**: the fresh-eyes grid with frame timing; **r2_perf_nodress**: the same views timed without the round-1 dressing.
  - **r2_final**: the dusk fill, re-checked (the rim lens stop alone did not fix edge_sw).
  - **r2_final2**: the rim pressed under the valley floor (edge_sw, hollow2, north meadows, aerials).
  - **r2_final3**: a try at pulling teal grass to green (no effect, reverted), plus everfree, cottage, river_bridge and air_strip re-checked after the rim press.

## Left for the next pass (after round 2)
- M2: the east cliff at the river mouth (unchanged).
- The dev_blue1 seam line near (-50, -110).
- M16: the teal sheet at the north edge.
- An independent reviewer on fresh renders (round 2's grid was reviewed only by its author).

## Left for the next pass (round 1, kept for the record)
- M10: the canopy underside south of the river (see the row above).
- M2: the east cliff at the river mouth, and the pale hill face behind the homestead (`hollow2`).
- M7: the camera on the Night Meadow's steep slope.
- M9: decals and a broken fence on the north-west hill, seen only from the air.
- An independent reviewer pass on fresh renders. Not done here: the shared GPU queue held each render for 30 to 60 minutes.
