extends SceneTree
## WHERE SHE CAN WALK in Ghastly Gorge, printed: . floor she fits on, # something in the way, blank outside the floor, ~ water, o a hole.
##   -- [--from=0] [--to=320] [--step=1.0]     GMAP_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a0 := 0.0
	var a1 := 320.0
	var st := 1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			a0 = a.substr(7).to_float()
		elif a.begins_with("--to="):
			a1 = a.substr(5).to_float()
		elif a.begins_with("--step="):
			st = a.substr(7).to_float()
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var gorge: Node3D = ranch.call("ghastly_gorge")
	for f: String in ["gorge_seen", "gorge_met"]:
		gorge.get("story").call("set_flag", f)
	gorge.call("show_for_probe", 0.0, 30.0)
	for i in 20:
		await physics_frame
	var sh := CapsuleShape3D.new()
	sh.radius = 0.42
	sh.height = 1.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.collision_mask = 0xFFFFFFFF
	q.exclude = [(ranch.get("player") as CollisionObject3D).get_rid()]
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	var holes: Array = []
	for e: Node3D in gorge.get("race").get("eels"):
		holes.append(e.position)
		print("EEL z %.1f x %.1f reach %.1f" % [e.position.z, e.position.x, e.get("reach")])
	var z := a0
	while z <= a1:
		var line := ""
		var x := 26.0
		while x >= -36.0:
			var w: Vector3 = gorge.call("way_at", x, z)
			var ch := " "
			if holes.any(func(h: Vector3) -> bool: return Vector2(h.x - x, h.z - z).length() < 0.6):
				ch = "o"
			elif w.x < 1.2:
				var rq := PhysicsRayQueryParameters3D.create(gorge.call("at", x, z, 1.0), gorge.call("at", x, z, -1.5), 0xFFFFFFFF, q.exclude)
				var hit := space.intersect_ray(rq)
				var y: Vector3 = hit.position if not hit.is_empty() else gorge.call("at", x, z)
				q.transform = Transform3D(Basis.IDENTITY, y + Vector3(0, 0.90, 0))
				ch = "#" if not space.intersect_shape(q, 1).is_empty() else ("~" if float(gorge.call("_wet", x, z)) < 1.2 else ".")
			line += ch
			x -= st
		print("%5.0f |%s|" % [z, line])
		z += st
	print("GMAP_DONE")
	quit()
