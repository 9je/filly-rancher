extends SceneTree
## Every large mesh of the town and where it stands: TNM name (x, z) size. For picking places.
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	for n: Node in ranch.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		var b := m.global_transform * m.get_aabb()
		var c := b.get_center()
		if b.size.y > 3.5 and maxf(b.size.x, b.size.z) < 40.0 and absf(c.x) < 160.0 and absf(c.z) < 160.0 and c.y > -5.0:
			print("TNM %s|%s (%.1f, %.1f) %.1fx%.1fx%.1f" % [m.get_parent().name, m.name, c.x, c.z, b.size.x, b.size.y, b.size.z])
	print("TNM_DONE")
	quit()
