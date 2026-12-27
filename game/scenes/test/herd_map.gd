extends SceneTree
## WHO IS WHERE, AND CAN YOU GET TO THEM (owner 2026-12-26: "a bit boring with the spread out ponies"): each morning, the wild
## ponies in the regions that are open, how far each is from the next, and how far you walk from your door.
##   headless -- [--day=1]   HERD_MAP_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var day := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--day="):
			day = int(a.substr(6))
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get("_world") as Object).call("set_elapsed", (day - 1) * 1200.0 + 60.0)
	for i in 240:
		await process_frame
	var regions: Array[String] = []
	for id: StringName in [&"ranch", &"orchard", &"lake", &"everfree", &"nightmeadow"]:
		if bool(ranch.call("is_region_open", id)):
			regions.append(String(id))
	print("OPEN day %d: %s" % [day, regions])
	for z: Node in ranch.get_node(^"Zones").get_children():
		print("ZONE %s %s at %s r %.0f named %s stock %s" % [z.name, z.get("zone_id"), Vector2((z as Node3D).global_position.x, (z as Node3D).global_position.z).round(), z.get("spawn_radius"), z.get("spawn_count"), z.get("stock_count")])
	var home := ranch.get_node(^"Buildings/Farmhouse") as Node3D
	var at: Array[Vector3] = []
	var said: Array[String] = []
	for n: Node in get_nodes_in_group(&"pony_body"):
		if n.has_method("get_data") and n.call("get_data") != null and not n.is_in_group(&"penned") and (n as Node3D).is_visible_in_tree():
			at.append((n as Node3D).global_position)
			said.append(String(n.call("get_data").id))
	for i in at.size():
		var near := INF
		for j in at.size():
			if i != j:
				near = minf(near, Vector2(at[i].x - at[j].x, at[i].z - at[j].z).length())
		print("PONY %s at (%.0f, %.0f) from the door %.0f m, to the next %.0f m" % [said[i], at[i].x, at[i].z, at[i].distance_to(home.global_position), near])
	print("HERD_MAP_DONE")
	quit()
