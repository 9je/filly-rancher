extends SceneTree
## ONE PONY, FOUR PLACES (docs/AREA_BEACH.md): the same pony from the same lens in the valley, in
## the deep Everfree, at the toll arch and on the beach.   -- --out=<abs dir>   BCAMS_DONE
const FROM := Vector3(2.0, 1.25, -2.9)

var ranch: Node
var player: Node3D
var cam: Camera3D
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	player = ranch.get("player")
	cam = Camera3D.new()
	cam.fov = 48.0
	cam.far = 1500.0
	root.add_child(cam)
	var rnl: Node3D = ranch.get("rnl_world")
	for s: Array in [["valley", 60.0, 20.0, 200.0], ["arch", 121.0, -4.0, 60.0]]:
		await _shot(s[0], Vector3(s[1], float(rnl.call("surface_at", s[1], s[2])) + 0.05, s[2]), s[3])
	var deep: Node3D = ranch.call("deep_everfree")
	deep.call("_build")
	deep.set("inside", true)
	rnl.visible = false
	ranch.call("in_the_wood", true)
	await _shot("everfree", deep.call("at", 0.0, 24.0, 0.05), 40.0)
	deep.set("inside", false)
	rnl.visible = true
	ranch.call("in_the_wood", false)
	var beach: Node3D = ranch.call("tide_beach")
	beach.call("show_for_probe")
	(beach.get("tide") as Object).set("hold", 0.5)
	await _shot("beach", beach.call("at", -4.0, 30.0, 0.05), 60.0)
	await _shot("beach_sun", beach.call("at", -4.0, 30.0, 0.05), 240.0)
	print("BCAMS_DONE")
	FileAccess.open(out.path_join("done.txt"), FileAccess.WRITE).store_string("ok")
	quit()


## `way` turns pony and lens together.
func _shot(name: String, p: Vector3, way: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(way))
	ranch.call("_place_player", p, deg_to_rad(way))
	for i in 90:
		await process_frame
		cam.global_position = player.global_position + b * FROM
		cam.look_at(player.global_position + Vector3(0, 0.95, 0) - b.x * 0.5)
		cam.make_current()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name + ".jpg"), 0.92)
	print("SHOT ", name)
