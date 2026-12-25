extends SceneTree
## NOTHING PAID AND ROUND THE SIDE OF THE BOARD: pushes at the hill by the beach's arch from many places.
##   godot --headless --path game --fixed-fps 60 -s res://scenes/test/sneak_probe.gd [-- --paid] [-- --wood] [-- --hug]     SNEAK_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var player: CharacterBody3D = ranch.get("player")
	var rig: Node = ranch.get("_rig")
	# --wood: the same at the tunnel into the deep Everfree, which runs south.
	var wood := OS.get_cmdline_user_args().has("--wood")
	var beach: Node = ranch.call("deep_everfree" if wood else "tide_beach")
	var ahead := PI if wood else -PI * 0.5
	var rnl: Object = ranch.get("rnl_world")
	var m: Vector3 = beach.get("MOUTH")
	if not wood and OS.get_cmdline_user_args().has("--paid"):
		# Then the way in is the arch, and only the arch.
		(beach.get("story") as Object).call("set_flag", "beach_open")
		(beach.get("story") as Object).call("tick", 1, 2)
	if wood and OS.get_cmdline_user_args().has("--paid"):
		(beach.get("story") as Object).set("force_open", true)
		(beach.get("story") as Object).call("_part")
	if not wood:
		print("SNEAK open=%s" % (beach.get("story") as Object).call("is_open"))
	var got_in := 0
	# --hug: down the tunnel itself, in the middle and along either wall. Every one of these has to get in.
	if OS.get_cmdline_user_args().has("--hug"):
		if not wood:
			(beach.get("story") as Object).call("tick", 1, 2)
		for i in 240:
			await physics_frame
		var t: Array = beach.get("TUNNEL")
		for off: float in [-3.0, -2.0, -1.0, 0.0, 1.0, 2.0, 3.0]:
			var at := func(p: Vector2) -> Vector3: return m + (Vector3(p.x, 0, p.y) if wood else Vector3(p.y, 0, -p.x))
			var from: Vector3 = at.call(Vector2(0, -3.0))
			ranch.call("_place_player", Vector3(from.x, float(rnl.call("surface_at", from.x, from.z)) + 0.3, from.z), ahead)
			var k := 0
			for i in 900:
				if k >= t.size() or bool(beach.get("inside")):
					break
				var way := ((t[mini(k + 1, t.size() - 1)] as Vector2) - (t[maxi(k - 1, 0)] as Vector2)).normalized()
				var goal: Vector3 = at.call((t[k] as Vector2) + Vector2(-way.y, way.x) * (off if k > 1 else off * 0.4))
				var d := (goal - player.global_position) * Vector3(1, 0, 1)
				# (Against the wall it never gets there: past it is enough.)
				var past: Vector3 = at.call((t[k] as Vector2) + way) - at.call(t[k])
				if d.length() < 0.5 or d.dot(past) < 0.0:
					k += 1
					continue
				rig.call("reset_look", atan2(-d.x, -d.z))
				Input.action_press(&"move_forward")
				await physics_frame
			var there := bool(beach.get("inside"))
			var on := player.is_on_floor()
			for i in 60:
				await physics_frame
			print("SNEAK hug %.1f: in=%s stands=%s bend %d at %s" % [off, there, on and player.is_on_floor(), k, player.global_position - m])
			if there:
				if wood:
					beach.call("_cross", -(beach.get("AWAY") as Vector3), false)
				else:
					beach.call("step_in", false)
		print("SNEAK_DONE")
		quit()
		return
	for side: float in [-9.0, -6.5, -5.0, -4.0, -3.0, 0.0, 3.0, 4.0, 5.0, 6.5, 9.0]:
		var most := -INF
		var low := INF
		for turn: float in [-0.7, 0.0, 0.7]:
			var x := m.x + (side if wood else -3.5)
			var z := m.z + (-3.5 if wood else side)
			ranch.call("_place_player", Vector3(x, float(rnl.call("surface_at", x, z)) + 0.3, z), ahead)
			for i in 300:
				rig.call("reset_look", ahead + turn * (1.0 if i % 160 < 80 else -1.0))
				Input.action_press(&"move_forward")
				if i % 50 == 20:
					Input.action_press(&"jump")
				elif i % 50 == 26:
					Input.action_release(&"jump")
				await physics_frame
				if player.global_position.y < -3.0 and not bool(beach.get("inside")):
					print("SNEAK FELL from side %.1f turn %.1f" % [side, turn])
					break
				if bool(beach.get("inside")):
					got_in += 1
					print("SNEAK in from side %.1f at %s of the mouth, y %.1f" % [side, Vector2(player.global_position.x, player.global_position.z) - Vector2(m.x, m.z) - (Vector2((beach.get("AWAY") as Vector3).x, (beach.get("AWAY") as Vector3).z)), player.global_position.y])
					if wood:
						beach.call("_cross", -(beach.get("AWAY") as Vector3), false)
					else:
						beach.call("step_in", false)
					break
				most = maxf(most, player.global_position.z - m.z if wood else player.global_position.x - m.x)
				low = minf(low, player.global_position.y)
		print("SNEAK side %.1f: %.1f m past the arch, lowest %.1f" % [side, most, low])
	print("SNEAK got in %d times" % got_in)
	print("SNEAK_DONE")
	quit()
