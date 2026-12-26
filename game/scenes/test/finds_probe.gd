extends "res://scenes/test/crusade_probe.gd"
## EIGHT SCENES TO COME ACROSS (world/show_finds.gd), on the real ranch with the real keys, by somepony whose hooves are late.
##   -- --job=tank[,phoenix..|all] [--frames=<abs dir> --every=1] [--sent=pinkiepie,fluttershy] [--won (the tank is home)]
##      [--loose (lets go of E in the stare)] [--hop (a jump cuts the flight short)] [--early (lets go of the wheel as soon as she may)]
## FINDS .. lines, then CRUSADE_DONE; "BAD" is a failure.
const EVERY: Array[String] = ["tank", "phoenix", "night", "apples", "sponges", "barrel", "stare", "dizzy", "bats", "glass"]
var f: Node3D
var _filming := false


func frame() -> void:
	await process_frame
	var dt := root.get_process_delta_time()
	_t += dt
	if f != null and f.is_processing():
		_us.append(f.get("us"))
	var dir := arg("frames")
	if dir != "" and _filming:
		_shot_t += dt
		if _shot_t >= float(arg("every", "1.0")):
			_shot_t = 0.0
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % _shot), 0.85)
			_shot += 1


func one(id: String, _day: int) -> void:
	if id not in EVERY:
		for k in EVERY:
			await one(k, _day)
		ranch.set("_interactive", false)
		return
	if not bool(ranch.get("_interactive")):
		return
	let_go()
	_filming = false
	if f == null:
		await wait(12.0)
	f = (ranch.call("odd_things") as Object).get("finds")
	var night := id == "bats"
	if arg("won") != "":
		story.call("set_var", "tank_day", 0)
	(ranch.get("_world") as Object).call("set_elapsed", 9 * 1200.0 + (980.0 if night else 300.0))
	var c: Vector2 = f.AT[id]
	var at: Vector3 = f.call("g", c)
	var yaw: float = f.YAW[id]
	var from := at + Vector3(sin(yaw + 0.35), 0, cos(yaw + 0.35)) * (9.0 if id != "dizzy" else 11.0)
	if id == "tank":
		from = at + Vector3(7.0, 0, 3.0)
	if id == "night":
		from = at + Vector3(sin(yaw), 0, cos(yaw)) * 10.2
	put(f.call("g", Vector2(from.x, from.z)), at)
	var t := 0.0
	while not (f.get("up") as Dictionary).has(id) and t < 25.0:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await frame()
		t += root.get_process_delta_time()
	if not (f.get("up") as Dictionary).has(id):
		bad("%s is not there: phase %s near %.1f" % [id, f.get("_phase"), f.call("far", at)])
		return
	at = f.call("place", id)
	if night:
		var n: Node3D = f.get("up")[id]
		at = n.global_position
		from = at + n.global_basis.z * 8.0 + n.global_basis.x * 2.0
		put(f.call("g", Vector2(from.x, from.z)), at)
	print("FINDS %s stands after %.1f s, put up in %.1f ms; solid round it %s" % [id, t, float((f.get("stood_us") as Dictionary).get(id, 0)) / 1000.0, _hits(at)])
	_filming = true
	_us.clear()
	var till := _t + 1.6
	while _t < till:
		look_to(at, 0.2)
		await frame()
	await near(id)
	print("FINDS %s offered '%s', the E card %s" % [id, f.call("offer", player.global_position), ranch.call("current_interaction")])
	if String(f.call("offer", player.global_position)) == "":
		var by := []
		hold(&"move_forward", true)
		for k in 20:
			look_to(at, 0.2)
			await frame()
			for i in player.get_slide_collision_count():
				var w := String((player.get_slide_collision(i).get_collider() as Node).get_path())
				if not by.has(w):
					by.append(w)
		let_go()
		bad("%s is out of reach, you at %s, it at %s; by %s" % [id, player.global_position, at, by])
		return
	var bits := int((ranch.get("_economy") as Object).get("bits"))
	var before := player.global_position
	match id:
		"tank":
			await press()
			if arg("won") == "":
				await wait(6.0)
				await press()
				await wait(5.0)
			else:
				# (--hop: enough of it, two seconds in.)
				var t1 := _t
				var most := 0.0
				var last := player.global_position
				var hopped := false
				while f.get("_rider") != "" and _t - t1 < 14.0:
					if arg("hop") != "" and not hopped and _t - t1 > 2.0:
						hopped = true
						tap(&"jump")
					await frame()
					most = maxf(most, player.global_position.distance_to(last))
					last = player.global_position
				print("FINDS tank: down after %.1f s, at most %.2f m in one frame" % [_t - t1, most])
				if most > 0.6:
					bad("she was snapped through the air")
				if f.get("_rider") != "":
					bad("he never put her down")
				await wait(2.0)
		"phoenix":
			for i in 3:
				await press()
				await wait(2.6)
			await wait(16.0)
			await near(id)
			await press()
			await wait(3.0)
			if (f.get("up") as Dictionary)[id].get_node_or_null(^"Tag0") == null:
				bad("no tag in the ash")
		"night":
			for i in 3:
				await press()
				await wait(1.4)
			# Off, with your back to her, and round.
			var her: Node3D = f.get("up")[id].get_node(^"Her")
			var was := her.global_rotation.y
			var side := at + Vector3(sin(yaw - 1.2), 0, cos(yaw - 1.2)) * 8.0
			var t0 := _t
			while _t - t0 < 4.0:
				go(side, 0.6)
				look_to(side * 2.0 - at, 0.2)
				await frame()
			let_go()
			print("FINDS night turned %.2f" % angle_difference(was, her.global_rotation.y))
			if absf(angle_difference(was, her.global_rotation.y)) < 0.2:
				bad("she did not turn")
			t0 = _t
			while _t - t0 < 2.0:
				look_to(at, 0.12)
				await frame()
			await near(id)
			for i in 3:
				await press()
				await wait(1.4)
			await wait(6.0)
		"apples", "sponges", "barrel":
			await press()
			await wait(8.6)
		"stare":
			hold(&"interact", true)
			if arg("loose") != "":
				await wait(1.2)
				hold(&"interact", false)
				await wait(2.0)
			else:
				await wait(4.0)
				hold(&"interact", false)
				await wait(4.6)
				hold(&"interact", true)
				await wait(3.4)
				hold(&"interact", false)
				await wait(6.5)
				if not bool(story.call("has_flag", "stare_won")):
					bad("nopony won the stare")
		"dizzy":
			for i in 2:
				await near(id)
				await press()
				if arg("early") != "":
					await wait(1.8)
				else:
					await wait(3.6 if i == 0 else 4.4)
					while cos(float(f.get("_angle")) - (3.93 if i == 0 else 5.5)) < 0.94:
						await frame()
				await tap(&"interact")
				var t1 := _t
				while f.get("_rider") != "" and _t - t1 < 14.0:
					await frame()
				if f.get("_rider") != "":
					bad("the wheel keeps her")
				print("FINDS dizzy: flew %.1f m, down at %s, room there %.1f" % [f.get("_flew"), player.global_position, f.Ground.room(player.global_position.x, player.global_position.z)])
				await wait(2.4)
		"bats":
			await press()
			await wait(3.4)
			await press()
			await wait(9.0)
		"glass":
			await press()
			await wait(3.2)
			await press()
			await wait(8.0)
	print("FINDS %s over: bits %+d, you moved %.1f, carried %s, lens the rig's own %s" % [id, int((ranch.get("_economy") as Object).get("bits")) - bits,
		before.distance_to(player.global_position), player.get("carried"), (rig.call("get_camera") as Camera3D).current])
	if player.get("carried") != Vector3.INF:
		bad("%s still has her" % id)
	if absf(player.global_position.y - (f.call("g", Vector2(player.global_position.x, player.global_position.z)) as Vector3).y) > 1.2:
		bad("%s: she is not on the ground: %s" % [id, player.global_position])
	# And off again, on her own four hooves.
	var stood := player.global_position
	var away := _t
	while _t - away < 2.2:
		go(from, 0.5)
		await frame()
	let_go()
	if stood.distance_to(player.global_position) < 1.5 and stood.distance_to(from) > 3.0:
		bad("%s: she cannot walk off (%s)" % [id, player.global_position])
	_us.sort()
	if not _us.is_empty():
		print("FINDS %s costs %d us, at worst %d (of %d frames)" % [id, _us[_us.size() / 2], _us[-1], _us.size()])
	_filming = false


## (In the Everfree somepony's own film may come first.)
func near(id: String) -> void:
	var t0 := _t
	while _t - t0 < (24.0 if id == "night" else 9.0):
		var at: Vector3 = f.call("place", id)
		if String(f.call("offer", player.global_position)) != "" and (player.global_position - at).length() < float(f.REACH[id]) - 0.25:
			break
		go(at, 0.4)
		look_to(at, 0.12)
		await frame()
		if arg("trace") != "" and int(_t * 60.0) % 60 == 0:
			var by := []
			for i in player.get_slide_collision_count():
				by.append(String((player.get_slide_collision(i).get_collider() as Node).get_path()))
			print("FINDS   walk %s v %s keys %s by %s, menu %s, carried %s, physics %s, story %s, rider '%s', mult %s stumble %s basis %s vec %s cap %s" % [player.global_position, player.velocity, _held, by, ranch.call("blocking_menu"),
				player.get("carried"), player.is_physics_processing(), ranch.call("mid_story"), f.get("_rider"), player.get("speed_mult"), player.call("stumble_slow"), player.call("_movement_basis"), Input.get_vector("move_left", "move_right", "move_forward", "move_back"), player.can_process()])
	let_go()
	await wait(0.35)


func press() -> void:
	await wait(rng.randf_range(0.05, 0.3))
	await tap(&"interact")


func _hits(at: Vector3) -> int:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := SphereShape3D.new()
	c.radius = 2.5
	q.shape = c
	q.transform = Transform3D(Basis(), at + Vector3(0, 2.8, 0))
	q.collision_mask = 2
	return player.get_world_3d().direct_space_state.intersect_shape(q, 8).size()
