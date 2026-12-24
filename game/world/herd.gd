extends RefCounted
## THE HERD IN THE RAINBOW (world/rainbow_run.gd, world/valley_frame.gd): who is in which row of
## assets/textures/herd.png (baked by scenes/test/bake_herd.gd) and how it is told to the shaders.

const ROWS := ["aloeblossom", "applebloom", "applejack", "berrypunch", "bonbon", "braeburn", "caramel", "carrottop", "cheerilee", "cloudchaser", "cocopommel",
	"derpyhooves", "drwhooves", "flitter", "fluttershy", "lightningdust", "limestonepie", "lotusblossom", "lyra", "mane_allgood", "marblepie", "maudpie",
	"milkyway", "minuette", "nightlight", "octavia", "pinkiepie", "pokeypierce", "rainbowdash", "rarity", "redheart", "scootaloo", "shiningarmor", "soarin",
	"spitfire", "starlightglimmer", "sunsetshimmer", "sweetiebelle", "trixie", "twilight", "vinylscratch"]
## No model of her own, so no row: whose mane and tail she has.
const LIKE := {"moondancer": "twilight"}
## Whose shape a pony with no name takes (and the rainbow's own seven stripes): town ponies.
const PLAIN: Array[int] = [4, 5, 6, 7, 9, 13, 22, 23, 27, 10]
const RUN := 8
const CELLS := 12
const TALL := 2.4
const WIDE := TALL * 128.0 / 112.0

const RecitalScript := preload("res://world/recital.gd")
const SHEET := preload("res://assets/textures/herd.png")
## Rainbow Dash's own row: her mane is all of it (the shaders draw it).
const DASH := 28


## [coat, mane, row] of a pony by her colors, as the shaders want them (linear): her own shape if
## it is somepony with a name.
static func look(colors: Array) -> Array:
	var row := -1
	for id: String in RecitalScript.COLORS:
		var c: Array = RecitalScript.COLORS[id]
		if c[0] == str(colors[0]) and c[1] == str(colors[1]):
			row = ROWS.find(LIKE.get(id, id))
			break
	if row < 0:
		row = PLAIN[absi(hash(str(colors[0]) + str(colors[1]))) % PLAIN.size()]
	return [Color(str(colors[0])).srgb_to_linear(), Color(str(colors[1])).srgb_to_linear(), row]


static func plain() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for r in PLAIN:
		out.append(r)
	return out
