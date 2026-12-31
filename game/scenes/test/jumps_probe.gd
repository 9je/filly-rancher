extends SceneTree
## EVERY JUMP LANDS (world/jumps.gd): JUMP <what> ok|BAD why   JUMPS_DONE <bad>    headless, --fixed-fps 60   -- --people [--only=stories|games] [--ids=a,b]
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	ranch.set("_interactive", true)
	var J: GDScript = load("res://world/jumps.gd")
	var j: RefCounted = J.new(ranch)
	var enc: Object = ranch.get("hunt").get("encounters")
	var player: Node3D = ranch.get("player")
	var bad := 0
	var all := OS.get_cmdline_user_args()
	var ids: PackedStringArray = []
	for a in all:
		if a.begins_with("--ids="):
			ids = a.substr(6).split(",")
	if not all.has("--only=games"):
		for id: StringName in J.call("stories"):
			if not ids.is_empty() and not ids.has(String(id)):
				continue
			var ok: bool = await j.call("story", id)
			for i in 120:
				await physics_frame
			print("JUMP story %s %s at %s day %d, paused %s, menu '%s', scene %s" % [id, "ok" if ok else "BAD no place", player.global_position.round(), int(ranch.get("_world").call("cycle_index")) + 1, paused, ranch.call("blocking_menu"), Cinematic.is_playing()])
			bad += int(not ok)
	if not all.has("--only=stories"):
		for id: StringName in J.call("games"):
			if not ids.is_empty() and not ids.has(String(id)):
				continue
			var ok: bool = j.call("game", id)
			var began := false
			for i in 720:
				await physics_frame
				for g: Variant in (enc.get("_games") as Dictionary).values():
					began = began or is_instance_valid(g) and String((g.get_script() as Script).resource_path).get_file().get_basename() == String(id)
				if began:
					break
			if not began:
				for p: Node3D in ranch.get("spawner").call("get_spawned"):
					if p.call("get_data") != null and p.call("get_data").id == id:
						print("  she is %.1f m off, metas %s, turn waits %s, may begin %s, at a game %s" % [p.global_position.distance_to(player.global_position), p.get_meta_list(), enc.call("wait_turn", p), enc.call("_may_begin", p, 5.0, 0.1), ranch.call("at_a_game")])
			print("JUMP game %s %s" % [id, "ok" if ok and began else "BAD never began (placed %s, on now %s, phase %s)" % [ok, (enc.get("_games") as Dictionary).size(), ranch.get("_world").call("phase")]])
			bad += int(not (ok and began))
	print("JUMPS_DONE %d" % bad)
	quit()
