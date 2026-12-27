extends SceneTree
## P45 "Side of cloud drop is glitching and flickery": the lens goes slowly along both sides of the cabinet, and a frame is
## held against the next one of the same lens place (a flicker is a change with nothing moving).
##   -s res://scenes/test/cloud_drop_side.gd -- --out=<dir>      CDSIDE_DONE
const Boot := preload("res://scenes/test/laneb_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var r: Node = await Boot.boot(self)
	r.get("_game_state").story.set_flag("palace_open")
	r.call("_move_into_palace")
	var hall: Node3D = r.get("palace_interior")
	var P := load("res://world/palace_interior.gd") as Script
	var at: Vector3 = P.get_script_constant_map()["CLOUD_DROP_AT"]
	var yaw: float = P.get_script_constant_map()["CLOUD_DROP_YAW"]
	Boot.stand(r, hall.call("station_point", &"gem_dig"), hall.to_global(at))
	var cam := Camera3D.new()
	cam.fov = 50.0
	r.add_child(cam)
	(r.get("hud") as CanvasItem if r.get("hud") is CanvasItem else r.get_node("HUD")).set("visible", false)
	for i in 60:
		await process_frame
	var n := 0
	for side: float in [-1.0, 1.0]:
		for i in 24:
			var a := yaw + side * lerpf(0.5, 1.9, i / 23.0)
			cam.global_position = hall.to_global(at + Vector3(sin(a), 0.0, cos(a)) * 2.4 + Vector3.UP * 1.5)
			cam.look_at(hall.to_global(at + Vector3.UP * 1.2))
			cam.make_current()
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out.path_join("s_%03d.jpg" % n), 0.92)
			n += 1
	print("CDSIDE_DONE")
	quit()
