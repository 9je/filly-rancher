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
| M2 | Valley edge, all four sides | The edge is bare. Smooth pale hill faces rise straight off the grass, and the invisible walls stand in open ground: a cheap "end of the map" look. | edge_west_day.png, edge_east_day.png, edge_sw_day.png, edge_south_day.png | A tree belt runs along the inside of the walls (22 m deep) and on up the hill faces outside them (34 m), in the map's own tree models (`valley_dress_bake.gd`, built by `rnl_world.gd _dress`). | in progress |
| M3 | Open meadows: North Meadow, Night Meadow, East Field, West Hollow, South Orchard | 50 to 100 m of plain grass with nothing on it. Every meadow looks the same. | north_meadow_day.png, nightmeadow_day.png, east_field_day.png, west_hollow_day.png | Copses and scattered dressing, clumped by a noise field. Each region gets its own mix: apple trees and hay in the west/south farmland, flowers, roses and stones in the Night Meadow, hay in the East Field, Everfree trees and plants by the woods. | in progress |
| M4 | Under any tree (square, orchard) | The camera swings into tree crowns: one giant leaf and a branch fill the screen. RnL trees only collide at the trunk. | square_s_day.png, orchard_day.png | Each tree crown gets a ball on the CANOPY layer, which only the camera probes, as the old map had (`rnl_world.gd _canopy`). | FIXED. After: map_after2/orchard_day.png. square_s_day.png now frames the trunk at close range: the player was posed against the tree, and the camera rightly stops there. |
| M5 | Strip / Spectra Palace | The paved disc sits on bare dark Everfree green, like a cut-out pasted on. | air_strip_day.png | A garden ring of hedges with the odd tree round the rim, open toward town. | in progress |
| M6 | Town Hall bridge | The bridge deck is a flat purple slab with a glassy sheen. It reads as a plastic plinth from the street. | townhall_day.png, townhall_dusk.png | None needed. That frame stood the player hard against the bridge's end. From the street and from above it reads as a grey stone bridge with pink rails. | WON'T FIX. map_after2/air_town_day.png shows the bridges reading right |
| M7 | Night Meadow slope | The camera sinks into the hill: see-through hill faces. | nightmeadow_day.png | | open |
| M8 | Fluttershy's cottage fence | The fence collider pins the camera against the pony's face. | cottage_day.png | The pose put the player's back to the fence, and the camera correctly refuses to pass through it. Normal play turns the camera away. | WON'T FIX (pose artifact) |
| M9 | North-west hill (air view) | Dark scratch marks and fence stubs on the hillside. | air_north_day.png | | open |
