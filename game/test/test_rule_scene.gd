extends GutTest
## systems/watch/rule_scene.gd: the wrong scene is said, the right one is not.
const Rule := preload("res://systems/watch/rule_scene.gd")
const Yard := preload("res://test/watch_ranch.gd")

var r: Yard
var c: Cinematic
var rule: Rule


func before_each() -> void:
	r = Yard.new()
	add_child_autofree(r)
	c = Cinematic.shared(get_tree())
	rule = Rule.new()
	Rule.told.clear()


func after_each() -> void:
	c.skip()
	for i in 90:
		if not c.playing:
			break
		await wait_process_frames(1)


func _her(at := Vector3.ZERO) -> StageActor:
	var a := StageActor.spawn(r, &"pinkiepie", at, 0.0)
	return a


## The rule looks for real, frame by frame, `secs` long.
func _look(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		r.lines.t += dt
		rule.watch = r.lines
		rule.ranch = r
		rule.player = r.you
		rule.look(dt)


func _play(more := {}, secs := 1.2) -> void:
	r.you.position = Vector3(40, 0, 0) if r.you.position == Vector3.ZERO else r.you.position
	c.play([{"from": Vector3(0, 1.4, 4), "look": Vector3(0, 0.9, 0), "time": secs, "ease": "hold"}.merged(more, true)], {"host": r})


func test_a_scene_as_it_should_be() -> void:
	_her()
	await _look(0.3)
	_play({"caption": "Hi!", "speaker": &"pinkiepie"})
	await _look(1.5)
	assert_eq(r.lines.said, [] as Array[String])


func test_begun_over_a_game_and_over_a_talk() -> void:
	r.game = true
	await _look(0.3)
	_play()
	await _look(0.6)
	assert_eq(r.lines.said.size(), 1)
	assert_string_contains(r.lines.said[0], "begins while a pony's game is on")
	c.skip()
	await _look(1.0)
	r.game = false
	r.people.talking = true
	await _look(4.0)
	_play({"time": 1.3})
	await _look(0.4)
	assert_string_contains(r.lines.said[-1], "begins over talk")


func test_two_at_once() -> void:
	await _look(0.3)
	_play()
	await _look(0.6)
	c.skip()
	while c.playing:
		await _look(0.02)
	# Another story's, straight after.
	rule._by = "want_it:_begin"
	rule._end_by = "want_it:_begin"
	await _look(0.3)
	_play({"time": 1.3})
	await _look(0.4)
	assert_eq(r.lines.said.size(), 1)
	assert_string_contains(r.lines.said[-1], "on the heels of want_it:_begin")


## Under the pause after the last one: only what she walked up to, and never what comes to her wherever she is.
func test_by_itself_in_the_pause() -> void:
	for row: Array in [[8.0, false, "", 1], [8.0, true, "", 0], [25.0, false, "", 0], [8.0, true, "tumble_paper:_ask", 1], [25.0, true, "tumble_paper:_ask", 0]]:
		r.lines.said.clear()
		r.lines.held.clear()
		Rule.told.clear()
		r.came = row[1]
		await _look(0.3)
		rule._end_by = "want_it:_begin"
		rule._since_end = row[0]
		_play({"time": 0.6})
		if row[2] != "":
			c.by = row[2]
		await _look(0.3)
		assert_eq(r.lines.said.size(), row[3], str(row))
		if row[3] == 1:
			assert_string_contains(r.lines.said[-1], "in the pause after want_it:_begin")
		c.skip()
		while c.playing:
			await _look(0.02)


func test_the_same_one_twice_in_a_save() -> void:
	await _look(0.2)
	_play({}, 0.4)
	await _look(1.6)
	r._world.now += 300.0
	_play({}, 0.4)
	await _look(1.6)
	assert_eq(r.lines.said.size(), 1)
	assert_string_contains(r.lines.said[0], "a second time")
	# An older save loaded: it may come again.
	r._world.now = 50.0
	_play({}, 0.4)
	await _look(1.0)
	assert_eq(r.lines.said.size(), 1)


func test_she_speaks_and_is_not_there() -> void:
	await _look(0.2)
	_play({"caption": "Hi!", "speaker": &"pinkiepie"}, 1.6)
	await _look(1.6)
	assert_eq(r.lines.said.size(), 1)
	assert_string_contains(r.lines.said[0], "pinkiepie speaks")


func test_she_is_heard_and_not_seen_on_purpose() -> void:
	await _look(0.2)
	_play({"caption": "Hi!", "speaker": &"pinkiepie", "told_over": true}, 1.6)
	await _look(1.6)
	assert_eq(r.lines.said, [] as Array[String])


func test_somepony_without_a_body() -> void:
	var a := _her()
	await _look(0.2)
	a.body.visible = false
	_play({}, 1.6)
	await _look(1.6)
	assert_eq(r.lines.said.size(), 1)
	assert_string_contains(r.lines.said[0], "pinkiepie without a body")


func test_the_player_before_the_lens() -> void:
	r.you.position = Vector3(0, 0, 2.4)
	_her()
	await _look(0.2)
	# (`as_framed` and not frozen: nothing takes the player out of this one.)
	_play({}, 1.6)
	await _look(1.6)
	assert_eq(r.lines.said.size(), 1)
	assert_string_contains(r.lines.said[0], "the player stands before the lens")


func test_begun_as_she_runs_by() -> void:
	r.you.position = Vector3(40, 0, 0)
	r.you.velocity = Vector3(7, 0, 0)
	await _look(3.0)
	_play({}, 0.5)
	await _look(0.5)
	assert_eq(r.lines.said.size(), 1)
	assert_string_contains(r.lines.said[0], "as she runs by")


func test_in_a_wall_and_under_an_arch() -> void:
	rule._by = "x:_y"
	for solid: Shape3D in [BoxShape3D.new(), BoxMesh.new().create_trimesh_shape()]:
		r.lines.said.clear()
		r.lines.held.clear()
		if solid is BoxShape3D:
			(solid as BoxShape3D).size = Vector3.ONE
		var b := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = solid
		b.collision_layer = Rule.CharShape.WORLD
		b.add_child(cs)
		r.add_child(b)
		b.position = Vector3(3, 0.75, 0)
		r.you.position = Vector3(3, 0, 0)
		await wait_physics_frames(3)
		rule.watch = r.lines
		for i in 8:
			r.lines.t += 0.1
			rule._stands(r.you, "the player")
		assert_eq(r.lines.said.size(), 1 if solid is BoxShape3D else 0, str(solid))
		b.free()


## The end is told in two files (last_one, more_acres): one scene that goes on, no second one on its heels.
func test_the_end_goes_on() -> void:
	for row: Array in [["last_one:_after_you", 0], ["want_it:_begin", 1]]:
		r.lines.said.clear()
		Rule.told.clear()
		await _look(0.3)
		rule._end_by = row[0]
		rule._since_end = 0.05
		_play({"time": 0.6})
		c.by = "more_acres:run"
		await _look(0.3)
		assert_eq(r.lines.said.filter(func(t: String) -> bool: return t.contains("on the heels")).size(), row[1], row[0])
		await _look(1.5)


## Made, she is met by the Mayor at once: the screen has only just gone.
func test_the_mayor_comes_as_the_screen_goes() -> void:
	for row: Array in [["mayor_intro:run", 0], ["want_it:_begin", 1]]:
		r.lines.said.clear()
		Rule.told.clear()
		await _look(0.3)
		rule._was["menu"] = "CreationScreen"
		_play({"time": 0.3})
		c.by = row[0]
		await _look(0.1)
		assert_eq(r.lines.said.filter(func(t: String) -> bool: return t.contains("begins over")).size(), row[1], row[0])
		await _look(1.5)
