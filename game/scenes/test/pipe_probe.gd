extends SceneTree
## WHAT MAKES THE WORLD'S PIPELINES BUILD AGAIN AFTER LOAD (lag 1A: 79 at once, a 654 ms frame on
## a cold PC, perf_cold.gd). Counts do not depend on the disk caches, so this runs warm: visits
## each place, then tries each global lighting feature by itself.
##   PIPE <what> surface=+n draw=+n lights=<shadow lamps showing>      PIPE_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
var ranch: Node3D
var player: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _now() -> Array[int]:
	return [int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)),
		int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)),
		int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))]


func _lamps() -> String:
	var out: Array[String] = []
	for l: Light3D in ranch.find_children("*", "Light3D", true, false):
		if l.shadow_enabled and l.is_visible_in_tree():
			out.append(str(ranch.get_path_to(l)).right(40))
	return ",".join(out)


func _watch(what: String, frames := 25) -> void:
	var a := _now()
	var worst := 0.0
	var fresh: Array[String] = []
	var note := func(n: Node) -> void:
		if n is GeometryInstance3D and fresh.size() < 40:
			fresh.append("%s/%s" % [n.get_parent().name if n.get_parent() != null else &"", n.name])
	node_added.connect(note)
	for i in frames:
		var t := Time.get_ticks_usec()
		await process_frame
		worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
	var b := _now()
	node_added.disconnect(note)
	if b != a:
		print("PIPE_NEW ", " ".join(fresh))
	print("PIPE %s surface=+%d draw=+%d mesh=+%d worst=%.0f lights=%s" % [what, b[0] - a[0], b[1] - a[1], b[2] - a[2], worst, _lamps()])


func _run() -> void:
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	player = ranch.get("player")
	print("PIPE_AT_BOOT ", _now())
	await _watch("stand", 60)
	for b: Node3D in ranch.get_node("Buildings").get_children():
		player.global_position = b.global_position + b.global_basis.z * 9.0 + Vector3(0, 1.0, 0)
		await _watch("outside " + b.name)
		player.global_position = b.global_position + Vector3(0, 1.0, 0)
		await _watch("inside " + b.name)
	player.global_position = Vector3(-86, 3, -10)
	await _watch("cold11 s19")
	player.global_position = Vector3(-71, 9, 43)
	await _watch("cold11 s20")
	var world: Object = ranch.get("_world")
	world.call("set_elapsed", 200.0)
	await _watch("day", 60)
	world.call("set_elapsed", 830.0)
	await _watch("night", 60)
	for mode in 2:
		var l := OmniLight3D.new()
		l.shadow_enabled = true
		l.omni_shadow_mode = mode as OmniLight3D.ShadowMode
		ranch.add_child(l)
		l.global_position = player.global_position + Vector3(0, 3, 0)
		await _watch("omni " + ("paraboloid" if mode == 0 else "cube"))
		l.queue_free()
	var spot := SpotLight3D.new()
	spot.shadow_enabled = true
	ranch.add_child(spot)
	spot.global_position = player.global_position + Vector3(0, 3, 0)
	await _watch("spot")
	print("PIPE_DONE")
	quit()
