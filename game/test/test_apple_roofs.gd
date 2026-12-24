extends GutTest
## THE ROOFS (world/apple_chase.gd), run with the real player body on the real cars. Owner 2026-12-24: "The
## train is a bit hard to navigate even with the exterior not always hitting you."

const Town := preload("res://world/appleloosa.gd")
const Line := preload("res://world/apple_line.gd")
const Story := preload("res://world/apple_story.gd")
const Chase := preload("res://world/apple_chase.gd")
const KEYS: Array[StringName] = [&"move_forward", &"move_left", &"move_right", &"jump"]

var town: Node3D
var story: Node3D
var chase: Node3D
var line: Node3D
var player: CharacterBody3D


class FakeRanch extends Node3D:
	var player: CharacterBody3D
	func _palace_fade_to(_a: float, _s: float) -> void:
		await get_tree().physics_frame
	func _place_player(at: Vector3, yaw: float) -> void:
		player.global_position = at
		player.velocity = Vector3.ZERO
		player.call("face", yaw)
	func _toast(_t: String) -> void:
		pass


func before_all() -> void:
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	Engine.max_physics_steps_per_frame = 16
	var ranch := FakeRanch.new()
	add_child(ranch)
	player = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
	add_child(player)
	player.collision_mask = preload("res://world/collision_layers.gd").WORLD
	ranch.player = player
	town = Town.new()
	line = Line.new()
	add_child(line)
	story = Story.new()
	add_child(story)
	story.set_process(false)
	town.set("ranch", ranch)
	town.set("line", line)
	town.set("story", story)
	for k: String in ["town", "ranch", "player"]:
		story.set(k, {"town": town, "ranch": ranch, "player": player}[k])
	var fr := Node3D.new()
	story.add_child(fr)
	story.set("freight", fr)
	for i in Story.CARS.size():
		story.call("_car", i)
	chase = Chase.new()
	story.add_child(chase)
	story.set("chase", chase)
	chase.call("setup", story)
	for f: Callable in chase.call("pieces"):
		f.call()
	for c: Node3D in story.get("cars"):
		story.call("_hard", c, true)


func after_all() -> void:
	let_go()
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8
	for n: Node in [story, line, player.get_parent().get_child(0), player]:
		if is_instance_valid(n) and n != self:
			n.queue_free()
	town.free()


func let_go() -> void:
	for k in KEYS:
		Input.action_release(k)


## A hoof's way along the train: forward held, looking `aim` radians off it, a jump `early` metres before
## each lip. Stops at x >= `to`. Returns how often she came off.
func go(from_car: int, to: float, aim: float, early: float, hazards := false, limit := 40.0) -> Dictionary:
	let_go()
	chase.call("_clear")
	chase.set("_down", false)
	chase.set("_pulled", false)
	chase.set("_next", 2.5 if hazards else 1e9)
	chase.call("_set_car", from_car)
	line.set("v", 14.0)
	story.set("mode", "roofs")
	story.set("_busy", false)
	player.set_physics_process(true)
	chase.call("_put_on", from_car)
	for k in 20:
		await get_tree().physics_frame
	var falls := 0
	var was := false
	var t := 0.0
	var stuck := 0.0
	var where: Array = []
	var rig: Node = player.get_node("CameraPivot/CameraRig")
	Input.action_press(&"move_forward")
	while player.global_position.x < to and t < limit:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		var p := player.global_position
		var down: bool = chase.get("_down")
		if down and not was:
			falls += 1
			where.append("%.1f" % (p.x / 10.4))
		was = down
		# Swinging from one side to the other as a hand on a mouse does.
		rig.call("reset_look", -PI * 0.5 + aim * sin(t * 1.3) - 0.12 * clampf(-p.z, -1.0, 1.0))
		var i := roundi(p.x / 10.4)
		var q := p.x - i * 10.4
		var jump: bool = q > 4.4 - early and q < 4.6
		stuck = stuck + 1.0 / 60.0 if absf(player.velocity.x) < 0.3 else 0.0
		if stuck > 0.3:
			jump = true
		if jump and player.is_on_floor():
			Input.action_press(&"jump")
		else:
			Input.action_release(&"jump")
	let_go()
	return {"falls": falls, "t": t, "x": player.global_position.x, "where": where}


func fall_top(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 8, z), Vector3(x, 0, z), 2)
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if not hit.is_empty() else -1.0


func test_every_car_is_one_wide_way_and_every_step_the_same_easy_hop() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	for i in Chase.HERS + 1:
		var top: float = chase.call("top_of", i)
		for x: float in [-4.25, -3.0, -1.5, 0.0, 1.5, 3.0, 4.25]:
			for z: float in [-1.15, 0.0, 1.15]:
				assert_almost_eq(fall_top(i * Chase.PITCH + x, z), top, 0.12, "car %d at %.1f, %.1f" % [i, x, z])
	# What a jump from a plain run covers, up to the highest step there is.
	var g: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	var up := sqrt(2.0 * g * 0.9)
	for i in Chase.HERS:
		var step: float = float(chase.call("top_of", i + 1)) - float(chase.call("top_of", i))
		assert_lt(absf(step), 0.2, "step to car %d" % (i + 1))
		var reach := 5.2 * (up + sqrt(up * up - 2.0 * g * step)) / g
		assert_gt(reach, Chase.GAP * 2.2, "hop to car %d" % (i + 1))


func test_she_gets_there_however_she_wobbles() -> void:
	for a: Array in [[0.35, 0.9, true], [0.5, 1.2, false], [0.35, 1.8, true]]:
		player.set("sprint_on", a[2])
		var r := await go(0, 103.0, a[0], a[1])
		assert_eq(r.falls, 0, str(r))
		assert_gt(r.x, 102.9, str(r))


func test_a_jump_forgotten_is_a_scrabble_not_a_fall() -> void:
	for sprint in [true, false]:
		player.set("sprint_on", sprint)
		var r := await go(0, 103.0, 0.0, -9.0)
		assert_eq(r.falls, 0, str(r))
		assert_lt(r.t, 34.0, str(r))


func test_a_push_over_the_side_goes_off_and_comes_back_where_she_was() -> void:
	for car: int in [1, 2, 4]:
		await go(car, -1e9, 0.0, 0.0)
		player.global_position.x = car * Chase.PITCH + 1.0
		player.get_node("CameraPivot/CameraRig").call("reset_look", -PI * 0.5)
		Input.action_press(&"move_right")
		var t := 0.0
		while not bool(chase.get("_down")) and t < 4.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
		let_go()
		gut.p("off car %d after %.2f s at %s v %s" % [car, t, player.global_position, player.velocity])
		assert_between(t, 0.5, 3.0, "car %d" % car)
		for k in 30:
			await get_tree().physics_frame
		assert_eq(chase.get("_car_now"), car)
		assert_almost_eq(player.global_position.x, car * Chase.PITCH + 1.0, 1.0)
		assert_gt(player.global_position.y, 3.5)


func test_what_hits_her_leaves_her_on_a_roof() -> void:
	player.set("sprint_on", true)
	var before: int = chase.get("hits")
	var r := await go(0, 103.0, 0.0, 0.9, true)
	gut.p("run with everything over the roofs, dodging nothing: %s, hits %d" % [r, int(chase.get("hits")) - before])
	assert_gt(int(chase.get("hits")), before + 2)
	assert_eq(r.falls, 0, str(r))
	assert_gt(r.x, 102.9)
	for k in 1100:
		var x := k * 0.1
		for way: float in [-1.0, 1.0]:
			var to: float = Chase._landing(x, way)
			assert_true(absf(to - roundi(to / Chase.PITCH) * Chase.PITCH) <= 3.81, "%.1f to %.1f" % [x, to])


## One bar or spout goes over her at `fps`; was she hit? `path` gives where she is at a time.
func pass_over(fps: int, arm: bool, side: float, start: float, path: Callable) -> bool:
	chase.call("_clear")
	chase.set("_was_p", Vector3.INF)
	chase.set("_mercy", 0.0)
	chase.set("_down", false)
	line.set("v", 14.0)
	chase.call("_bring", arm, side, start)
	var before: int = chase.get("hits")
	for k in int(fps * 3.4):
		# As in the game: her body moves on the physics' ticks, whatever is drawn.
		chase.call("_sweep", 1.0 / fps, path.call(floorf(k * 60.0 / fps) / 60.0))
	chase.call("_clear")
	return int(chase.get("hits")) > before


func test_it_hits_when_it_touches_and_not_when_it_does_not_at_any_frame_rate() -> void:
	chase.set_process(false)
	chase.set_physics_process(false)
	player.set_physics_process(false)
	var wrong := {}
	for fps: int in [30, 60, 144]:
		for v: float in [0.0, 5.2, 7.8, -5.2]:
			for n in 12:
				var start := 24.0 + n * 0.0713
				var meets := start / (14.0 + v)
				for y: float in [3.66, 3.82]:
					var on := func(t: float) -> Vector3: return Vector3(v * t, y, 0.9)
					var clear := func(t: float) -> Vector3: return Vector3(v * t, y, -0.9)
					# A jump whose top is where they meet, and one far too early.
					var hop := func(t: float) -> Vector3: return Vector3(v * t, y + maxf(0.0, 0.9 - 4.9 * pow(t - meets, 2.0)), 0.0)
					var early := func(t: float) -> Vector3: return Vector3(v * t, y + maxf(0.0, 0.9 - 4.9 * pow(t - meets + 0.6, 2.0)), 0.0)
					for row: Array in [["bar, walking", true, 1.0, on, true], ["bar, jumped", true, 1.0, hop, false], ["bar, jumped early", true, 1.0, early, true],
							["spout, under it", false, 1.0, on, true], ["spout, jumped", false, 1.0, func(t: float) -> Vector3: return (hop.call(t) as Vector3) + Vector3(0, 0, 0.9), true],
							["spout, other half", false, 1.0, clear, false], ["spout turned, under it", false, -1.0, clear, true], ["spout turned, other half", false, -1.0, on, false]]:
						if pass_over(fps, row[1], row[2], start, row[3]) != row[4]:
							wrong["%s at %d" % [row[0], fps]] = int(wrong.get("%s at %d" % [row[0], fps], 0)) + 1
	assert_eq(wrong, {})
	chase.set_process(true)
	chase.set_physics_process(true)


func test_the_boxes_are_what_is_drawn() -> void:
	for row: Array in [[&"ap_arm", Chase.BAR], [&"ap_crane", Chase.SPOUT]]:
		var n := preload("res://world/game_props.gd").make(row[0])
		add_child_autofree(n)
		var pts: Array[Vector3] = []
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for v in mi.mesh.get_faces():
				pts.append(mi.global_transform * v)
		for box: Array in row[1]:
			var a: Vector3 = box[0] - box[1]
			var b: Vector3 = box[0] + box[1]
			# Over the roofs only: posts stand beside the train.
			var lo := Vector3.INF
			var hi := -Vector3.INF
			for v in pts:
				if absf(v.z - box[0].z) < box[1].z * 0.7 and absf(v.z) < 2.6 and v.y > 3.85:
					lo = lo.min(v)
					hi = hi.max(v)
			assert_almost_eq(a.y, lo.y, 0.16, "%s foot" % row[0])
			assert_almost_eq(a.x, lo.x, 0.16, "%s side" % row[0])


func test_steam_is_the_same_at_any_frame_rate() -> void:
	chase.set_process(false)
	for fps: int in [30, 60, 144]:
		for jump: float in [0.0, 0.8]:
			var got := []
			for from: float in [0.4, 1.9]:
				chase.set("_vent_t", from)
				chase.set("_mercy", 0.0)
				chase.set("_down", false)
				var before: int = chase.get("hits")
				# Across the valve at a run, in the air or not, in a third of a second.
				for k in int(fps * 0.6):
					chase.call("_steam", 1.0 / fps, Vector3(3 * Chase.PITCH + Chase.VENT_X - 2.0 + 5.2 * k / fps, 3.82 + jump, 0))
				got.append(int(chase.get("hits")) > before)
			assert_eq(got, [true, false], "%d fps, up %.1f" % [fps, jump])
	chase.set_process(true)
