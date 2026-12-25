extends SceneTree
## PHOTOS OF A PLACE, before anything is put there: boots the ranch, takes one picture per eye.
##   -- --out=<abs dir> --eyes=x,z,up,tx,tz,tup;...  [--day=1] [--at=330]      LOOK_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var named := "%02d.jpg"
	var eyes := PackedStringArray()
	var day := 1
	var at := 330.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--frames="): # (scratchpad/look.sh)
			out = a.substr(9)
			named = "f_%04d.jpg"
		elif a.begins_with("--eyes="):
			eyes = a.substr(7).split(";")
		elif a.begins_with("--day="):
			day = int(a.substr(6))
		elif a.begins_with("--at="):
			at = float(a.substr(5))
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	# Nopony's story starts while it looks.
	for f in ["stray_met", "stray_told", "stray_down", "rec_met", "rec_done", "cine_fluttershy", "cine_octavia", "cine_trixie", "cine_pinkiepie", "mail_met"]:
		ranch.get("_game_state").get("story").call("set_flag", f)
	ranch.get("_world").call("set_elapsed", 1200.0 * day + at)
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	var w: Node3D = ranch.get("rnl_world")
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 60.0
	var player: Node3D = ranch.get("player")
	for i in eyes.size():
		var e := eyes[i].split_floats(",")
		player.global_position = Vector3(e[0], float(w.call("height_at", e[0], e[1])) + 0.3, e[1])
		player.visible = false
		cam.global_position = Vector3(e[0], float(w.call("height_at", e[0], e[1])) + e[2], e[1])
		cam.look_at(Vector3(e[3], float(w.call("height_at", e[3], e[4])) + e[5], e[4] + 0.01))
		cam.current = true
		await Boot.frames(self, 25)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(960, 540)
		img.save_jpg(out.path_join(named % i), 0.9)
	print("LOOK_DONE")
	quit()
