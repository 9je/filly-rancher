extends SceneTree
## WHERE ONE PONY'S FIRST FRAME GOES (lag 1A): each step of building a body, in ms, the first
## time and the second.   gpu_run.sh cost ... -- --ponies=a,b     COST_DONE


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ids := PackedStringArray(["lyra", "fluttershy", "bonbon", "rainbowdash", "trixie"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ponies="):
			ids = a.substr(9).split(",")
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 3, 12), Vector3.ZERO)
	for i in 30:
		await process_frame
	for id in ids:
		var data: PonyData = load("res://data/ponies/%s.tres" % id)
		var keep := load(data.model_path)
		for i in 5:
			await process_frame
		for pass_n in 2:
			var t := [Time.get_ticks_usec()]
			var inst: Node3D = (keep as PackedScene).instantiate()
			t.append(Time.get_ticks_usec())
			inst.free()
			t.append(Time.get_ticks_usec())
			var body := PonyVisuals.build(data)
			t.append(Time.get_ticks_usec())
			PonyLod.apply(body)
			t.append(Time.get_ticks_usec())
			ToonStyler.style(body, &"pony", {})
			t.append(Time.get_ticks_usec())
			root.add_child(body)
			t.append(Time.get_ticks_usec())
			await process_frame
			t.append(Time.get_ticks_usec())
			await process_frame
			t.append(Time.get_ticks_usec())
			var d := func(i: int) -> String: return "%.1f" % ((t[i + 1] - t[i]) / 1000.0)
			print("COST %s #%d instantiate=%s build=%s lod=%s style=%s add=%s frame1=%s frame2=%s" % [id, pass_n + 1, d.call(0), d.call(2), d.call(3), d.call(4), d.call(5), d.call(6), d.call(7)])
			body.queue_free()
			for i in 5:
				await process_frame
	print("COST_DONE")
	quit()
