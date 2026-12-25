extends SceneTree
## The round pictures of Sunny Acres' sun for ui/sun_strip.gd, taken of our own models where they stand (and once, here,
## so that none is taken while you play).   -- --out=<abs dir>   SUN_PICTURES_DONE
const GameProps := preload("res://world/game_props.gd")
## place: [prop, where the lens is, what it looks at], in the prop's own frame.
const OF := {
	"train": [&"ap_tank", Vector3(2.6, 3.0, 5.6), Vector3(0, 2.2, 0)], "wreck": [&"bch_wreck", Vector3(1.6, 4.7, 13.6), Vector3(0.1, 4.0, 9.7)],
	"pipe": [&"bch_pipe", Vector3(2.0, 6.0, -19.0), Vector3(0, 6.0, 0)], "vat": [&"cl_vat", Vector3(1.0, 6.2, 3.8), Vector3(0, 2.2, 0)],
	"back": [&"sunny_back", Vector3(2.4, 2.2, 5.2), Vector3(1.7, 1.8, 0.2)],
}
var ranch: Node
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	_run.call_deferred()


func _take(id: String, cam: Camera3D, frame: Transform3D, from: Vector3, at: Vector3) -> void:
	cam.global_position = frame * from
	cam.look_at(frame * at)
	cam.make_current()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var s := mini(img.get_width(), img.get_height())
	img = img.get_region(Rect2i((img.get_width() - s) / 2, (img.get_height() - s) / 2, s, s))
	img.convert(Image.FORMAT_RGBA8)
	img.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	for y in 192:
		for x in 192:
			var c := img.get_pixel(x, y)
			c.a = clampf(95.5 - Vector2(x - 95.5, y - 95.5).length(), 0.0, 1.0)
			img.set_pixel(x, y, c)
	img.save_png("%s/%s.png" % [out, id])
	print("SUN_PICTURE ", id)


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	ranch.get("_world").call("set_elapsed", 1200.0 + 420.0)
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	for i in 120:
		await process_frame
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 42.0
	var sun := ranch.find_child("AcresSun", true, false) as Node3D
	var f := Transform3D(Basis(Vector3.UP, sun.global_rotation.y), sun.global_position)
	await _take("house", cam, f, Vector3(0.8, -0.2, 5.0), Vector3(0, -0.1, 0))
	for id: String in OF:
		var n := GameProps.make_cloud(OF[id][0]) if id == "vat" else GameProps.make(OF[id][0])
		ranch.add_child(n)
		n.global_position = Vector3(0, 260, 0)
		n.global_rotation.y = f.basis.get_euler().y
		await _take(id, cam, n.global_transform, OF[id][1], OF[id][2])
		n.free()
	var cart := load("res://world/twist_cart.gd").new() as Node3D
	ranch.add_child(cart)
	cart.global_position = Vector3(0, 260, 0)
	cart.global_rotation.y = f.basis.get_euler().y + PI
	cart.call("build", null)
	await _take("cart", cam, cart.global_transform, Vector3(1.9, 1.7, -4.2), Vector3(0.7, 1.05, -1.0))
	print("SUN_PICTURES_DONE")
	quit()
