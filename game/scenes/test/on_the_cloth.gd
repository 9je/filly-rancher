extends SceneTree
## WHAT STANDS ON A PIECE OF GROUND something is played on, day by day.   -- --rect=x0,z0,x1,z1 [--days=6]   CLOTH_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var r := PackedFloat64Array([-113.0, -21.4, -101.0, -13.0])
	var days := 6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rect="):
			r = a.substr(7).split_floats(",")
		if a.begins_with("--days="):
			days = a.substr(7).to_int()
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var player := ranch.get("player") as Node3D
	var was := {}
	for day in range(0, days):
		for t: float in [60.0, 420.0, 800.0]:
			ranch.get("_world").call("set_elapsed", 1200.0 * day + t)
			player.global_position = ranch.call("_ground_point", Vector3(r[0] - 1.5, 0, r[1] - 1.5)) + Vector3(0, 0.1, 0)
			for i in 240:
				await process_frame
				if Cinematic.is_playing() and i % 40 == 39:
					Cinematic.shared(self).skip()
			var now := {}
			for n: Node in root.find_children("*", "MeshInstance3D", true, false):
				var m := n as MeshInstance3D
				if m.mesh == null or not m.is_visible_in_tree():
					continue
				var b := m.global_transform * m.get_aabb()
				if b.size.y < 0.25 or b.size.x > 40.0 or b.end.x < r[0] or b.position.x > r[2] or b.end.z < r[1] or b.position.z > r[3]:
					continue
				var path := String(ranch.get_path_to(m)).get_slice("/", 0) + "/" + String(ranch.get_path_to(m)).get_slice("/", 1) + "/" + String(ranch.get_path_to(m)).get_slice("/", 2)
				now[path] = b.get_center().snapped(Vector3.ONE * 0.1)
			for p: String in now:
				if not was.has(p):
					print("CLOTH day %d %.0f s: %s at %s" % [day, t, p, now[p]])
			was = now
	print("CLOTH_DONE")
	quit()
