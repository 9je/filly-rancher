extends SceneTree
## WHAT EACH FAR PLACE COSTS (video memory, memory, nodes): every one built and entered in turn, left, then freed.
## On the GPU.   -s res://scenes/test/places_mem.gd -- --open-all --out=<abs file>     PLACES_DONE
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _say(tag: String) -> void:
	var line := "PLACES %-22s vram=%5.0f tex=%5.0f buf=%5.0f static=%5.0f nodes=%d" % [tag,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0,
		OS.get_static_memory_usage() / 1048576.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]
	print(line)
	if out != "":
		var f := FileAccess.open(out, FileAccess.READ_WRITE if FileAccess.file_exists(out) else FileAccess.WRITE)
		f.seek_end()
		f.store_line(line)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	await _wait(240)
	_say("valley")
	var vars := {"deep_everfree": "_deep", "tide_beach": "_beach", "crystal_caves": "_caves", "appleloosa": "_apple", "cloudsdale": "_cloud", "canterlot": "_gala", "ghastly_gorge": "_gorge"}
	for id: String in vars:
		var place: Node3D = ranch.call(id)
		await _wait(60)
		_say(id + " shell")
		if place.has_method("show_for_probe"):
			place.call("show_for_probe")
		else:
			place.call("_build")
		await _wait(200)
		_say(id + " in")
		if place.has_method("step_in") and bool(place.get("inside")):
			place.call("step_in", false)
		elif place.has_method("be_inside") and bool(place.get("inside")):
			place.call("be_inside", false)
		await _wait(120)
		_say(id + " left")
	for id: String in ["cloudsdale", "appleloosa", "crystal_caves", "tide_beach", "ghastly_gorge"]:
		var place: Node3D = ranch.get(vars[id])
		ranch.set(vars[id], null)
		place.queue_free()
		await _wait(120)
		_say(id + " freed")
	print("PLACES_DONE")
	quit()
