extends SceneTree
## PONIES SHAKING BACK AND FORTH (playtest 2026-12-21 N35, "when you stand in a specific
## spot"). No ranch: one curious pony on a floor at a time, the player stood at a ring of
## spots round her (every distance from 1 m to 13 m, on and past her leash), 4 s at each.
## Counts how often her heading or her step reverses. Prints the worst spots.
##   SHAKE d=<m> state yaw_flips step_flips ; SHAKE_DONE worst=<n>
const LayersScript := preload("res://world/collision_layers.gd")
const PonyScene := preload("res://actors/pony/pony.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var floor_b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(400, 1, 400)
	c.shape = b
	floor_b.add_child(c)
	root.add_child(floor_b)
	floor_b.position.y = -0.5
	var worst := 0
	var lanes := []
	var one := OS.get_cmdline_user_args().has("--penned")
	for k in 25:
		# Three in a lane of their own, 60 m apart, with a stand-in player of their own.
		var at := Vector3((k % 5) * 60 - 120, 0.05, (k / 5) * 60 - 120)
		var man := CharacterBody3D.new()
		man.add_to_group(&"player")
		man.collision_layer = LayersScript.PLAYER
		var mc := CollisionShape3D.new()
		mc.shape = CapsuleShape3D.new()
		mc.position.y = 1.0
		man.add_child(mc)
		root.add_child(man)
		man.global_position = at + Vector3(0, 0, 1.0 + k * 0.5)
		for j in 3:
			var pony: CharacterBody3D = PonyScene.instantiate()
			pony.set("_data", load("res://data/ponies/applebloom.tres"))
			pony.position = at + Vector3(j * 1.4 - 1.4, 0, 0)
			root.add_child(pony)
			if one:
				pony.add_to_group(&"penned")
			lanes.append({"pony": pony, "man": man, "d": 1.0 + k * 0.5, "yaw": 0.0, "dy": 0.0, "vf": 0, "yf": 0, "v": Vector3.ZERO, "seen": {}})
	await physics_frame
	await physics_frame
	for t in 480:
		await physics_frame
		for l in lanes:
			var vis: Node3D = l.pony.get("visuals")
			var dy := angle_difference(l.yaw, vis.rotation.y)
			if absf(dy) > 0.004 and absf(l.dy) > 0.004 and signf(dy) != signf(l.dy):
				l.yf += 1
			if absf(dy) > 0.004:
				l.dy = dy
			l.yaw = vis.rotation.y
			var v: Vector3 = l.pony.velocity
			v.y = 0
			if v.length() > 0.05:
				if (l.v as Vector3).dot(v) < 0.0:
					l.vf += 1
				l.v = v
			var moving: bool = v.length() > 0.05
			if moving != bool(l.get("moving", false)):
				l["starts"] = int(l.get("starts", 0)) + 1
			l["moving"] = moving
			if not l.has("log"):
				l["log"] = []
			l.log.append("%d:%s v%.2f yaw%.2f bl%.2f th%s tm%.1f near%.1f" % [t, l.pony.get("state"), v.length(), vis.rotation.y, float(l.pony.get("_blocked")), int(l.pony.get("_approach_there")), float(l.pony.get("_state_timer")), _nearest(l.pony)])
			l.seen[int(l.pony.get("state"))] = true
	for l in lanes:
		var n: int = l.yf + l.vf + int(l.get("starts", 0))
		worst = maxi(worst, n)
		print("SHAKE d=%.1f states=%s yaw_flips=%d step_flips=%d start_stops=%d end_gap=%.1f" % [l.d, l.seen.keys(), l.yf, l.vf, int(l.get("starts", 0)), l.pony.global_position.distance_to(l.man.global_position)])
	lanes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("starts", 0)) > int(b.get("starts", 0)))
	for i in range(0, 480, 5):
		print("SHAKELOG d=%.1f %s" % [lanes[0].d, lanes[0].log[i]])
	print("SHAKE_DONE worst=%d" % worst)
	quit(0)


func _nearest(p: Node3D) -> float:
	var out := 99.0
	for o: Node in root.get_children():
		if o != p and o is CharacterBody3D and not o.is_in_group(&"player"):
			out = minf(out, (o as Node3D).global_position.distance_to(p.global_position))
	return out
