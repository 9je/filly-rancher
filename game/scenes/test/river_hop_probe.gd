extends SceneTree
## HOPS OVER WATER (N57 "Bhop across water"): finds straight 22 m lines that start on grass, cross
## the river and end on grass, and hops each with W and Space held (autohop on, so the timing is
## not what is measured). Her speed must never fall below her run.
##   RIVER (<x>,<z>)->(<x>,<z>) crossed <bool> slowest <m/s> on water <ticks>     RIVER_DONE <ok>/<n>
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await preload("res://scenes/test/ps_boot.gd").boot(self)
	for i in 1500:
		if bool(ranch.get("boot_done")):
			break
		await process_frame
	paused = false
	var player := ranch.get("player") as CharacterBody3D
	player.set("autohop", true)
	var cells: Dictionary = preload("res://systems/area_ambience.gd").water_cells(ranch.get_node(^"Rnl"))
	var cs: float = preload("res://systems/area_ambience.gd").WATER_CELL
	var sp := player.get_world_3d().direct_space_state
	var wet := func(p: Vector3) -> bool: return cells.has(Vector2i(floori(p.x / cs), floori(p.z / cs)))
	var lines := []
	var keys := cells.keys()
	keys.sort()
	for k: Vector2i in keys:
		var c := Vector3((k.x + 0.5) * cs, 0, (k.y + 0.5) * cs)
		if absf(c.x) > 90.0 or absf(c.z) > 90.0 or lines.any(func(l: Array) -> bool: return (l[0] as Vector3).distance_to(c) < 24.0):
			continue
		for a in 8:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * a / 8.0)
			var s := c - d * 11.0
			var e := c + d * 11.0
			if wet.call(s) or wet.call(e):
				continue
			var clear := true
			var last := INF
			for i in 45:
				var p := s + d * (i * 0.5)
				var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 30, 0), p - Vector3(0, 10, 0), 3))
				if hit.is_empty() or (last != INF and absf(hit["position"].y - last) > 0.6) or absf(hit["position"].y - 1.1) > 0.9:
					clear = false
					break
				last = hit["position"].y
			if clear:
				lines.append([s, d])
				break
		if lines.size() >= 8:
			break
	var ok := 0
	for l: Array in lines:
		var s: Vector3 = l[0]
		var d: Vector3 = l[1]
		var g := sp.intersect_ray(PhysicsRayQueryParameters3D.create(s + Vector3(0, 30, 0), s - Vector3(0, 10, 0), 3))
		ranch.call("_place_player", (g["position"] as Vector3) + Vector3(0, 0.3, 0), 0.0)
		player.get_node(^"CameraPivot/CameraRig").call("reset_look", atan2(-d.x, -d.z))
		for i in 15:
			await physics_frame
		Input.action_press("move_forward")
		Input.action_press("jump")
		var slow := INF
		var on_water := 0
		var far := 0.0
		for i in 300:
			await physics_frame
			far = (player.global_position - s).dot(d)
			if i > 40 and far < 20.0 and Vector2(player.velocity.x, player.velocity.z).length() < 4.8 and slow > 4.8:
				for n in player.get_slide_collision_count():
					var h := player.get_slide_collision(n)
					var o := h.get_collider() as Node
					print("RIVER   hit %s/%d at %s normal %s feet %.2f floor %s" % [ranch.get_path_to(o), h.get_collider_shape_index(), h.get_position().snapped(Vector3.ONE * 0.01), h.get_normal().snapped(Vector3.ONE * 0.01), player.global_position.y, player.is_on_floor()])
			if i > 40 and far < 20.0:
				slow = minf(slow, Vector2(player.velocity.x, player.velocity.z).length())
			on_water += int(player.is_on_floor() and wet.call(player.global_position))
			if far > 21.0:
				break
		Input.action_release("move_forward")
		Input.action_release("jump")
		var good := far > 21.0 and slow > 4.8
		ok += int(good)
		print("RIVER (%.0f,%.0f)->(%.0f,%.0f) crossed %s slowest %.1f on water %d" % [s.x, s.z, s.x + d.x * 22.0, s.z + d.z * 22.0, far > 21.0, slow, on_water])
	print("RIVER_DONE %d/%d" % [ok, lines.size()])
	quit(0)
