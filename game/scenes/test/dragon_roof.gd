extends SceneTree
## What the walk over the whole ranch for the pipe with the thin smoke costs, and where that pipe is (world/dragonshy.gd roof()).   ROOF_DONE


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	await create_timer(4.0).timeout
	var c := Time.get_ticks_usec()
	var back := ranch.find_child("SunnyBack", true, false) as Node3D
	print("ROOF find_child %d us, %s, var %s" % [Time.get_ticks_usec() - c, back, ranch.get("_sunny_back")])
	c = Time.get_ticks_usec()
	var all := ranch.find_children("Pipe", "MeshInstance3D", true, false)
	print("ROOF find_children %d us, %d pipes" % [Time.get_ticks_usec() - c, all.size()])
	for n: MeshInstance3D in all:
		var box := n.global_transform * n.get_aabb()
		print("ROOF %s %.1v from it %.1f" % [ranch.get_path_to(n), box.get_center(), box.get_center().distance_to(back.global_position)])
	var d: Object = ranch.call("dragonshy")
	for k in 2:
		c = Time.get_ticks_usec()
		var at: Vector3 = d.call("roof")
		print("ROOF roof() %.2v in %d us" % [at, Time.get_ticks_usec() - c])
	print("ROOF_DONE")
	quit()
