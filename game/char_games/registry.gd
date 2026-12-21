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
