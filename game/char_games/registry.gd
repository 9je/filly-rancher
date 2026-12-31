extends RefCounted
## WHICH CHARACTER HAS WHICH GAME (docs/ROSTER_GAMES.md): the file res://char_games/<pony_id>.gd.
## No table to edit, so helpers working in parallel never collide. No file = the trust ring.

const DIR := "res://char_games/%s.gd"


## Remembered per pony: the hunt asks this several times per pony every physics tick, and
## ResourceLoader.exists() goes to the file system each time (lag pass, playtest 2026-12-21).
static var _has: Dictionary = {}


static func has_game(pony_id: StringName) -> bool:
	if pony_id == &"":
		return false
	if not _has.has(pony_id):
		_has[pony_id] = ResourceLoader.exists(DIR % pony_id)
	return _has[pony_id]


static var _kept: Array[GDScript] = []


## While the game loads: every pony's game read, half a second for all of them. Read as you walked up to her, it was 25 to
## 70 ms of one frame, the first time for each.
static func keep_all() -> void:
	if not _kept.is_empty():
		return
	for f in ResourceLoader.list_directory(DIR.get_base_dir()):
		if f.ends_with(".gd"):
			_kept.append(load(DIR.get_base_dir().path_join(f)))
	(load(DIR % "char_game") as GDScript).call("warm_at_load", (Engine.get_main_loop() as SceneTree).root)


static func make(pony_id: StringName) -> Node3D:
	if not has_game(pony_id):
		return null
	var s: GDScript = load(DIR % pony_id)
	return s.new() as Node3D


## HOW MUCH ROOM HER GAME WANTS round its middle, in metres: what she says herself (CharGame.arena_size()), so a
## small game gets a small clearing (owner 2026-12-24: "if a game is small require a smaller open area").
static var _size: Dictionary = {}

## The same, known without her game: a pony on her way asked for it, and reading and compiling a game's script was 20 to
## 150 ms of that frame (2026-12-25). One that is not here is asked as ever; test_game_sizes.gd holds this to what the
## games say and prints the line to put here.
const SIZES := {
	&"aloeblossom": 4.8, &"applebloom": 6.0, &"applejack": 6.0, &"berrypunch": 3.5, &"bonbon": 6.0,
	&"braeburn": 8.0, &"caramel": 6.8, &"carrottop": 5.0, &"cheerilee": 7.0, &"cloudchaser": 8.0,
	&"cocopommel": 8.0, &"derpyhooves": 6.5, &"drwhooves": 7.0, &"flitter": 6.2, &"fluttershy": 7.6,
	&"lightningdust": 6.5, &"limestonepie": 6.3, &"lotusblossom": 8.0, &"lyra": 7.0, &"mane_allgood": 7.0,
	&"marblepie": 6.5, &"maudpie": 6.5, &"milkyway": 6.9, &"minuette": 6.0, &"nightlight": 8.0,
	&"octavia": 6.0, &"pinkamena": 6.5, &"pinkiepie": 7.2, &"pokeypierce": 8.0, &"rainbowdash": 7.1,
	&"rarity": 6.5, &"redheart": 6.5, &"scootaloo": 8.0, &"shiningarmor": 7.0, &"soarin": 6.0,
	&"spitfire": 6.5, &"starlightglimmer": 7.0, &"sunsetshimmer": 7.2, &"sweetiebelle": 5.0, &"trixie": 7.5,
	&"twilight": 3.0, &"vinylscratch": 8.0,
}


static func size_of(pony_id: StringName) -> float:
	if not has_game(pony_id):
		return 0.0
	if SIZES.has(pony_id):
		return SIZES[pony_id]
	return ask_size(pony_id)


static func ask_size(pony_id: StringName) -> float:
	if not _size.has(pony_id):
		var g := make(pony_id)
		var r := float(g.call("arena_size")) if g != null and g.has_method("arena_size") else 0.0
		if g != null:
			g.free()
		_size[pony_id] = r
	return _size[pony_id]
