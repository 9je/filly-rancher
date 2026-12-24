extends SceneTree
## WHERE PONY GAMES LAND (playtest 2026-12-21 N40 "game spawns on a mountain", N41 "DJ is under
## the map"). Headless. Draws spots from every spawn marker as the spawner does and, for each:
## how much of a 7 m game circle is level with its middle, whether you can walk there from the
## yard (nav), and how far height_at (what games lay props on) is from the drawn ground.
##   GROUND <marker> n flat<0.75 unreachable gap_max worst=<x,z> ; GROUND_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const LayersScript := preload("res://world/collision_layers.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	var sp: Node = ranch.get("spawner")
	var player: Node3D = ranch.get("player")
	var map := player.get_world_3d().navigation_map
	if ranch.get("pony_nav") == null:
		ranch.call("_setup_pony_nav")
	var until := Time.get_ticks_msec() + 25000
	while Time.get_ticks_msec() < until and NavigationServer3D.map_get_closest_point(map, player.global_position).distance_to(player.global_position) > 3.0:
		await physics_frame
	var home := NavigationServer3D.map_get_closest_point(map, player.global_position)
	# Where each big find takes you to play, and how many of the herd's spots have room for a game.
	var canon: Node = ranch.get("hunt").get("canon")
	for id: StringName in CanonSpots.ids():
		var f: Vector3 = canon.call("_field_for", id)
		print("GROUND field %s %s" % [id, "where she is" if f == Vector3.INF else "%d,%d" % [f.x, f.z]])
	for m: Node3D in sp.call("get_markers"):
		var ok := 0
		for k in 40:
			ok += int(preload("res://world/open_ground.gd").roomy(sp.call("_ground_point", m, 5000 + k), 6.8, 16.0))
		print("GROUND roomy %s %d of 40" % [m.name, ok])
	print("GROUND nav home ", home, " iteration ", NavigationServer3D.map_get_iteration_id(map))
	var space := player.get_world_3d().direct_space_state
	for m: Node3D in sp.call("get_markers"):
		var bad := 0
		var far := 0
		var gap := 0.0
		var worst := 2.0
		var at := Vector3.ZERO
		var gap_at := Vector3.ZERO
		var n := 40
		for k in n:
			var p: Vector3 = sp.call("_ground_point", m, 5000 + k)
			var level := 0
			for j in 16:
				var a := TAU * j / 16.0
				var r := 7.0 if j % 2 == 0 else 4.0
				var q := p + Vector3(cos(a), 0, sin(a)) * r
				var h: float = ranch.call("height_at", q.x, q.z) if ranch.has_method("height_at") else float(ranch.get("terrain").call("height_at", q.x, q.z))
				if absf(h - p.y) < 0.2 * r + 0.25:
					level += 1
			var f := level / 16.0
			if f < 0.75:
				bad += 1
			if f < worst:
				worst = f
				at = p
			var h0: float = float(ranch.get("terrain").call("height_at", p.x, p.z))
			var ray := PhysicsRayQueryParameters3D.create(p + Vector3(0, 40, 0), p + Vector3(0, -40, 0), LayersScript.TERRAIN)
			var hit := space.intersect_ray(ray)
			if not hit.is_empty() and absf((hit.position as Vector3).y - h0) > gap:
				gap = absf((hit.position as Vector3).y - h0)
				gap_at = p
			var path := NavigationServer3D.map_get_path(map, home, p, true)
			if path.is_empty() or path[path.size() - 1].distance_to(p) > 2.5:
				far += 1
		print("GROUND %s zone=%s r=%.0f n=%d steep=%d unreachable=%d worst_level=%.2f at (%.0f,%.0f) gap=%.2f at (%.0f,%.0f)" % [m.name, str(m.get("zone_id")), float(m.get("spawn_radius")), n, bad, far, worst, at.x, at.z, gap, gap_at.x, gap_at.z])
	# A map of level ground round the two steep markers: '#' level and walkable, '.' level, ' ' steep.
	for c: Vector2 in [Vector2(20, -94)]:
		print("GROUND map round ", c, " (4 m a cell, x across from ", c.x - 60, ", z down from ", c.y - 48, ")")
		for gz in range(-12, 13):
			var row := ""
			for gx in range(-15, 16):
				var x := c.x + gx * 4.0
				var z := c.y + gz * 4.0
				var t: Object = ranch.get("terrain")
				var y := float(t.call("height_at", x, z))
				var level := 0
				for j in 16:
					var a := TAU * j / 16.0
					var r := 7.0 if j % 2 == 0 else 4.0
					if absf(float(t.call("height_at", x + cos(a) * r, z + sin(a) * r)) - y) < 0.2 * r + 0.25:
						level += 1
				var at := Vector3(x, y, z)
				var walk := NavigationServer3D.map_get_closest_point(map, at).distance_to(at) < 1.5
				row += " " if level < 14 else ("#" if walk else ".")
			print("GROUND |", row, "|")
	print("GROUND_DONE")
	quit(0)
