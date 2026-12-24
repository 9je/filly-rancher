extends GutTest
## Playtest 2026-12-24: "tracking a pony minigame through a wall so you can't see anything", and "Trixie minigame
## is hard with shit in the way".
const GameScript := preload("res://char_games/char_game.gd")
const TrixieScript := preload("res://char_games/trixie.gd")
const PonyScene := preload("res://actors/pony/pony.tscn")
const DT := 1.0 / 60.0


## A pony who goes where she is told, straight there.
class Her extends CharacterBody3D:
	var to := Vector3.INF
	var speed := 0.0
	var trail: Array[Vector3] = []
	func dash_to(at: Vector3, v: float) -> void:
		to = at
		speed = v
	func is_dashing() -> bool:
		return to != Vector3.INF
	func face(_d: Vector3) -> void:
		pass
	func go(d: float) -> void:
		if to == Vector3.INF:
			return
		var off := (to - global_position) * Vector3(1, 0, 1)
		global_position += off.limit_length(speed * d)
		trail.append(global_position)
		if off.length() < 0.6:
			to = Vector3.INF


func _wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1 << 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	b.add_child(cs)
	add_child_autofree(b)
	b.global_position = at
	return b


func _game(her_at: Vector3, you_at: Vector3) -> GameScript:
	var her := Her.new()
	var you := CharacterBody3D.new()
	add_child_autofree(her)
	add_child_autofree(you)
	her.global_position = her_at
	you.global_position = you_at
	var g := GameScript.new()
	g.pony = her
	g.player = you
	add_child_autofree(g)
	g.set(&"_id", &"bonbon")
	g.phase = &"play"
	return g


func test_a_wall_between_you_and_the_one_you_follow_is_gone_round() -> void:
	var g := _game(Vector3(0, 0, -6), Vector3(0, 0, 0))
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.global_position = Vector3(0, 2.5, 4)
	cam.make_current()
	_wall(Vector3(0, 2, -3), Vector3(5, 4, 0.4))
	await wait_physics_frames(3)
	var her: Vector3 = g.watched()
	assert_false(g._sees(cam.global_position, her), "the wall is in the way")
	var shot: Array = []
	var took := 0.0
	while shot.is_empty() and took < 2.0:
		shot = g._follow_lens(DT)
		took += DT
	assert_lt(took, 0.45, "seen to at once")
	assert_eq(shot.size(), 2)
	assert_true(g._sees(shot[0], shot[1]), "nothing between: %s" % [shot])
	assert_false(g._in_wall(shot[0]), "nor in the wall itself")
	var n := 0
	for i in 120:
		shot = g._follow_lens(DT)
		n += 0 if not shot.is_empty() and g._sees(shot[0], shot[1]) and not g._in_wall(shot[0]) else 1
	assert_eq(n, 0, "and it stays so")


func test_your_own_camera_is_given_back_once_it_can_see_her() -> void:
	var g := _game(Vector3(0, 0, -6), Vector3(0, 0, 0))
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.global_position = Vector3(0, 2.5, 4)
	cam.make_current()
	var w := _wall(Vector3(0, 2, -3), Vector3(5, 4, 0.4))
	await wait_physics_frames(3)
	for i in 60:
		g._follow_lens(DT)
	assert_true(g._watching)
	w.global_position.y = -20.0
	await wait_physics_frames(3)
	for i in 120:
		g._follow_lens(DT)
	assert_false(g._watching)


func test_a_games_own_shot_goes_round_what_comes_between() -> void:
	var g := _game(Vector3.ZERO, Vector3(0, 0, 3))
	var at := Vector3(0, 3.0, 7)
	var to := Vector3(0, 0.6, 0)
	await wait_physics_frames(2)
	assert_almost_eq(g._clear_shot(g._play_sight, at, to, DT), at, Vector3.ONE * 0.01)
	_wall(Vector3(0, 2, 5), Vector3(3, 5, 0.4))
	await wait_physics_frames(3)
	var hid := 0.0
	var prev := at
	var jump := 0.0
	for i in 150:
		var p: Vector3 = g._clear_shot(g._play_sight, at, to, DT)
		assert_ne(p, Vector3.INF)
		hid += 0.0 if g._sees(p, to) else DT
		jump = maxf(jump, p.distance_to(prev))
		prev = p
	assert_lt(hid, 0.75, "hidden %.2f s in all" % hid)
	assert_true(g._sees(prev, to))
	assert_lt(jump, 1.6, "a glide, or a short cut past the wall: %.2f m" % jump)


func test_she_goes_round_a_wall_and_not_through_it() -> void:
	var g := _game(Vector3(0, 0, -6), Vector3(20, 0, 0))
	_wall(Vector3(0, 2, 0), Vector3(8, 4, 1.0))
	await wait_physics_frames(3)
	g.pony_to(Vector3(0, 0, 6), 3.0)
	var her: Her = g.pony
	for i in 900:
		g._road_on()
		her.go(DT)
		if not her.is_dashing():
			break
	assert_lt(GameScript.flat(her.global_position, Vector3(0, 0, 6)), 0.8, "she got there: %s" % her.global_position)
	for p in her.trail:
		assert_false(absf(p.x) < 4.0 and absf(p.z) < 0.5, "through the wall at %s" % p)


func test_the_way_round_costs_little() -> void:
	var g := _game(Vector3(0, 0, -6), Vector3(20, 0, 0))
	_wall(Vector3(0, 2, 0), Vector3(8, 4, 1.0))
	await wait_physics_frames(3)
	var from := Time.get_ticks_usec()
	g._road_about(Vector3(0, 0, -6), Vector3(0, 0, 6))
	gut.p("way round: %d us" % (Time.get_ticks_usec() - from))
	from = Time.get_ticks_usec()
	g._nearest_way(Vector3(0, 3, 7), Vector3(0, 1, -6), GameScript.Sight.OWN, Vector3(0, 1, 4))
	gut.p("nearest way: %d us" % (Time.get_ticks_usec() - from))
	from = Time.get_ticks_usec()
	for i in 100:
		g._sees(Vector3(0, 3, 7), Vector3(0, 1, -6))
	gut.p("one look: %.1f us" % ((Time.get_ticks_usec() - from) / 100.0))
	pass_test("measured")


## TRIXIE, PLAYED CLUMSILY: half a second late to everything, one wrong hat in the first act.
func _clumsy(tier: int) -> Array:
	var her: Node3D = PonyScene.instantiate()
	add_child_autofree(her)
	her.call("setup", load("res://data/ponies/trixie.tres"))
	her.set(&"trust_engaged", true)
	her.set(&"scene_hold", true)
	var you := CharacterBody3D.new()
	add_child_autofree(you)
	you.global_position = Vector3(0, 0, 8)
	var g := TrixieScript.new()
	g.pony = her
	g.player = you
	g.tier = tier
	add_child_autofree(g)
	var time := 0.0
	var late := 0.0
	var slipped := false
	while not g.won and time < 200.0:
		time += DT
		if fmod(time, 1.0) < DT:
			await get_tree().physics_frame
		g._process_game(DT, GameScript.flat(you.global_position, her.global_position))
		if g.waiting():
			# (It begins from 7 m now, not 14: she walks up.)
			you.global_position = you.global_position.move_toward(her.global_position, 3.2 * DT)
		if g.phase != &"play" or not g.can_act() and not g.big and g.state != &"pick":
			late = 0.0
			continue
		var wrong := not slipped and not g.big and g.found == 1
		var b: Dictionary = g.bot(not wrong)
		late += DT
		if late < 0.5:
			continue
		var to: Vector3 = b.get("to", Vector3.INF)
		if to != Vector3.INF:
			# (Slower than a gallop, and never quite straight.)
			var off := (to - you.global_position) * Vector3(1, 0, 1)
			you.global_position += off.limit_length(3.2 * DT)
		if bool(b.get("act", false)) and g.can_act():
			g.act()
			slipped = slipped or wrong
			late = -0.4
	return [time, g.misses, g.found]


func test_a_clumsy_player_wins_trixies_game() -> void:
	# (One picked wrong on purpose can turn out lucky: over the three games, not in each.)
	var wrong := 0
	for tier in 3:
		seed(11 + tier)
		var r: Array = await _clumsy(tier)
		gut.p("tier %d: %.0f s, %d misses" % [tier, r[0], r[1]])
		assert_between(r[0], 30.0, 110.0)
		wrong += int(r[1])
	assert_gt(wrong, 0, "a wrong hat is counted")
