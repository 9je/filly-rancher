extends SceneTree
## LOWEST, THE LAST SAVE LOADED AGAIN, THEN HIGH: every ink line and every shadow is back (2026-12-31: a third of both was gone
## for the rest of the run). Also counts what is in reach of you on each preset, as the budget has it. Headless is enough.
##   -- --as-seen     LOWR .. lines, "BAD" is a failure, LOWR_DONE. (Without --as-seen most things have no line at all.)
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _wait(secs: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		await process_frame


## (The places of the valley are put up one by one after the loading screen.)
func _built() -> void:
	var had := -1
	var still := 0
	for i in 60:
		await _wait(3.0)
		var n := current_scene.find_children("*", "GeometryInstance3D", true, false).size()
		still = still + 1 if absi(n - had) < 12 else 0
		had = n
		var places := current_scene.get_node_or_null(^"ValleyPlaces")
		var up: bool = places != null and places.call("ready_all")
		if still >= 4 and up and current_scene.get("_barrels") != null:
			print("LOWR all of it is up after %d s, %d things" % [i * 3 + 3, n])
			return
		if i % 8 == 7:
			var shown := []
			for c in current_scene.get_children():
				if c is CanvasLayer and (c as CanvasLayer).visible and c.process_mode != Node.PROCESS_MODE_INHERIT:
					shown.append(c.name)
			print("LOWR waiting: preset %d paused %s film %s interactive %s, places left %s reads %s, barrels %s, over it %s" % [(current_scene.get("_settings") as Object).get("quality"), paused,
				Cinematic.is_playing(), current_scene.get("_interactive"), (places.get("_todo") as Array).size() if places != null else -1,
				(places.get("_reads") as Array).size() if places != null else -1, current_scene.get("_barrels") != null, shown])
	print("LOWR BAD it never stood still (%d things)" % had)


func _check(ok: bool, what: String) -> void:
	print("LOWR %s%s" % ["" if ok else "BAD ", what])


func _preset(q: int) -> void:
	var s: Object = current_scene.get("_settings")
	s.set("quality_auto", false)
	s.set("quality", q)
	current_scene.call("_on_settings_changed")
	# (With no screen settings.gd's apply_graphics() stops before it gets there.)
	current_scene.find_child("RenderBudget", true, false).call("set_quality", q)
	await _wait(1.0)


## Things that have a line, that throw a shadow, and materials the renderer was told to leave the line out of.
var lines_of := {}
var cast_of := {}


## Under which two nodes a thing hangs (made-up names without their numbers).
func _root_of(g: Node) -> String:
	var way := String(current_scene.get_path_to(g)).split("/")
	return RegEx.create_from_string("[@0-9]+").sub("/".join(way.slice(0, mini(2, way.size()))), "#", true)


func _diff(what: String, a: Dictionary, b: Dictionary) -> void:
	for k: String in a.keys() + b.keys().filter(func(x: String) -> bool: return not a.has(x)):
		if absi(int(a.get(k, 0)) - int(b.get(k, 0))) > 2:
			print("LOWR differs, %s: %d -> %d %s" % [what, a.get(k, 0), b.get(k, 0), k])


func _count() -> Dictionary:
	lines_of = {}
	cast_of = {}
	var lines := 0
	var cast := 0
	for n in current_scene.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			cast += 1
			cast_of[_root_of(g)] = int(cast_of.get(_root_of(g), 0)) + 1
		var mesh: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else null
		if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
		for i in mesh.get_surface_count() if mesh != null else 0:
			var m := (g as MeshInstance3D).get_active_material(i) if g is MeshInstance3D else (g.material_override if g.material_override != null else mesh.surface_get_material(i))
			if m != null and m.next_pass != null:
				lines += 1
				lines_of[_root_of(g)] = int(lines_of.get(_root_of(g), 0)) + 1
	var off: Variant = (load("res://systems/render_budget.gd") as GDScript).get("lineless")
	return {"lines": lines, "cast": cast, "left_out": (off as Dictionary).size() if off is Dictionary else -1}


func _in_reach() -> String:
	var at := (current_scene.get("player") as Node3D).global_position
	var n := 0
	var small := 0
	for g: GeometryInstance3D in get_nodes_in_group(&"render_budgeted"):
		if g.is_visible_in_tree() and (g.visibility_range_end <= 0.0 or (g.global_transform * g.get_aabb().get_center()).distance_to(at) < g.visibility_range_end):
			n += 1
			small += int(float(g.get_meta(&"rb_size", 9.0)) < 1.5 and not g is MultiMeshInstance3D)
	return "%d things in reach, %d of them small ones by themselves" % [n, small]


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	await _built()
	var first := _count()
	# --high: the same loads, and never on Lowest.
	for q: int in [2] if OS.get_cmdline_user_args().has("--high") else [2, 1, 0, -1]:
		await _preset(q)
		print("LOWR preset %d: %s %s" % [q, _in_reach(), _count()])
	_check(int(_count().left_out) > 0, "on Lowest the lines are left out")
	ranch.set("_interactive", true)
	# The loading screen's tour of the shaders waits for pictures, and nobody draws any (ps_boot.gd does this for the first boot only):
	# the reloaded ranch stayed paused, half of it never put up.
	process_frame.connect(func() -> void: RenderingServer.frame_post_draw.emit())
	print("LOWR saved: ", (ranch.get("_game_state") as Object).call("save_to_slot"))
	var old := ranch.get_instance_id()
	ranch.call("_on_load_requested")
	var t := Time.get_ticks_msec()
	while (current_scene == null or current_scene.get_instance_id() == old or current_scene.get("boot_done") != true) and Time.get_ticks_msec() - t < 240000:
		await process_frame
	_check(current_scene != null and current_scene.get_instance_id() != old, "loaded again")
	await _built()
	var low := _count()
	_check(int(low.left_out) > 0, "still Lowest: %s" % low)
	await _preset(2)
	var after := _count()
	print("LOWR High after it: ", after)
	# The same ranch, loaded on High and never on Lowest.
	old = current_scene.get_instance_id()
	current_scene.set("_interactive", true)
	current_scene.call("_on_load_requested")
	t = Time.get_ticks_msec()
	while (current_scene == null or current_scene.get_instance_id() == old or current_scene.get("boot_done") != true) and Time.get_ticks_msec() - t < 240000:
		await process_frame
	await _built()
	var was_lines := lines_of
	var was_cast := cast_of
	var clean := _count()
	_diff("line", was_lines, lines_of)
	_diff("shadow", was_cast, cast_of)
	print("LOWR loaded on High: ", clean)
	_check(int(after.left_out) <= 0 and minf(after.lines, clean.lines) > first.lines * 0.95, "every line is back")
	_check(minf(after.cast, clean.cast) > first.cast * 0.95, "every shadow is back")
	print("LOWR_DONE")
	quit()
