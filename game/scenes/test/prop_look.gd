extends SceneTree
## PROP LOOK (lag work N5, prop_detail.gd): close-ups of trimmed props for the before/after look.
## Writes <out>/<key>.png for each key, camera `dist` metres off its first placement, at eye
## height. Args: --out=DIR [--no-prop-trim]. Prints PROPLOOK_DONE.
const Boot := preload("res://scenes/test/ps_boot.gd")
const SHOTS := [["rnl_pool_table_chair", 2.6], ["rnl_lamppost", 5.0], ["rnl_appleacres_tree_new1_revamp", 9.0],
	["rnl_tree2_revamp", 12.0], ["rnl_sweetapple_applebucket", 3.0], ["rnl_jaketree3_revamp", 10.0]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	while Cinematic.shared(self).playing:
		await process_frame
	var rnl := ranch.find_child("Rnl", true, false) as Node3D
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/converted/rnl/placements.json"))
	var cam := Camera3D.new()
	cam.fov = 50.0
	root.add_child(cam)
	cam.current = true
	for s: Array in SHOTS:
		var key: String = s[0]
		var xf: Array = (data[key] as Dictionary)["xf"][0]
		var o: Vector3 = load("res://world/rnl_world.gd").to_godot(xf).origin
		var aabb: Array = (data[key] as Dictionary)["aabb"]
		var sc := Vector3(float(xf[0][0]), float(xf[0][1]), float(xf[0][2])).length()
		var h := (float(aabb[1][2]) - float(aabb[0][2])) * sc
		var at := rnl.global_transform * o
		var dist: float = s[1]
		var eye := at + Vector3(dist * 0.8, maxf(1.6, h * 0.5), dist * 0.6)
		cam.global_position = eye
		cam.look_at(at + Vector3(0, h * 0.45, 0))
		for i in 20:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, key])
		print("PROPLOOK %s at=%s h=%.1f" % [key, at, h])
	print("PROPLOOK_DONE")
	quit(0)
