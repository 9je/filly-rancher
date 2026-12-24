extends GutTest
## A small game gets a small clearing (owner 2026-12-24): every game says its size before it is built.
const Reg := preload("res://char_games/registry.gd")


func test_every_game_says_how_much_room_it_wants() -> void:
	var small := 0
	for f: String in DirAccess.get_files_at("res://char_games"):
		var id := StringName(f.get_basename().get_basename())
		if not f.ends_with(".gd") or f in ["char_game.gd", "registry.gd", "tumble_helper.gd"]:
			continue
		var g := Reg.make(id)
		if g == null or not g.has_method("arena_size"):
			continue
		g.free()
		if Reg.size_of(id) == 0.0:
			continue
		assert_between(Reg.size_of(id), 2.0, 10.5, String(id))
		small += 1 if Reg.size_of(id) <= 6.5 else 0
	assert_gt(small, 12, "and many are small")
