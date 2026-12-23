extends SceneTree
## Ground heights (ray and grid) on a grid of points: -- --box=x0,z0,x1,z1 --step=4   HP_DONE
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var b := PackedFloat32Array([56, 88, 128, 150]); var st := 6.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--box="):
			b = PackedFloat32Array(Array(a.substr(6).split(",")).map(func(s): return float(s)))
		elif a.begins_with("--step="): st = float(a.substr(7))
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")): await process_frame
	await physics_frame
	var sp := (ranch as Node3D).get_world_3d().direct_space_state
	var z := b[1]
	var head := "z\\x   "
	var xx := b[0]
	while xx <= b[2]:
		head += "%6.0f" % xx; xx += st
	print("HP ", head)
	while z <= b[3]:
		var l := "%5.0f " % z
		var x := b[0]
		while x <= b[2]:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 60, z), Vector3(x, -30, z), 1)
			var ex: Array[RID] = []
			var h := sp.intersect_ray(q)
			while not h.is_empty() and String((h.collider as Node).name).begins_with("Terrain") and h.position.y > 30.0:
				ex.append(h.rid); q.exclude = ex; h = sp.intersect_ray(q)
			l += "%6.1f" % (h.position.y if not h.is_empty() else -99.0)
			x += st
		print("HP ", l)
		z += st
	print("HP_DONE"); quit()
