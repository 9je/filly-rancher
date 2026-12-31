extends GutTest
## STANDING STILL IS NO CURE FOR SHAKING WHERE IT COSTS HER THE WAY (review of 80bcd677, 2026-12-31; owner: movement). The line behind one
## who walks goes at his pace, one sent past somebody gets there, one a game carries along is not held, and no spot of hers is in a wall.

const Rule := preload("res://systems/watch/rule_body.gd")


func _floor() -> void:
	_block(Vector3(0, -0.5, 0), Vector3(400, 1, 400), 0xFFFF)


func _block(at: Vector3, size: Vector3, layer: int) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	body.add_child(shape)
	body.collision_layer = layer
	add_child_autofree(body)
	body.position = at


func _pony(id: String, at: Vector3) -> Pony:
	var p: Pony = (load("res://actors/pony/pony.tscn") as PackedScene).instantiate()
	p.setup(load("res://data/ponies/%s.tres" % id))
	add_child_autofree(p)
	p.position = at
	return p


func _clip(p: Pony) -> String:
	return String((p.visuals.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).current_animation)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Two in the line, 2.7 and 5.2 m behind him, at a walk, a trot, a run and a sprint; and then he stops.
func test_the_line_keeps_the_pace_of_one_who_walks() -> void:
	_floor()
	var rows: Array = []
	var z := -60.0
	for pace: float in [1.5, 2.5, 4.5, 7.8]:
		var him := Node3D.new()
		add_child_autofree(him)
		him.position = Vector3(-40, 0, z)
		for back: float in [2.7, 5.2]:
			var p := _pony("lyra" if back < 3.0 else "bonbon", Vector3(-40.0 - back, 0.05, z))
			rows.append({"p": p, "him": him, "pace": pace, "back": back, "low": INF, "high": 0.0, "clips": 0, "was": "", "slow": 0})
		z += 30.0
	await wait_physics_frames(3)
	for r: Dictionary in rows:
		(r.p as Pony).start_following(r.him)
	for i in 540:
		for r: Dictionary in rows:
			if r.back < 3.0:
				(r.him as Node3D).position.x += float(r.pace) / 60.0
			(r.p as Pony).follow_point((r.him as Node3D).position - Vector3(r.back, 0, 0), r.pace)
		await get_tree().physics_frame
		if i < 120:
			continue
		for r: Dictionary in rows:
			var v := (r.p as Pony).get_ground_speed()
			r.low = minf(r.low, v)
			r.high = maxf(r.high, v)
			r.slow += int(v < float(r.pace) * 0.6)
			var c := _clip(r.p)
			r.clips += int(c != r.was and r.was != "")
			r.was = c
	for r: Dictionary in rows:
		var who := "%.1f m/s, %.1f m back" % [r.pace, r.back]
		gut.p("LINE %s: %.2f to %.2f m/s, %d ticks under 60 %%, %d clips" % [who, r.low, r.high, r.slow, r.clips])
		assert_gt(r.low, float(r.pace) * 0.8, who)
		assert_lt(r.high, float(r.pace) * 1.2 + 0.1, who)
		assert_lt(r.clips, 4, who)
	# He stops: they come up, and stand.
	for i in 240:
		for r: Dictionary in rows:
			(r.p as Pony).follow_point((r.him as Node3D).position - Vector3(r.back, 0, 0), 0.0)
		await get_tree().physics_frame
	for r: Dictionary in rows:
		assert_lt((r.p as Pony).get_ground_speed(), 0.05, "stands")
		assert_lt(_flat((r.p as Pony).position, (r.him as Node3D).position - Vector3(r.back, 0, 0)), 1.2, "at her place")


## The same behind one who goes round in a circle 5 m across, and turns about on the spot: no surge, no standing, no running to and fro.
func test_the_line_goes_round_with_him() -> void:
	_floor()
	var him := Node3D.new()
	add_child_autofree(him)
	var trail: Array[Vector3] = []
	var pace := 3.0
	var a := 0.0
	for k in 200:
		trail.append(Vector3(5.0 * cos(-0.01 * k), 0, 5.0 * sin(-0.01 * k)))
	var two: Array = [_pony("lyra", trail[54]), _pony("bonbon", trail[104])]
	await wait_physics_frames(3)
	for p: Pony in two:
		p.start_following(him)
	var low := INF
	var high := 0.0
	var clips := 0
	var was := ["", ""]
	for i in 480:
		a += pace / 60.0 / 5.0
		him.position = Vector3(5.0 * cos(a), 0, 5.0 * sin(a))
		for k in 2:
			var b: float = a - [0.54, 1.04][k]
			(two[k] as Pony).follow_point(Vector3(5.0 * cos(b), 0, 5.0 * sin(b)), pace)
		await get_tree().physics_frame
		if i < 120:
			continue
		for k in 2:
			var v := (two[k] as Pony).get_ground_speed()
			low = minf(low, v)
			high = maxf(high, v)
			var c := _clip(two[k])
			clips += int(c != was[k] and was[k] != "")
			was[k] = c
	gut.p("ROUND %.2f to %.2f m/s, %d clips" % [low, high, clips])
	assert_gt(low, pace * 0.75)
	assert_lt(high, pace * 1.3)
	assert_lt(clips, 5)


## An apple 0.7 m behind somepony, or you, who stands there: sent once, and sent again each time she stops (encounters.gd, the Glutton).
func test_she_gets_to_a_place_beside_somebody() -> void:
	_floor()
	var i := 0
	for row: Array in [[Vector3(0.7, 0, 0), false, false], [Vector3(0.7, 0, 0), true, false], [Vector3(0.7, 0, 0), false, true], [Vector3(0.7, 0, 0), true, true],
			[Vector3(-0.9, 0, 0.9), false, false], [Vector3(0, 0, 1.1), true, true]]:
		var way: Vector3 = row[0]
		var again: bool = row[1]
		var z := i * 25.0
		if row[2]:
			var you: CharacterBody3D = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
			add_child_autofree(you)
			you.global_position = Vector3(6, 0.05, z)
		else:
			var other := _pony("bonbon", Vector3(6, 0.05, z))
			other.scene_hold = true
			other.trust_engaged = true
			await wait_physics_frames(3)
			other.face(Vector3(-1, 0, 0))
		var p := _pony("pinkiepie", Vector3(0, 0.05, z))
		p.scene_hold = true
		p.trust_engaged = true
		await wait_physics_frames(5)
		var spot := Vector3(6, 0, z) + way
		var got := -1
		var near := INF
		p.dash_to(spot, 2.6)
		for t in 720:
			if again and not p.is_dashing():
				p.dash_to(spot, 2.6)
			await get_tree().physics_frame
			near = minf(near, _flat(p.position, spot))
			if near <= 0.9:
				got = t
				break
		gut.p("BESIDE %s %s %s: there after %d ticks, nearest %.2f" % [way, "you" if row[2] else "a pony", "again" if again else "once", got, near])
		assert_between(got, 1, 480, "%s: 0.9 m from it" % [row])
		i += 1


## Rainbow Dash's lap (char_games/rainbowdash.gd _fly): the game sends her on every tick and carries her itself, past one beside the lane.
func test_carried_past_somepony_she_goes_on_running() -> void:
	_floor()
	var other := _pony("bonbon", Vector3(6, 0.05, 0.6))
	other.scene_hold = true
	other.trust_engaged = true
	var p := _pony("rainbowdash", Vector3(0, 0.05, 0))
	p.scene_hold = true
	p.trust_engaged = true
	await wait_physics_frames(5)
	var stood := {}
	var slow := 0
	for t in 150:
		var to := Vector3(minf(t * 6.0 / 60.0, 15.0), 0, 0)
		p.dash_to(to + Vector3(2.5, 0, 0), 6.0)
		var at := p.global_position.lerp(to, 1.0 - exp(-9.0 / 60.0))
		p.global_position = Vector3(at.x, p.global_position.y, at.z)
		await get_tree().physics_frame
		if t > 20 and t < 145:
			var c := _clip(p)
			if c in ["idle", "halt", "look"]:
				stood[c] = int(stood.get(c, 0)) + 1
			slow += int(Vector2(p.velocity.x, p.velocity.z).length() < 0.5)
	gut.p("LAP standing clips %s, ticks held %d" % [stood, slow])
	assert_eq(stood, {}, "no standing clip while she is carried along")


## You stand 1 m from a wall with your back to it: the place in the line behind you is in the wall, or past it.
func test_her_place_is_not_in_a_wall() -> void:
	_floor()
	_block(Vector3(-1.4, 1.5, 0), Vector3(0.6, 3, 40), 2)
	var him := Node3D.new()
	add_child_autofree(him)
	var p := _pony("lyra", Vector3(4, 0.05, 1.5))
	await wait_physics_frames(5)
	p.start_following(him)
	var r := Rule.new()
	var w := {}
	var most := 0
	var pushing := 0
	for t in 600:
		p.follow_point(Vector3(-0.8, 0, 0.0), 0.0)
		await get_tree().physics_frame
		if t < 300:
			continue
		r.set("_t", t / 60.0)
		most = maxi(most, r.call("_to_and_fro", w, "x", p.position.x, 0.004, false))
		most = maxi(most, r.call("_to_and_fro", w, "z", p.position.z, 0.004, false))
		pushing += int(p.is_on_wall() and _clip(p) not in ["idle", "look"])
	gut.p("WALL at %s, to and fro %d, walking at it %d of 300 ticks" % [p.position, most, pushing])
	assert_gt(p.position.x, -1.1, "on your side of it")
	assert_lt(pushing, 10, "she does not walk at the wall")
	assert_lt(most, Rule.SHAKES)
