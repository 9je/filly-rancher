extends SceneTree
## WHAT THE PLACES BETWEEN THE PLACES COST (lag 1A; world/valley_places.gd).
##   look.sh valley_cost valley_cost VALLEY_COST_DONE 60 --boot-times
## Every piece's milliseconds as it went up, and at each place 240 frames with it drawn and running, and 240 without.
const Boot := preload("res://scenes/test/ps_boot.gd")
const Shot := preload("res://scenes/test/shot_image.gd")
const SPOTS := {"river": [-8.0, 44.0], "leaves": [-103.0, 66.0], "temple": [-103.0, 109.5], "ice": [62.5, -122.0], "hearts": [-2.0, -113.0], "cloud": [96.0, 8.0], "star": [-65.0, -88.5], "tom": [103.0, -69.0], "falls": [120.0, 78.0], "dogs": [-104.5, -99.0], "frogs": [-3.4, 98.0]}
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
	_run.call_deferred()


func _frames(n: int) -> Array[float]:
	var ms: Array[float] = []
	var t := Time.get_ticks_usec()
	for i in n:
		await process_frame
		ms.append((Time.get_ticks_usec() - t) / 1000.0)
		t = Time.get_ticks_usec()
	ms.sort()
	return ms


func _run() -> void:
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get("_world") as Object).call("pin", 1, 0)
	var v: Node3D = ranch.call("valley_places")
	while not bool(v.call("ready_all")):
		await process_frame
	var took: Array = v.get("took")
	took.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("VALLEY_PIECES %d, over 8 ms: %d, all %.0f ms" % [took.size(), took.filter(func(a: Array) -> bool: return a[0] > 8.0).size(), took.reduce(func(s: float, a: Array) -> float: return s + a[0], 0.0)])
	for a: Array in took.slice(0, 12):
		print("VALLEY_PIECE %5.1f ms  %s %s" % a)
	var player: CharacterBody3D = ranch.get("player")
	var rig: Object = ((ranch.get("hunt") as Object).get("encounters") as Object).get("rig")
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var n := 0
	for id: String in SPOTS:
		var at := Vector2(SPOTS[id][0], SPOTS[id][1])
		var place: Node3D = (v.get("up") as Dictionary)[id]
		var m: Vector2 = place.call("mid")
		var y := float((ranch.get("rnl_world") as Object).call("height_at", at.x, at.y))
		player.global_position = Vector3(at.x, 26.6 if id == "star" else y + 0.1, at.y)
		player.velocity = Vector3.ZERO
		rig.call("reset_look", atan2(at.x - m.x, at.y - m.y))
		await _frames(200)
		var got := {true: [] as Array[float], false: [] as Array[float]}
		# (Turn about, so that what else the machine does falls on both.)
		for k in 4:
			for on: bool in [true, false]:
				place.visible = on
				place.set_process(on)
				place.set_physics_process(on)
				await _frames(12)
				(got[on] as Array).append_array(await _frames(60))
		place.visible = true
		var line := "VALLEY_COST %-7s" % id
		for on: bool in [true, false]:
			var ms: Array = got[on]
			ms.sort()
			line += "  %s median %.1f p95 %.1f worst %.1f ms" % ["with" if on else "without", ms[ms.size() / 2], ms[int(ms.size() * 0.95)], ms[-1]]
		print(line)
		Shot.of(root).save_jpg(out.path_join("f_%04d.jpg" % n), 0.9)
		n += 1
	print("VALLEY_COST_DONE")
	quit()
