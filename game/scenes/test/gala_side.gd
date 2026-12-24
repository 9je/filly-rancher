extends SceneTree
## ONE FARMER, FOUR PLACES: the same pony from the same lens in the valley, in Appleloosa, in the palace
## court and in the ballroom.   -- --out=<abs dir>   GALA_DONE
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
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	player = ranch.get("player")
	cam = Camera3D.new()
	cam.fov = 48.0
	cam.far = 1500.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	root.add_child(cam)
	var rnl: Node3D = ranch.get("rnl_world")
	await _shot(0, Vector3(60.0, float(rnl.call("surface_at", 60.0, 20.0)) + 0.05, 20.0), 200.0)
	var town: Node3D = ranch.call("appleloosa")
	town.call("show_for_probe")
	var o: Vector3 = town.get("o")
	await _shot(1, (town.get("story").call("on_ground", 0.0, 4.0) as Vector3) + Vector3(0, 0.05, 0), 20.0)
	town.set("inside", false)
	(ranch.get("_world") as Object).call("set_elapsed", 6 * 1200.0 + 690.0)
	var place: Node3D = ranch.call("canterlot")
	var tale: Node3D = place.get("story")
	tale.call("tick", 2, 6)
	await create_timer(2.5).timeout
	tale.call("_over_there")
	place.call("go", &"court")
	tale.set("mode", "look")
	await _shot(2, place.call("at", 0.0, 54.0, 0.05), 200.0)
	place.call("go", &"ball")
	tale.call("_fill_ball")
	tale.set("mode", "look")
	await _shot(3, place.call("at", 0.0, -23.2, 0.05), 200.0)
	print("GALA_DONE")
	quit()


## `way` turns pony and lens together.
func _shot(n: int, p: Vector3, way: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(way))
	ranch.call("_place_player", p, deg_to_rad(way))
	for i in 90:
		await process_frame
		cam.global_position = player.global_position + b * FROM
		cam.look_at(player.global_position + Vector3(0, 0.95, 0) - b.x * 0.5)
		cam.make_current()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join("f_%04d.jpg" % n), 0.92)
	print("SHOT ", n)
