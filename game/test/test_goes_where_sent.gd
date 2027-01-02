extends GutTest
## STANDING STILL IS NO CURE FOR SHAKING WHERE IT COSTS HER THE WAY (review of 80bcd677, 2026-12-31; owner: movement). The line behind one
## who walks goes at his pace, one sent past somebody gets there, one a game carries along is not held, and no spot of hers is in a wall.

const Rule := preload("res://systems/watch/rule_body.gd")


const Faster := preload("res://test/faster.gd")
var _clock := []


func before_all() -> void:
	_clock = Faster.start()


func after_all() -> void:
	Faster.stop(_clock)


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
		var off := _flat((r.p as Pony).position, (r.him as Node3D).position - Vector3(r.back, 0, 0))
		assert_lt(off, 1.2, "at her place, %.1f m/s, %.1f m back" % [r.pace, r.back])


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
	p.collision_mask = preload("res://world/collision_layers.gd").PONY_WALKABLE # (As the line has them.)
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


# --- the second review, of 9a48f6f5 (2026-12-31) ------------------------------------------------------------------------------------

func _you(at: Vector3) -> CharacterBody3D:
	var you: CharacterBody3D = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
	add_child_autofree(you)
	you.global_position = at
	return you


## Sent 12 m, to where you stand, with somepony in the way after 4: round her, and up to you.
func test_somepony_on_the_way_does_not_end_it() -> void:
	_floor()
	var i := 0
	for again: bool in [false, true]:
		var z := 30.0 * i
		i += 1
		_you(Vector3(12, 0.05, z))
		var other := _pony("bonbon", Vector3(4, 0.05, z))
		other.scene_hold = true
		other.trust_engaged = true
		var p := _pony("pinkiepie", Vector3(0, 0.05, z))
		p.scene_hold = true
		p.trust_engaged = true
		await wait_physics_frames(5)
		p.dash_to(Vector3(12, 0, z), 2.6)
		for t in 900:
			if again and not p.is_dashing():
				p.dash_to(Vector3(12, 0, z), 2.6)
			await get_tree().physics_frame
		var left := _flat(p.position, Vector3(12, 0, z))
		gut.p("ON THE WAY %s: %.2f m short" % ["again" if again else "once", left])
		assert_lt(left, 1.8, "she comes to you")


## An apple near your hooves (encounters.gd buck_eat): there is 0.9 m from it, and she is sent again each time she stops.
func test_the_apple_at_your_hooves() -> void:
	_floor()
	var tries: Array = []
	var k := 0
	for far: float in [0.0, 0.1, 0.2, 0.35, 0.6, 0.8, 1.1]:
		for a in 6:
			var c := Vector3((k % 6) * 25.0, 0.05, floorf(k / 6.0) * 25.0)
			k += 1
			_you(c).rotation.y = a * 1.3
			var way := Vector3(far, 0, 0).rotated(Vector3.UP, a * TAU / 6.0)
			var p := _pony("applejack", c + Vector3(0, 0, 6))
			p.trust_engaged = true
			tries.append({"p": p, "spot": c * Vector3(1, 0, 1) + way, "far": far, "got": -1})
	await wait_physics_frames(5)
	for t in 900:
		for r: Dictionary in tries:
			var p: Pony = r.p
			if r.got >= 0:
				continue
			if _flat(p.position, r.spot) <= 0.9:
				r.got = t
			elif not p.is_dashing():
				p.scene_hold = false
				p.dash_to(r.spot, 2.6)
		await get_tree().physics_frame
	for far: float in [0.0, 0.1, 0.2, 0.35, 0.6, 0.8, 1.1]:
		var here := tries.filter(func(r: Dictionary) -> bool: return r.far == far)
		var got := here.filter(func(r: Dictionary) -> bool: return r.got >= 0)
		gut.p("APPLE %.2f m from you: %d of %d, after %s ticks" % [far, got.size(), here.size(), here.map(func(r: Dictionary) -> int: return r.got)])
		# (Right between your hooves one of six may miss it.)
		assert_gte(got.size(), here.size() - int(far < 0.3), "%.2f m" % far)


class Him extends Node3D:
	var pace := 0.0
	func get_ground_speed() -> float:
		return pace


## Five behind you through a gap in a wall and back, some of them still on their way in as you turn, and you stop: each comes to her place in
## the line, and stands. (A place of somebody's may be the doorway itself, and then nopony gets by her: nearly all, not all.)
func test_five_through_a_doorway_and_back() -> void:
	_floor()
	var runs: Array = []
	for there: float in [-14.0, -11.0, -9.0, -6.0]:
		for back: float in [5.0, 9.0]:
			for pace: float in [3.0, 4.5]:
				var z := runs.size() * 24.0 - 190.0
				for side: float in [-1.0, 1.0]:
					_block(Vector3(0, 1.5, z + side * 5.7), Vector3(0.4, 3, 10), 2)
				var him := Him.new()
				add_child_autofree(him)
				him.position = Vector3(6, 0, z)
				var host := Node3D.new()
				add_child_autofree(host)
				var bag := Storage.new(5)
				var line: FollowerLine = add_child_autofree((load("res://actors/player/follower_line.gd") as Script).new())
				line.bind(him, bag, host)
				for id: StringName in [&"lyra", &"bonbon", &"applejack", &"octavia", &"derpyhooves"]:
					bag.store(PonyInstance.create(id))
				line.sync()
				runs.append({"line": line, "him": him, "legs": [Vector3(there, 0, z), Vector3(back, 0, z)], "pace": pace, "stood": 0, "of": [there, back, pace], "w": {}, "most": 0})
	await wait_physics_frames(30)
	var r := Rule.new()
	for t in 1560:
		for u: Dictionary in runs:
			var him: Him = u.him
			him.pace = u.pace if not (u.legs as Array).is_empty() else 0.0
			if him.pace > 0.0:
				him.position = him.position.move_toward(u.legs[0], him.pace / 60.0)
				if _flat(him.position, u.legs[0]) < 0.01:
					(u.legs as Array).pop_front()
				continue
			u.stood += 1
			if u.stood == 600:
				u["at10"] = _off(u.line)
			if u.stood > 420 and u.stood < 600:
				r.set("_t", t / 60.0)
				for b: Node3D in (u.line as FollowerLine).bodies():
					u.most = maxi(u.most, r.call("_to_and_fro", u.w, "x%s" % b.name, b.position.x, 0.004, false))
					u.most = maxi(u.most, r.call("_to_and_fro", u.w, "yaw%s" % b.name, (b as Pony).visuals.rotation.y, 0.01, true))
		await get_tree().physics_frame
	var away := 0
	var shook := 0
	for u: Dictionary in runs:
		gut.p("DOORWAY %s: off their places 10 s after you stop %s, to and fro %d" % [u.of, u.at10, u.most])
		away += (u.at10 as Array).filter(func(d: float) -> bool: return d > 1.2).size()
		shook += int(u.most >= Rule.SHAKES)
	gut.p("DOORWAY %d of %d away from their places, %d runs shake" % [away, runs.size() * 5, shook])
	assert_lt(away, 3, "at their places")
	assert_eq(shook, 0)


## (From where she means to stand: her place in the row, or the one she has traded it for.)
func _off(line: FollowerLine) -> Array:
	var out: Array = []
	for b: Node3D in line.bodies():
		out.append(snappedf(_flat(b.global_position, b.get("_follow_goal")), 0.01))
	return out


func _five(at: Vector3) -> Dictionary:
	var him := Him.new()
	add_child_autofree(him)
	him.position = at
	var host := Node3D.new()
	add_child_autofree(host)
	var bag := Storage.new(5)
	var line: FollowerLine = add_child_autofree(FollowerLine.new())
	line.bind(him, bag, host)
	for id: StringName in [&"lyra", &"bonbon", &"applejack", &"octavia", &"derpyhooves"]:
		bag.store(PonyInstance.create(id))
	line.sync()
	return {"him": him, "line": line}


## You turn back on your own trail and stop: the places along it lay on one another, everypony had to go through somepony, and none had room to
## turn (28 stops of 42 left one behind for good, scenes/test/knot_probe.gd --tight). Each has a place of her own, stands on it, and stays.
func test_you_turn_back_and_nopony_is_left_behind() -> void:
	_floor()
	var runs: Array = []
	for there: float in [3.0, 4.5, 6.0]:
		for turn: float in [2.4, 2.8, PI]:
			var c := Vector3((runs.size() % 3) * 50.0 - 50.0, 0, floorf(runs.size() / 3.0) * 50.0 - 50.0)
			var u := _five(c)
			var a := c + Vector3(there, 0, 0)
			var b := a + Vector3(there + 1.0, 0, 0).rotated(Vector3.UP, turn)
			u["legs"] = [a, b, b + Vector3(there, 0, 0).rotated(Vector3.UP, 0.4)]
			u["of"] = [there, turn]
			u["stood"] = 0
			runs.append(u)
	await wait_physics_frames(30)
	var late := 0
	var had := {}
	for t in 900:
		for u: Dictionary in runs:
			var him: Him = u.him
			him.pace = 4.5 if not (u.legs as Array).is_empty() else 0.0
			if him.pace > 0.0:
				him.position = him.position.move_toward(u.legs[0], him.pace / 60.0)
				if _flat(him.position, u.legs[0]) < 0.01:
					(u.legs as Array).pop_front()
				continue
			u.stood += 1
			if u.stood > 420:
				for b: Node3D in (u.line as FollowerLine).bodies():
					var goal: Vector3 = b.get("_follow_goal")
					late += int(had.has(b) and _flat(had[b], goal) > 0.3)
					had[b] = goal
		await get_tree().physics_frame
	var left := 0
	var on_one := 0
	for u: Dictionary in runs:
		var off := _off(u.line)
		gut.p("TURNED BACK %s: off their places %s" % [u.of, off])
		left += off.filter(func(d: float) -> bool: return d > 1.5).size()
		var goals := (u.line as FollowerLine).bodies().map(func(b: Node3D) -> Vector3: return b.get("_follow_goal"))
		for i in goals.size():
			for j in i:
				on_one += int(_flat(goals[i], goals[j]) < 1.3)
	gut.p("TURNED BACK %d of %d left behind, %d pairs of places on one another, %d changed late" % [left, runs.size() * 5, on_one, late])
	assert_lt(left, 2, "nopony left behind")
	assert_eq(on_one, 0, "a place each")
	assert_eq(late, 0, "and no trading to and fro")


## Told to wait after they have traded places, each waits where she stands, whoever walks off.
func test_told_to_wait_nopony_goes_to_anothers_place() -> void:
	_floor()
	var u := _five(Vector3.ZERO)
	await wait_physics_frames(60)
	var five := (u.line as FollowerLine).bodies()
	five[0].set("_takes", five[4])
	five[4].set("_takes", five[0])
	(u.line as FollowerLine).waiting = true
	await wait_physics_frames(2)
	var stood := five.map(func(b: Node3D) -> Vector3: return b.global_position)
	(u.him as Him).pace = 2.0
	for t in 180:
		(u.him as Him).position.x += 2.0 / 60.0
		await get_tree().physics_frame
	for i in 5:
		assert_lt(_flat(five[i].global_position, stood[i]), 0.5, "she waits")


## Three have traded round and one of them goes, while you walk: each of the rest has a place to herself (review of 3fe63fa1: whoever had taken
## hers fell back on her own, where somepony else already ran).
func test_one_leaves_and_no_two_run_for_one_place() -> void:
	_floor()
	var u := _five(Vector3.ZERO)
	var him: Him = u.him
	him.pace = 4.5
	for t in 120:
		him.position.x += 4.5 / 60.0
		await get_tree().physics_frame
	var five := (u.line as FollowerLine).bodies()
	five[0].set("_takes", five[1])
	five[1].set("_takes", five[2])
	five[2].set("_takes", five[0])
	(five[2] as Pony).stop_following()
	var on_one := 0
	for t in 30:
		him.position.x += 4.5 / 60.0
		await get_tree().physics_frame
		# (Out of the line she is told nothing more; the line here still holds her body, so she is sent off again.)
		(five[2] as Pony).stop_following()
		if t < 5:
			continue
		var goals: Array = []
		for i in [0, 1, 3, 4]:
			goals.append((five[i] as Pony)._my_place())
		for i in goals.size():
			for j in i:
				on_one += int(_flat(goals[i], goals[j]) < 1.0)
	assert_eq(on_one, 0, "a place each")


## Her place is past a long wall and there is no way to it: she looks for one a while, and does not swing to and fro at it.
func test_a_place_past_a_wall_does_not_have_her_swinging() -> void:
	_floor()
	_block(Vector3(-1.4, 1.5, 0), Vector3(0.6, 3, 60), 2)
	var him := Node3D.new()
	add_child_autofree(him)
	var p := _pony("lyra", Vector3(4, 0.05, 1.5))
	p.collision_mask = preload("res://world/collision_layers.gd").PONY_WALKABLE # (As the line has them.)
	await wait_physics_frames(5)
	p.start_following(him)
	var r := Rule.new()
	var w := {}
	var most := 0
	var walks := 0
	for t in 1200:
		p.follow_point(Vector3(-3.5, 0, 0.5), 0.0)
		await get_tree().physics_frame
		r.set("_t", t / 60.0)
		most = maxi(most, r.call("_to_and_fro", w, "x", p.position.x, 0.004, false))
		most = maxi(most, r.call("_to_and_fro", w, "z", p.position.z, 0.004, false))
		most = maxi(most, r.call("_to_and_fro", w, "yaw", p.visuals.rotation.y, 0.01, true))
		walks += int(p.get_ground_speed() > 0.3)
	gut.p("PAST A WALL to and fro %d, walking %d of 1200 ticks, at %s" % [most, walks, p.position])
	assert_gt(p.position.x, -1.1, "she is not through it")
	assert_lt(most, Rule.SHAKES)


## At the lake (scenes/test/line_gate.gd) one ran on the spot 1.4 m from her place: three ticks on, and set back 0.1 m, 41 times to and fro in
## a second and a half. Nothing touches her there and it is no wall. Whatever it is that sets her back: she leaves it.
func test_set_back_at_a_line_she_does_not_run_on_the_spot() -> void:
	_floor()
	var him := Node3D.new()
	add_child_autofree(him)
	him.position = Vector3(3, 0, 0)
	var p := _pony("lyra", Vector3(4, 0.05, 1.5))
	p.collision_mask = preload("res://world/collision_layers.gd").PONY_WALKABLE
	await wait_physics_frames(5)
	p.start_following(him)
	var r := Rule.new()
	var w := {}
	var most := 0
	for t in 1200:
		p.follow_point(Vector3(-2.5, 0, 0.5), 0.0)
		await get_tree().physics_frame
		if p.position.x < -1.0:
			p.position.x += 0.1
		r.set("_t", t / 60.0)
		most = maxi(most, r.call("_to_and_fro", w, "x", p.position.x, 0.004, false))
		most = maxi(most, r.call("_to_and_fro", w, "yaw", p.visuals.rotation.y, 0.01, true))
	gut.p("SET BACK to and fro %d" % most)
	assert_lt(most, Rule.SHAKES)


## YOU WENT ON AND SHE WAITS BY THE PENS (follower_line.gd home_at; the soak and human_days.gd, 2027-01-02): she had followed you, was pushed on
## the way you had last gone, half a meter from her place, and turned back to it, for as long as you were away.
func test_gone_ahead_to_wait_she_stands_there() -> void:
	_floor()
	var him := Node3D.new()
	add_child_autofree(him)
	var p := _pony("lyra", Vector3(0, 0.05, 2.5))
	await wait_physics_frames(5)
	p.start_following(him)
	for t in 120:
		him.position.x = t * 0.05
		p.follow_point(him.position + Vector3(-2.5, 0, 0), 3.0)
		await get_tree().physics_frame
	him.position = Vector3(60, 0, 0)
	var r := Rule.new()
	var w := {}
	var most := 0
	var moved := 0
	var home := p.position + Vector3(-4, 0, 3) * Vector3(1, 0, 1)
	for t in 900:
		p.follow_point(Vector3(home.x, 0, home.z), 3.0, true)
		await get_tree().physics_frame
		if t > 400:
			r.set("_t", t / 60.0)
			most = maxi(most, r.call("_to_and_fro", w, "yaw", p.visuals.rotation.y, 0.006, true))
			moved += int(p.get_ground_speed() > 0.05)
	assert_lt(Vector2(p.position.x - home.x, p.position.z - home.z).length(), 0.6, "she is there")
	assert_eq(moved, 0, "and stands")
	assert_lt(most, 3)
