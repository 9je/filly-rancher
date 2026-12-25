extends SceneTree
## WHERE CAN SHE GET UNDER THE GROUND? Rays straight down through the valley's solid ground, all faces, headless.
## A place is open when the top face looks down (she falls through it), or when there is no ground at all.
##   -- [--box=x0,z0,x1,z1] [--step=0.5] [--list]       UNDER_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Layers := preload("res://world/collision_layers.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var b: Rect2 = RnlLayout.BOUNDS
	var step := 0.5
	var all := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--box="):
			var v := a.substr(6).split_floats(",")
			b = Rect2(v[0], v[1], v[2] - v[0], v[3] - v[1])
		elif a.begins_with("--step="):
			step = float(a.substr(7))
		all = all or a == "--list"
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	for i in 30:
		await physics_frame
	var space: PhysicsDirectSpaceState3D = (ranch as Node3D).get_world_3d().direct_space_state
	var rnl: Node = ranch.get("rnl_world")
	var bad := 0
	for j in int(b.size.y / step):
		for i in int(b.size.x / step):
			var x := b.position.x + (i + 0.5) * step
			var z := b.position.y + (j + 0.5) * step
			var y := 80.0
			var hits := []
			for k in 8:
				var q := PhysicsRayQueryParameters3D.create(Vector3(x, y, z), Vector3(x, -60, z), Layers.TERRAIN | Layers.PROPS)
				q.hit_back_faces = true
				var h := space.intersect_ray(q)
				if h.is_empty():
					break
				hits.append("%.2f%s %s/%s" % [h.position.y, "^" if h.normal.y > 0.0 else "v", (h.collider as Node).get_parent().name, (h.collider as Node).name])
				y = h.position.y - 0.02
			var open := hits.is_empty() or String(hits[0]).contains("v ")
			bad += int(open)
			if open or all:
				print("%s %.2f,%.2f map=%.2f | %s" % ["OPEN" if open else "at", x, z, float(rnl.call("surface_at", x, z)), " | ".join(hits)])
	if all:
		# Walls along the near side, as a body meets them: from the front of a face, unless it stops both ways.
		for y: float in [1.6, 2.4, 3.2, 4.2]:
			for i in int(b.size.x):
				var x := b.position.x + i + 0.5
				var q := PhysicsRayQueryParameters3D.create(Vector3(x, y, b.position.y), Vector3(x, y, b.end.y), Layers.TERRAIN | Layers.PROPS)
				q.hit_back_faces = true
				var line := []
				for k in 5:
					var h := space.intersect_ray(q)
					if h.is_empty():
						break
					line.append("%.2f n(%.1f,%.1f,%.1f) %s" % [h.position.z, h.normal.x, h.normal.y, h.normal.z, (h.collider as Node).get_parent().name])
					q.from = h.position + Vector3(0, 0, 0.05)
				print("WALL x=%.1f y=%.1f | %s" % [x, y, " | ".join(line)])
	if OS.get_cmdline_user_args().has("--push"):
		await _push(ranch, b)
	print("UNDER_DONE open=%d" % bad)
	quit()


## Her own body, pressed against the bank from the water, all along it and slantwise: she must end outside.
func _push(ranch: Node, b: Rect2) -> void:
	var her: CharacterBody3D = ranch.get("player")
	her.set_physics_process(false)
	her.set_process(false)
	var inside := 0
	var held := 0
	var way_z := -5.0 if OS.get_cmdline_user_args().has("--back") else 5.0
	for i in int(b.size.x):
		for side: float in [-0.9, 0.0, 0.9]:
			her.global_position = Vector3(b.position.x + i + 0.5, 1.6, b.end.y if way_z < 0.0 else b.position.y)
			her.velocity = Vector3.ZERO
			for k in 150:
				her.velocity = Vector3(side * 5.0, her.velocity.y - 0.4, way_z)
				her.move_and_slide()
				await physics_frame
			var at := her.global_position
			var up := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.8, at + Vector3.UP * 30.0, Layers.TERRAIN)
			up.hit_back_faces = true
			var over := not her.get_world_3d().direct_space_state.intersect_ray(up).is_empty()
			# And out again, whichever way there is one.
			var got := 0.0
			for way in 8:
				her.global_position = at
				her.velocity = Vector3.ZERO
				var to := Vector3.FORWARD.rotated(Vector3.UP, TAU * way / 8) * 5.0
				for k in 50:
					her.velocity = Vector3(to.x, her.velocity.y - 0.4, to.z)
					her.move_and_slide()
					await physics_frame
				got = maxf(got, Vector2(her.global_position.x - at.x, her.global_position.z - at.z).length())
				if got > 2.5:
					break
			var stuck := got < 2.5
			inside += int(at.y < -4.0)
			held += int(stuck)
			if at.y < -4.0 or stuck or over:
				print("PUSH from %.1f slant %.1f: at %.1f,%.1f,%.1f under=%s stuck=%s got=%.1f map=%.1f" % [b.position.x + i + 0.5, side, at.x, at.y, at.z, over, stuck, got, float((ranch.get("rnl_world") as Node).call("surface_at", at.x, at.z))])
	print("PUSH_DONE fell=%d stuck=%d of %d" % [inside, held, int(b.size.x) * 3])
