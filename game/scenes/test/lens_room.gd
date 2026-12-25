extends SceneTree
## Where a lens may stand round a spot: for each angle, what drawn things its view goes through.
##   -- --x= --z= --tx= --tz= --ty= (what it looks at next)     LENS_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {"x": 0.0, "z": 0.0, "tx": -15.0, "ty": 17.0, "tz": 5.0}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=")
		if kv.size() == 2 and a.has(kv[0]):
			a[kv[0]] = kv[1].to_float()
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	await create_timer(1.0).timeout
	var day: Node = ranch.call("rainboom_day") if ranch.has_method("rainboom_day") else null
	var h: Vector3 = day.call("here") if day != null and a.x == 0.0 else Vector3(a.x, 0, a.z)
	var to := h + Vector3(a.tx, a.ty, a.tz)
	print("LENS spot %s" % h)
	var near: Array[GeometryInstance3D] = []
	for g: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		var b := g.global_transform * g.get_aabb()
		if g.is_visible_in_tree() and b.size.length() < 60.0 and b.size.y > 0.8 and b.grow(14.0).has_point(h):
			near.append(g)
	for r: float in [4.5, 6.5]:
		for i in 16:
			var off := Vector3(cos(TAU * i / 16.0) * r, 1.2, sin(TAU * i / 16.0) * r)
			var hits := {}
			for g in near:
				var b := (g.global_transform * g.get_aabb())
				if b.has_point(h + off) or b.intersects_segment(h + off, h + Vector3(0, 1.2, 0)) != null or b.intersects_segment(h + off, h.lerp(to, 0.4)) != null:
					hits[String(g.get_path()).right(60)] = 1
			print("LENS r%.1f %2d off %s: %d %s" % [r, i, off.snapped(Vector3.ONE * 0.1), hits.size(), hits.keys().slice(0, 3)])
	print("LENS_DONE")
	quit()
