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


static func make(pony_id: StringName) -> Node3D:
	if not has_game(pony_id):
		return null
	var s: GDScript = load(DIR % pony_id)
	return s.new() as Node3D


## HOW MUCH ROOM HER GAME WANTS round its middle, in metres: what she says herself (CharGame.arena_size()), so a
## small game gets a small clearing (owner 2026-12-24: "if a game is small require a smaller open area").
static var _size: Dictionary = {}


static func size_of(pony_id: StringName) -> float:
	if not has_game(pony_id):
		return 0.0
	if not _size.has(pony_id):
		var g := make(pony_id)
		var r := float(g.call("arena_size")) if g != null and g.has_method("arena_size") else 0.0
		if g != null:
			g.free()
		_size[pony_id] = r
	return _size[pony_id]
