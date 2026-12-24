extends GutTest
## Owner, 2026-12-24: "Sweetie belle game isn't working consistently it's not always registering you".
const GameScript := preload("res://char_games/sweetiebelle.gd")


func _game() -> Node3D:
	var g: Node3D = GameScript.new()
	var her := Node3D.new()
	var you := Node3D.new()
	add_child_autofree(g)
	add_child_autofree(her)
	add_child_autofree(you)
	g.pony = her
	g.player = you
	g.set_process(false)
	g.set_physics_process(false)
	for k in 3:
		var pad := Decal.new()
		g.add_child(pad)
		pad.global_position = Vector3(2.5 * (k - 1), 0, 0)
		g.pads.append(pad)
		var n := Node3D.new()
		g.add_child(n)
		g.notes.append(n)
	g.tune = [2, 0]
	return g


func test_already_on_the_right_pad_counts_when_the_song_ends() -> void:
	var g := _game()
	g.player.global_position = Vector3(2.5, 0, 0)
	g._your_turn()
	g.step(0.016, 3.0)
	assert_eq(g.next, 1)


func test_the_glowing_edge_counts() -> void:
	var g := _game()
	g.player.global_position = Vector3(0, 0, 9)
	g._your_turn()
	g.player.global_position = Vector3(2.5, 0, 1.4)
	g.step(0.016, 3.0)
	assert_eq(g.next, 1)


func test_walking_over_the_middle_one_is_no_mistake_but_stopping_there_is() -> void:
	var g := _game()
	g.next = 1
	g.inside = 2
	g._you = Vector3(2.5, 0, 0)
	for i in 150:
		g.player.global_position = Vector3(2.5 - 2.0 * i / 60.0, 0, 0)
		g.step(1.0 / 60.0, 3.0)
		if g.stage == 1:
			break
	assert_eq(g.misses, 0, "a slow walk across")
	assert_eq(g.stage, 1, "and the far one counts: on to the next tune")
	var h := _game()
	h.player.global_position = Vector3(0, 0, 9)
	h._your_turn()
	h.player.global_position = Vector3.ZERO
	for i in 40:
		h.step(1.0 / 60.0, 3.0)
	assert_eq(h.misses, 1)
