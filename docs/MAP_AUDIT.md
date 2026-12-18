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
| M2 | Valley edge, all four sides | The edge is bare. Smooth pale hill faces rise straight off the grass, and the invisible walls stand in open ground: a cheap "end of the map" look. | edge_west_day.png, edge_east_day.png, edge_sw_day.png, edge_south_day.png | A tree belt runs along the inside of the walls (22 m deep) and on up the hill faces outside them (34 m), in the map's own tree models (`valley_dress_bake.gd`, built by `rnl_world.gd _dress`). There are 1000 belt trees, weighted to the light models, in 48 m chunks culled past 190 m. | FIXED on the west, south-west, south and north-east. After: map_after3/edge_west_day.png, edge_sw_day.png, edge_south_day.png, map_after4/edge_east2_day.png. LEFT: the east cliff where the river leaves the valley (map_after3/edge_east_day.png), a steep backdrop face on the waterline with no room for trees. Also the pale hill face behind the homestead (map_after4/hollow2_day.png): the homestead clearing leaves the belt only 4 m there. |
| M3 | Open meadows: North Meadow, Night Meadow, East Field, West Hollow, South Orchard | 50 to 100 m of plain grass with nothing on it. Every meadow looks the same. | north_meadow_day.png, nightmeadow_day.png, east_field_day.png, west_hollow_day.png | Copses and scattered dressing, clumped by a noise field. Each region gets its own mix: apple trees and hay in the west/south farmland, flowers, roses and stones in the Night Meadow, hay in the East Field, Everfree trees and plants by the woods. Hay comes as heaps or stacks of three bales, never a lone crate (round 3 had lone crates that read as litter). | FIXED. After: map_after4/meadow_ne_day.png, nightmeadow2_day.png, south_orchard_day.png, west_hollow_day.png (map_after3), north_meadow_day.png. East Field (map_after4/east_field_day.png) is still open grass in the foreground. That is intended: the RACE and catch play needs room. |
| M4 | Under any tree (square, orchard) | The camera swings into tree crowns: one giant leaf and a branch fill the screen. RnL trees only collide at the trunk. | square_s_day.png, orchard_day.png | Each tree crown gets a ball on the CANOPY layer, which only the camera probes, as the old map had (`rnl_world.gd _canopy`). | FIXED. After: map_after2/orchard_day.png. square_s_day.png now frames the trunk at close range: the player was posed against the tree, and the camera rightly stops there. |
| M5 | Strip / Spectra Palace | The paved disc sits on bare dark Everfree green, like a cut-out pasted on. | air_strip_day.png | A ring of trees round the rim, open toward town. Round 3 used low hedges, which read as pale stepping stones from the air, so round 4 swapped them for trees. | FIXED (partly). After: map_after4/air_strip_day.png. The south half is ringed. The north half is open on purpose (the street and the river). |
| M6 | Town Hall bridge | The bridge deck is a flat purple slab with a glassy sheen. It reads as a plastic plinth from the street. | townhall_day.png, townhall_dusk.png | None needed. That frame stood the player hard against the bridge's end. From the street and from above it reads as a grey stone bridge with pink rails. | WON'T FIX. map_after2/air_town_day.png shows the bridges reading right |
| M7 | Night Meadow slope | The camera sinks into the hill: see-through hill faces. | nightmeadow_day.png | | OPEN. Still faint in map_after3/nightmeadow_day.png. This pose stands the player on a 25 m slope with the camera pitched into it. From the meadow's foot (map_after4/nightmeadow2_day.png) it is clean. |
| M8 | Fluttershy's cottage fence | The fence collider pins the camera against the pony's face. | cottage_day.png | The pose put the player's back to the fence, and the camera correctly refuses to pass through it. Normal play turns the camera away. | WON'T FIX (pose artifact) |
| M9 | North-west hill (air view) | Dark scratch marks and fence stubs on the hillside. | air_north_day.png | | OPEN (minor, only seen from the air: grass decals and a broken fence in the source map). |
| M10 | South-east, past the river (x 0 to 138, z over 100) | Walking south of the river puts the player under the backdrop's Everfree canopy. That shows its black underside and a pale wall. | map_after4/edge_south2_day.png (pose at z 104) | Two more boundary walls stop the player at the river's south bank and the Strip's rim (`terrain.gd SOUTH_EAST_WALLS`). The belt trees stand beyond. | PARTLY. The walls are in, but map_after5/edge_south2_day.png (posed at z 100, south bank) still shows the canopy's black underside and its pale skirt close by. The audit pose turned the camera to face the pony, so the lens was south of her; in play the wall keeps the lens north. Next step if it still shows in play: extend `rnl_world.gd _clear_canopy` to cut the canopy over Rect2(0, 95, 140, 30), as it already does over the clearings. That needs a render to confirm what the cut exposes. |

## Rounds
- **map_before**: the audit, 74 frames.
- **map_after1**: first paving (pale, large stones) and a sparse dressing.
- **map_after2**: darker, warmer, smaller paving, and canopy balls. The dressing crashed on a chunk-key bug, fixed in 8c6ceeb.
- **map_after3**: the full dressing (1198 items).
- **map_after4**: no lone crates, bale stacks, a tree ring at the Strip, denser meadows (1234 items), and six more viewpoints.
- **map_after5**: the south-east walls, re-checked.

## Left for the next pass
- M10: the canopy underside south of the river (see the row above).
- M2: the east cliff at the river mouth, and the pale hill face behind the homestead (`hollow2`).
- M7: the camera on the Night Meadow's steep slope.
- M9: decals and a broken fence on the north-west hill, seen only from the air.
- An independent reviewer pass on fresh renders. Not done here: the shared GPU queue held each render for 30 to 60 minutes.
