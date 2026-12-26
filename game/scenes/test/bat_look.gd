extends "res://scenes/test/finds_probe.gd"
## FLUTTERBAT FROM THE PLAYER'S OWN CAMERA: up to her from far off, from two sides and from behind the tree, right under her, round
## her, standing against the trunk; and then the whole of it, awake.   -- --job=bats --frames=<abs dir> --every=0.5 [--noon (by daylight: she is only there by night, and does not go while you stand by her)]
## [--door (the little door and the ball's hole, on their trees)]   CRUSADE_DONE


func one(id: String, _day: int) -> void:
	if not bool(ranch.get("_interactive")):
		return
	let_go()
	await wait(12.0)
	var odd := ranch.call("odd_things") as Object
	f = odd.get("finds")
	var clock := ranch.get("_world") as Object
	if arg("door") != "":
		await _doors(odd, clock)
		ranch.set("_interactive", false)
		return
	clock.call("set_elapsed", 9 * 1200.0 + 980.0)
	var c: Vector2 = f.AT[id]
	put(f.call("g", c + Vector2(20, 20)), f.call("g", c))
	var t := 0.0
	while not (f.get("up") as Dictionary).has(id) and t < 25.0:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await frame()
		t += root.get_process_delta_time()
	if not (f.get("up") as Dictionary).has(id):
		bad("not there")
		return
	var n: Node3D = f.get("up")[id]
	await wait(0.5)
	print("BAT put up in %.1f ms; its tree's bark %s" % [float((f.get("stood_us") as Dictionary).get(id, 0)) / 1000.0, n.get_node_or_null(^"Bark")])
	if arg("noon") != "":
		clock.call("set_elapsed", 9 * 1200.0 + 420.0)
	await wait(6.0)
	_us.clear()
	for way: float in [0.35, -0.6, 2.7]:
		var from := n.global_position + n.global_basis * Vector3(sin(way), 0, cos(way)) * 12.0
		put(f.call("g", Vector2(from.x, from.z)), n.global_position)
		await wait(0.5)
		_filming = true
		var under := n.to_global(Vector3(0, 0, 3.2))
		var t0 := _t
		while _t - t0 < 6.0 and ((player.global_position - under) * Vector3(1, 0, 1)).length() > 1.3:
			go(under, 1.2)
			look_to(under, 0.12)
			await frame()
		let_go()
		# Under her, and all round with the camera.
		t0 = _t
		while _t - t0 < 3.0:
			rig.call("add_look_delta", 14.0, 0.0)
			await frame()
		_filming = false
	print("BAT looked at. ", player.global_position)
	var back := n.to_global(Vector3(1.0, 0, 6.5))
	put(f.call("g", Vector2(back.x, back.z)), n.global_position)
	_filming = true
	await wait(0.5)
	await near(id)
	await press()
	await wait(3.6)
	await press()
	await wait(9.5)
	_us.sort()
	print("BAT costs %d us, at worst %d; carried %s; own lens %s" % [_us[_us.size() / 2], _us[-1], player.get("carried"), (rig.call("get_camera") as Camera3D).current])
	ranch.set("_interactive", false)


func _doors(odd: Object, clock: Object) -> void:
	if arg("trees") != "":
		# Which trees in town have a trunk to put a hollow in: how thick, 1 to 1.7 up, all round.
		var w := ranch.get("rnl_world") as Object
		for t: Vector3 in w.get("tree_spots"):
			if Vector2(t.x - 38.0, t.z + 14.0).length() > 45.0 or w.call("_tree_at", t).is_empty():
				continue
			var said := PackedStringArray()
			for high: float in [1.0, 1.34, 1.7]:
				var least := INF
				var most := 0.0
				for k in 12:
					var p: Vector3 = w.call("bark_face", t, Vector3(sin(k * TAU / 12.0), 0, cos(k * TAU / 12.0)), high)
					var out := Vector2(p.x - t.x, p.z - t.z).length() if p != Vector3.INF else 0.0
					least = minf(least, out)
					most = maxf(most, out)
				said.append("%.2f-%.2f" % [least, most])
			print("BAT tree %s %s %s" % [t, w.get("_mesh_names").get(w.call("_tree_at", t)[0], "?"), said])
		return
	clock.call("set_elapsed", 9 * 1200.0 + 300.0)
	for id: String in ["door", "ball"]:
		var at: Vector3 = odd.call("_spot", id)
		put(at + Vector3(12, 0, 12), at)
		var t := 0.0
		while not (odd.get("_nodes") as Dictionary).has(id) and t < 25.0:
			await frame()
			t += root.get_process_delta_time()
		if not (odd.get("_nodes") as Dictionary).has(id):
			print("BAT %s is not there today" % id)
			continue
		var n: Node3D = odd.get("_nodes")[id]
		var rnl := ranch.get("rnl_world") as Object
		var tree: Vector3 = rnl.call("tree_near", odd.call("_spot", id), 14.0)
		print("BAT %s at %s, its tree %s, %.2f from its middle; bark %s" % [id, n.global_position, tree, Vector2(n.global_position.x - tree.x, n.global_position.z - tree.z).length(), n.get_node_or_null(^"Bark")])
		for high: float in [0.4, 1.0, 1.3]:
			var way := n.global_basis.z
			var a := Vector3(tree.x, n.global_position.y + high, tree.z)
			var q := PhysicsRayQueryParameters3D.create(a + way * 3.0, a)
			var hit := n.get_world_3d().direct_space_state.intersect_ray(q)
			print("BAT   %.1f up: %s" % [high, "nothing" if hit.is_empty() else "%s at %.2f" % [hit.collider, Vector2(hit.position.x - tree.x, hit.position.z - tree.z).length()]])
		var from := n.global_position + n.global_basis.z * 7.0
		put(f.call("g", Vector2(from.x, from.z)), n.global_position)
		_filming = true
		await wait(0.5)
		var t0 := _t
		while _t - t0 < 4.0:
			go(n.global_position, 1.3)
			look_to(n.global_position, 0.12)
			await frame()
		let_go()
		t0 = _t
		while _t - t0 < 3.0:
			rig.call("add_look_delta", 14.0, 0.0)
			await frame()
		_filming = false
