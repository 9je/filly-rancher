extends SceneTree
## HOW FAR APART THE WILD PONIES STAND on the real ranch, hour after hour (owner 2026-12-24: "ponies piling up").
##   -- [--seeds=4]     APART_DONE
var ranch: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	ranch = (load("res://world/ranch.tscn") as PackedScene).instantiate()
	root.add_child(ranch)
	for i in 900:
		await process_frame
		if i > 200 and ranch.get("spawner") != null and int(ranch.get("spawner").call("pending_arrivals")) == 0:
			break
	var sp: Node3D = ranch.get("spawner")
	print("APART room for: twilight %.1f limestone %.1f" % [load("res://char_games/registry.gd").size_of(&"twilight"), load("res://char_games/registry.gd").size_of(&"limestonepie")])
	var Reg: GDScript = load("res://char_games/registry.gd")
	var all: Array[float] = []
	for seed_no in 6:
		sp.set("spawn_seed", 100 + seed_no * 17)
		var pts: Array = []
		for marker: Node in sp.call("get_markers"):
			for i in int(marker.get("spawn_count")):
				pts.append([marker, i])
		# Where she would stand, one after the other, each a body in the way of the next.
		var made: Array[Node3D] = []
		var old: Array = (sp.get("_spawned") as Array).duplicate()
		(sp.get("_spawned") as Array).clear()
		var slot := 0
		for p: Array in pts:
			var t := Time.get_ticks_usec()
			var at: Vector3 = sp.call("_ground_point", p[0], slot, 6.0)
			slot += 1
			var took := (Time.get_ticks_usec() - t) / 1000.0
			var near: float = sp.call("apart_from", at)
			all.append(near)
			print("APART seed %d %s near %.1f ground %.1f at %.0f,%.0f room %.1f ms %.1f" % [seed_no, (p[0] as Node).name, near, sp.call("_ground_near", at), at.x, at.z, float(load("res://world/open_ground.gd").call("room", at.x, at.z)), took])
			var d := (load("res://actors/pony/pony.tscn") as PackedScene).instantiate() as Node3D
			d.process_mode = Node.PROCESS_MODE_DISABLED
			d.position = sp.to_local(at)
			sp.add_child(d)
			made.append(d)
			(sp.get("_spawned") as Array).append(d)
		for d in made:
			d.free()
		(sp.get("_spawned") as Array).clear()
		(sp.get("_spawned") as Array).append_array(old.filter(func(o: Variant) -> bool: return is_instance_valid(o)))
	all.sort()
	print("APART under8 %d" % all.filter(func(v: float) -> bool: return v < 8.0).size())
	print("APART n %d least %.1f tenth %.1f middle %.1f under14 %d fallback %d" % [all.size(), all[0], all[all.size() / 10], all[all.size() / 2], all.filter(func(v: float) -> bool: return v < 14.0).size(), int(sp.get("_fallback_placements"))])
	print("APART_DONE" if all[0] >= 8.0 else "APART_FAIL %.1f" % all[0])
	quit()
