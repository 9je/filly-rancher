extends SceneTree
## TRIXIE'S CABINET, PHOTOGRAPHED WHERE IT STANDS: from the player's eye and close to, shut and open.
##   -- --out=<abs dir>     SHOT <name> ...   SHOT_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	var player: CharacterBody3D = ranch.get("player")
	var story: Object = ranch.get("_game_state").get("story")
	for f in ["has_scoop", "met_fennel", "cine_trixie", "cab_intro"]:
		story.call("set_flag", f)
	story.call("set_var", "cab_items", 2)
	story.call("set_var", "cab_day", 2)
	ranch.get("_world").call("set_elapsed", 1200.0 * 2 + 330.0)
	var it: Node3D = ranch.call("vanishing_cabinet")
	player.global_position = it.call("stage_at") + Vector3(-9, 0.6, 14)
	for i in 240:
		await process_frame
	var cab: Node3D = it.get("_cab")
	var cam := Camera3D.new()
	root.add_child(cam)
	for e: Array in [["eye", Vector3(2.6, 2.0, 6.2), Vector3(-0.6, 1.4, 0), 60.0, 1.75], ["open", Vector3(-0.5, 1.7, 4.6), Vector3(0, 1.45, 0), 46.0, 1.75],
			["shut", Vector3(1.5, 1.8, 4.4), Vector3(0, 1.45, 0), 46.0, 0.0], ["inside", Vector3(-0.35, 1.5, 2.6), Vector3(0, 1.25, 0), 50.0, 1.75],
			["crown", Vector3(-1.0, 2.3, 2.7), Vector3(0, 2.25, 0.3), 46.0, 0.0], ["shelf", Vector3(4.0, 1.7, 1.6), Vector3(0.4, 1.3, 0), 46.0, 1.75],
			["back", Vector3(-3.4, 1.8, -3.2), Vector3(0, 1.3, 0), 48.0, 0.0]]:
		it.call("_doors_to", e[4])
		cam.global_position = cab.to_global(e[1])
		cam.look_at(cab.to_global(e[2]))
		cam.fov = e[3]
		cam.make_current()
		for n: Node in get_nodes_in_group(&"pony_body"):
			if (n as Node3D).global_position.distance_to(cab.global_position) < 9.0:
				(n as Node3D).visible = false
		for i in 12:
			await process_frame
		root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, e[0]], 0.93)
		print("SHOT ", e[0])
	print("SHOT_DONE")
	quit()
