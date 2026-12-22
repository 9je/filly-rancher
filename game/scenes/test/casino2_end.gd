extends SceneTree
## N58: Day 4 dawns while she is in the casino: no card. She walks out: a lead-up, then the end.
const Boot := preload("res://scenes/test/laneb_boot.gd")
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _fail(why: String) -> void:
	print("INFO FAIL ", why)
	print("CASINO2_END_DONE")
	quit(1)


func _shown(r: Node) -> bool:
	var card: Node = r.get("_preview_end")
	return card != null and bool(card.get("visible"))


func _wait(secs: float) -> void:
	await create_timer(secs, true).timeout


func _run() -> void:
	var r: Node = await Boot.boot(self)
	if r == null:
		return _fail("no ranch")
	var gs: Node = r.get("_game_state")
	(gs.story.flags as Dictionary).erase("preview_end")
	var world: Object = r.get("_world")
	print("INFO day ", int(world.call("cycle_index")) + 1)
	gs.story.set_flag("palace_open")
	r.call("_move_into_palace")
	r.call("_maybe_end_preview")
	for i in 6:
		print("INFO in_palace=", r.get("_in_palace"), " free=", r.call("_free_for_the_end"))
		await _wait(1.5)
	print("INFO in palace 9 s: shown=", _shown(r), " film=", Cinematic.is_playing(), " waiting=", r.get("_preview_end_waiting"))
	if _shown(r) or Cinematic.is_playing() or not bool(r.get("_preview_end_waiting")):
		return _fail("not waiting in the palace")
	await Boot.shot(self, out.path_join("a_palace.png"), 2)
	r.call("_move_out_of_palace")
	var t0 := Time.get_ticks_msec()
	while bool(r.get("_preview_end_waiting")) and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
		if not FileAccess.file_exists(out.path_join("b_lead.png")) and Time.get_ticks_msec() - t0 > 5500:
			await Boot.shot(self, out.path_join("b_lead.png"), 1)
	print("INFO out to film s: ", float(Time.get_ticks_msec() - t0) / 1000.0)
	await _wait(3.0)
	await Boot.shot(self, out.path_join("c_film.png"), 1)
	t0 = Time.get_ticks_msec()
	while not _shown(r) and Time.get_ticks_msec() - t0 < 25000:
		await process_frame
	await _wait(3.0)
	await Boot.shot(self, out.path_join("d_card.png"), 1)
	print("INFO shown=", _shown(r))
	print("CASINO2_END_DONE")
	quit(0)
