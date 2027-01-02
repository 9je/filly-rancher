extends SceneTree
## HOW SOON IS SOMEPONY'S GAME ON YOU when you have just loaded? Somebody's save goes into the slot and in by Continue, you come out 6 m
## from a pony with a game and room for it, and press nothing.    -- --people --save=/abs/file.json
## ROOM <pony> began after N s     (14 s of peace, as after waking: ranch.gd AFTER_WAKING)
const Boot := preload("res://scenes/test/ps_boot.gd")
const SaveIO := preload("res://systems/save_io.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--save="):
			DirAccess.copy_absolute(a.substr(7), ProjectSettings.globalize_path(SaveIO.slot_path(0)))
	paused = false
	Cinematic.shared(self).skip()
	var gs: Object = ranch.get("_game_state")
	gs.set("autosave_enabled", false)
	gs.set("world_sync", Callable())
	change_scene_to_file("res://world/ranch.tscn")
	ranch = null
	for i in 5:
		await process_frame
	while ranch == null or ranch.get("boot_done") != true:
		await process_frame
		ranch = current_scene
	ranch.set("_interactive", true)
	var player: CharacterBody3D = ranch.get("player")
	var enc: Node = ranch.get("hunt").get("encounters")
	print("ROOM loaded %s, room %.1f" % [ranch.get("_save_loaded"), ranch.get("_room")])
	var her: Node3D = null
	for p: Node3D in (ranch.get("hunt").get("ponies") as Callable).call():
		if is_instance_valid(p) and enc.call("has_char_game", p) and enc.call("fits", p) and not p.has_meta(&"first_turn") \
				and (her == null or p.global_position.distance_to(player.global_position) < her.global_position.distance_to(player.global_position)):
			her = p
	if her != null:
		var to := (player.global_position - her.global_position) * Vector3(1, 0, 1)
		player.global_position = ranch.call("_ground_point", her.global_position + to.normalized() * 6.0) + Vector3.UP * 0.2
		var t := 0.0
		while t < 40.0 and not enc.call("under_way", her):
			await physics_frame
			t += 1.0 / 60.0
		print("ROOM %s began after %.1f s, room %.1f, menu '%s', paused %s" % [enc.call("_pony_id", her), t, ranch.get("_room"), ranch.call("blocking_menu"), paused])
	print("ROOM_DONE")
	quit()
