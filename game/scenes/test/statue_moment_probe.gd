extends SceneTree
## THE MANE SIX STATUE'S ARRIVAL (N56): marks the six caught, waits for the moment, keeps frames.
##   --out=<abs dir>     STATUE played <bool> stands <m off its spot> control <bool>    STATUE_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await preload("res://scenes/test/ps_boot.gd").boot(self)
	var until := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < until:
		if bool(ranch.get("boot_done")) and ranch.get("people") != null:
			break
		await process_frame
	paused = false
	ranch.set("_interactive", true)
	ranch.call("_place_player", Vector3(-30, 2, 30), 0.0)
	var comp: Compendium = ranch.get("_game_state").compendium
	for id: StringName in [&"twilight", &"rainbowdash", &"fluttershy", &"pinkiepie", &"applejack", &"rarity"]:
		comp.mark_caught(id)
	var cin := Cinematic.shared(self)
	var played := false
	var shots := 0
	for i in 1200:
		await process_frame
		if cin.playing:
			played = true
			if i % 18 == 0 and out != "" and DisplayServer.get_name() != "headless":
				preload("res://scenes/test/shot_image.gd").of(root).save_jpg(out.path_join("%02d.jpg" % shots), 0.9)
				shots += 1
		elif played:
			break
	var ppl: Node = ranch.get("people")
	print("STATUE_WHY people %s talking %s no_menu %s palace %s floor %s" % [ppl != null, ppl != null and ppl.is_talking(), ranch.call("_no_other_menu_open"), ranch.get("_in_palace"), (ranch.get("player") as CharacterBody3D).is_on_floor()])
	var st: Node3D = ranch.call("_statue_node", &"statue_rainbowdash")
	var at := RnlLayout.home(Decor.find(&"statue_rainbowdash").at)
	print("STATUE played %s stands %.2f visible %s control %s" % [played, Vector2(st.global_position.x - at.x, st.global_position.z - at.z).length(), st.visible, not cin.playing])
	print("STATUE_DONE")
	quit(0)
