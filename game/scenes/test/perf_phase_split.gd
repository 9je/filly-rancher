extends SceneTree
## WHERE THE PHASE-CHANGE STALL GOES (playtest 2026-12-20 P1). perf_transitions.gd measured
## 0.6-2.0 s frames at every phase boundary, all of it in physics (the clock advances there
## and _on_world_phase_changed runs inline). This unhooks the handler, moves the clock, and
## calls each step of the handler by hand with a timer. Prints PHSPLIT lines.
const Boot := preload("res://scenes/test/ps_boot.gd")
var ranch: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	ranch = await Boot.boot(self)
	await Boot.frames(self, 90)
	var world: WorldState = ranch.call("get_world_state")
	var h := Callable(ranch, "_on_world_phase_changed")
	for b in [660.0, 780.0, 1200.0, 1320.0]:
		world.phase_changed.disconnect(h)
		world.set_elapsed(b + 1.0)
		var ph := world.phase()
		print("PHSPLIT --- boundary %d phase=%d" % [int(b), ph])
		if ph == 0:
			_t("postcards", func() -> void: ranch.call("_post_pending_postcards"))
			_t("maybe_end_preview", func() -> void: ranch.call("_maybe_end_preview"))
		if ph == 3:
			_t("escape_artists", func() -> void: ranch.call("_escape_artists"))
		_t("sound_phase", func() -> void: ranch.call("_sound_call", &"ambient_set_phase", [ph]))
		_t("sky_apply", func() -> void: ranch.get("sky_rig").call("apply", world))
		_t("world_line", func() -> void: ranch.call("_show_world_line"))
		var before := {}
		var sp: Node = ranch.get("spawner")
		for p0 in sp.call("get_spawned"):
			before[p0] = true
		_t("refresh_herd", func() -> void: ranch.call("_refresh_herd"))
		var mode := ""
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--freeze="):
				mode = a.substr(9)
		for p1 in sp.call("get_spawned"):
			var is_new := not before.has(p1)
			var is_leaving: bool = p1.call("is_leaving")
			if (mode == "new" and is_new) or (mode == "leaving" and is_leaving) or (mode == "hide_new" and is_new):
				if mode == "hide_new":
					p1.visible = false
				else:
					p1.process_mode = Node.PROCESS_MODE_DISABLED
		_t("collector", func() -> void: ranch.call("_maybe_serve_collector"))
		_t("collection_day", func() -> void: ranch.call("_maybe_run_collection_day"))
		_t("advance_story", func() -> void: ranch.call("advance_story"))
		_t("requisition", func() -> void: ranch.call("_maybe_serve_requisition"))
		_t("refresh_sunny", func() -> void: ranch.call("_refresh_sunny"))
		if ph == 0:
			_t("escapees_home", func() -> void: ranch.call("_escapees_come_home"))
			_t("depot_cart", func() -> void: ranch.call("_depot_cart"))
			_t("act3_dawn", func() -> void: ranch.call("_act3_dawn"))
			_t("ripen", func() -> void:
				if ranch.get("forage") != null: ranch.get("forage").call("ripen_all"))
			_t("thin_meadows", func() -> void: ranch.call("_thin_the_meadows"))
		world.phase_changed.connect(h)
		# What lands on the frames after (deferred calls, first draws of new ponies).
		var last := Time.get_ticks_usec()
		for i in 40:
			await process_frame
			var now := Time.get_ticks_usec()
			var ms := (now - last) / 1000.0
			if ms > 50.0:
				print("PHSPLIT   frame+%d %.1f ms" % [i, ms])
			last = now
		await Boot.frames(self, 60)
	print("PHSPLIT_OK")
	FileAccess.open("/home/admin/Documents/filly-rancher/scratchpad/phsplit.done", FileAccess.WRITE).store_string("ok")
	quit(0)


func _t(tag: String, f: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	f.call()
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	print("PHSPLIT %-18s %8.1f ms%s" % [tag, ms, "  <<<" if ms > 30.0 else ""])
