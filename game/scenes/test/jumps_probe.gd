extends SceneTree
## EVERY JUMP LANDS (world/jumps.gd): JUMP <what> ok|BAD why   JUMPS_DONE <bad>    headless, --fixed-fps 60   [--only=stories|games]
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
	if not all.has("--only=games"):
		for id: StringName in J.call("stories"):
			var ok: bool = await j.call("story", id)
			for i in 120:
				await physics_frame
			print("JUMP story %s %s at %s day %d, paused %s, menu '%s', scene %s" % [id, "ok" if ok else "BAD no place", player.global_position.round(), int(ranch.get("_world").call("cycle_index")) + 1, paused, ranch.call("blocking_menu"), Cinematic.is_playing()])
			bad += int(not ok)
	if not all.has("--only=stories"):
		for id: StringName in J.call("games"):
			var ok: bool = j.call("game", id)
			var began := false
			for i in 720:
				await physics_frame
				for g: Variant in (enc.get("_games") as Dictionary).values():
					began = began or is_instance_valid(g) and String((g.get_script() as Script).resource_path).get_file().get_basename() == String(id)
				if began:
					break
			print("JUMP game %s %s" % [id, "ok" if ok and began else "BAD never began"])
			bad += int(not (ok and began))
	print("JUMPS_DONE %d" % bad)
	quit()
