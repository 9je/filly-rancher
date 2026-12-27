extends SceneTree
const OG := preload("res://world/open_ground.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var ranch: Node = (load("res://world/ranch.tscn") as PackedScene).instantiate()
	root.add_child(ranch)
	for i in 400:
		await process_frame
	var sp: Node3D = ranch.get("spawner")
	for m: Node3D in sp.call("get_markers"):
		var c := m.global_position
		var wide: float = sp.call("_reach_of", m)
		var n := [0, 0, 0, 0, 0]
		var good: Array[String] = []
		for x in range(-int(wide), int(wide) + 1, 2):
			for z in range(-int(wide), int(wide) + 1, 2):
				if x * x + z * z > wide * wide:
					continue
				var p := c + Vector3(x, 0, z)
				n[0] += 1
				if OG.room(p.x, p.z) < 0.9 or OG.kept(p.x, p.z) or float(sp.call("_dry_from", p)) > 0.0:
					continue
				n[1] += 1
				var g := bool(sp.call("_game_room", p, 6.0))
				var s := float(sp.call("_by_a_scene", p)) >= 13.0
				n[2] += int(g)
				n[3] += int(s)
				n[4] += int(g and s)
				if g and s and good.size() < 12:
					good.append("%.0f,%.0f" % [p.x, p.z])
		print("ROOMS %s at %.0f,%.0f r %.0f: cells %d stand %d game ground %d off scenes %d both %d %s" % [m.name, c.x, c.z, wide, n[0], n[1], n[2], n[3], n[4], good])
	print("ROOMS_DONE")
	quit()
