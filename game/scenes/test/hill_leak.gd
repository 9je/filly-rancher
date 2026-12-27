extends SceneTree
## CAN YOU GET INTO THE HILL? (owner 2026-12-26: "wall to other sea triggered cutscene with pony in the locked area after
## cutscene you can walk through walls", "ahility to walk through walls disappeared shortly after"). The real body is pushed
## every way, hopping, from round the mouth and from every bend of its tunnel. Taken to the other side from beside the
## tunnel, or deep in the hill outside it, is a LEAK. Before that the crystal wall's own scene is played, and every solid
## thing that is not as it was is said.
##   godot --headless ... -s res://scenes/test/hill_leak.gd -- --place=caves|beach|wood|gorge --part=0..3 [--shut]
##   HILL_LEAK_DONE leaks=<n>
const PLACES := {"caves": ["crystal_caves", "caves_met"], "beach": ["tide_beach", "beach_open"], "wood": ["deep_everfree", ""], "gorge": ["ghastly_gorge", "gorge_seen"]}

func _initialize() -> void:
	_run.call_deferred()


func _solids() -> Dictionary:
	var out := {}
	for n: Node in root.find_children("*", "CollisionObject3D", true, false):
		var off := 0
		for c in n.get_children():
			if c is CollisionShape3D and (c as CollisionShape3D).disabled:
				off += 1
		out[n] = [(n as CollisionObject3D).collision_layer, (n as CollisionObject3D).collision_mask, off, n.can_process(), String(n.get_path())]
	return out


func _run() -> void:
	var arg := {"place": "caves", "part": "0"}
	for a in OS.get_cmdline_user_args():
		arg[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var place: Node3D = ranch.call(PLACES[arg.place][0])
	var story: Node = place.get("story")
	var p: CharacterBody3D = ranch.get("player")
	var m: Vector3 = place.get("MOUTH")
	var east: bool = arg.place != "wood"
	Engine.max_physics_steps_per_frame = 32
	if not arg.has("shut"):
		if arg.place == "caves":
			# The scene itself, as it comes.
			place.call("_begin")
			story.call("tick", 1, 5)
			p.global_position = m + Vector3(-9, 1, 0)
			for i in 400:
				await physics_frame
			var was := _solids()
			var was_p := [p.collision_layer, p.collision_mask]
			if story.get("_plug") == null:
				story.call("_stand_wall") if story.has_method("_stand_wall") else null
			Engine.time_scale = 4.0
			await story.call("_wall")
			Engine.time_scale = 1.0
			for i in 60:
				await physics_frame
			var now := _solids()
			for n: Variant in was:
				if is_instance_valid(n) and now.has(n) and was[n].slice(0, 4) != now[n].slice(0, 4):
					print("CHANGED %s %s -> %s" % [was[n][4], was[n].slice(0, 4), now[n].slice(0, 4)])
			print("SCENE done, player %s -> %s, solids %d -> %d" % [was_p, [p.collision_layer, p.collision_mask], was.size(), now.size()])
		else:
			story.call("set_flag", PLACES[arg.place][1])
	p.global_position = m + (Vector3(-6, 1, 0) if east else Vector3(0, 1, -6))
	p.set_physics_process(false)
	p.set_process(false)
	Engine.physics_ticks_per_second = 480
	Engine.max_physics_steps_per_frame = 64
	Engine.time_scale = 8.0
	for i in 2000:
		await physics_frame
	# (across, in): the tunnel's own measure.
	var W := func(q: Vector2, up: float) -> Vector3:
		return m + (Vector3(q.y, up, -q.x) if east else Vector3(q.x, up, q.y))
	var starts: Array[Vector3] = []
	for x in [0.0, 4.0, 8.0, 12.0, 16.0, 20.0, 24.0, -4.0, -8.0]:
		starts.append(W.call(Vector2(x, -4.0), 2.0))
	if not arg.has("shut"):
		for i in range(1, 6):
			starts.append(W.call(place.TUNNEL[i], 0.8))
	var leaks := 0
	var walks := 0
	for si in starts.size():
		if si % 4 != int(arg.part):
			continue
		for d in 16:
			var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * d / 16.0)
			p.global_position = starts[si]
			p.velocity = Vector3.ZERO
			walks += 1
			for i in 170:
				p.velocity = way * 7.0 + Vector3(0, p.velocity.y - 0.3 if not p.is_on_floor() else -0.5, 0)
				if i % 40 == 25:
					p.velocity.y = 7.0
				var before := p.global_position
				p.move_and_slide()
				await physics_frame
				var over := bool(place.get("inside"))
				var r := (before if over else p.global_position) - m
				var q := Vector2(-r.z, r.x) if east else Vector2(r.x, r.z)
				var off := 99.0
				for k in 8:
					off = minf(off, q.distance_to(Geometry2D.get_closest_point_to_segment(q, place.TUNNEL[k], place.TUNNEL[k + 1])))
				if off > 2.6 and over or arg.has("shut") and over:
					leaks += 1
					print("LEAK over from %s way %d at (across, in) %s up %.1f, %.1f m from the tunnel" % [(starts[si] - m).snappedf(0.1), d * 22, q.snappedf(0.1), r.y, off])
				elif off > 3.6 and q.y > 9.0 and r.y < 5.0:
					# (On the hill is not in it: is there anything solid, or any hill to be seen, over her head?)
					var top := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
						p.global_position + Vector3(0, 40, 0), p.global_position + Vector3(0, 0.3, 0), p.collision_mask, [p.get_rid()]))
					var drawn := float((ranch.get("terrain") as Object).call("height_at", p.global_position.x, p.global_position.z))
					if top.is_empty() and drawn < p.global_position.y + 0.5:
						break
					print("over her: %s, ground drawn %.1f above her" % [top.get("collider"), drawn - p.global_position.y])
					leaks += 1
					print("LEAK hill from %s way %d at (across, in) %s up %.1f" % [(starts[si] - m).snappedf(0.1), d * 22, q.snappedf(0.1), r.y])
					break
				if over:
					place.call("_cross", -(place.get("AWAY") as Vector3), false)
					break
	print("HILL_LEAK_DONE leaks=%d walks=%d" % [leaks, walks])
	quit()
