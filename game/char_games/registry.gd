extends RefCounted
## WHICH CHARACTER HAS WHICH GAME (docs/ROSTER_GAMES.md): the file res://char_games/<pony_id>.gd.
## No table to edit, so helpers working in parallel never collide. No file = the trust ring.

const DIR := "res://char_games/%s.gd"


static func has_game(pony_id: StringName) -> bool:
	return pony_id != &"" and ResourceLoader.exists(DIR % pony_id)


static func make(pony_id: StringName) -> Node3D:
	if not has_game(pony_id):
		return null
	var s: GDScript = load(DIR % pony_id)
	return s.new() as Node3D
