extends SceneTree
## Which region each big-find spot sits in (friends build check, 2026-12-18).
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	change_scene_to_file("res://world/ranch.tscn")
	for i in 900:
		await process_frame
		if current_scene != null and bool(current_scene.get("boot_done")):
			break
	var r := current_scene
	for id in CanonSpots.ids():
		var s: Vector2 = CanonSpots.entry(id)["spot"]
		var reg: Variant = r.call("_regions_registry").call("region_at", s)
		print("SPOT %s %s -> %s" % [id, s, reg.id if reg != null else "open"])
	for f in r.call("get_region_fences"):
		print("FENCE %s gate %s centre %s ring %.1f node_at %s open %s" % [f.region().id, f.gate_position(), f.region().centre, f.ring_radius(), f.global_position, f.is_open()])
	for q in [Vector2(-55, 50), Vector2(-55, 38), Vector2(-60, 45)]:
		var rg: Variant = r.call("_regions_registry").call("region_at", q)
		print("AT %s -> %s" % [q, rg.id if rg != null else "open"])
	for f in r.call("get_region_fences"):
		var rails: Node = f.get_node_or_null(^"Rails")
		var n := 0
		var lo := 99.0
		var hi := -99.0
		var far := 0
		if rails != null:
			for cs in rails.get_children():
				var o: Vector3 = (cs as Node3D).global_position
				var gy: float = float(r.get("terrain").call("height_at", o.x, o.z))
				lo = minf(lo, o.y - gy); hi = maxf(hi, o.y - gy); n += 1
				if o.y - gy < 0.3 or o.y - gy > 2.6:
					far += 1
					print("RAIL_OFF %s at (%.1f, %.1f) %.2f above ground" % [f.region().id, o.x, o.z, o.y - gy])
		print("RAILS %s shapes %d height-above-ground %.1f..%.1f off %d layer %s" % [f.region().id, n, lo, hi, far, rails.get("collision_layer") if rails != null else -1])
	var space := (r as Node3D).get_world_3d().direct_space_state
	var terrain: Object = r.get("terrain")
	for f in r.call("get_region_fences"):
		if f.region().id != &"orchard":
			continue
		var c: Vector2 = f.region().centre
		var R: float = f.ring_radius()
		var gaps := []
		for i in 72:
			var a := TAU * i / 72.0
			var d := Vector2(cos(a), sin(a))
			var at := c + Vector2(d.x, -d.y) * R
			var blocked := false
			var sh := SphereShape3D.new()
			sh.radius = 0.45
			for h in [0.5, 0.9]:
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = sh
				q.collision_mask = 0xFFFF & ~1
				q.transform = Transform3D(Basis(), Vector3(at.x, float(terrain.call("height_at", at.x, at.y)) + h, at.y))
				if not space.intersect_shape(q, 1).is_empty():
					blocked = true
			if not blocked:
				gaps.append("%d deg (%.0f,%.0f)" % [i * 5, at.x, at.y])
		print("ORCHARD_GAPS %d: %s" % [gaps.size(), ", ".join(gaps)])
	quit(0)
