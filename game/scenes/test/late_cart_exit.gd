extends SceneTree
## The late cart's way out (world/late_cart.gd): the ground along it and what is drawn there, from above and from
## behind the cart. Every shot is of the real thing at that metre.   -- --out=<abs dir>   EXIT_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	var player: Node3D = ranch.get("player")
	var world: Object = ranch.get("_world")
	world.call("set_elapsed", 1200.0 + 830.0)
	world.call("pin", 3, 0)
	ranch.call("_refresh_yard")
	var cart: Node3D = ranch.call("late_cart")
	var n := 0
	# Walked up on, in its way.
	player.global_position = cart.call("_on", 0.0) + Vector3(9, 0.6, 24)
	await Boot.frames(self, 60)
	print("EXIT state %s busy %s" % [cart.get("state"), cart.get("_busy")])
	player.global_position = cart.call("_on", 13.0) + Vector3(0, 0.2, 0)
	var cine := Cinematic.shared(self)
	for i in 200:
		await process_frame
		if cine.playing:
			break
	print("EXIT film %s player %s" % [cine.playing, player.global_position])
	var clock := 0.0
	var next := 0.3
	while cine.playing and clock < 12.0:
		await process_frame
		clock += 1.0 / 30.0
		if clock >= next:
			next += 0.85
			await _shot(out, "a%02d" % n)
			n += 1
	print("EXIT after film: state %s along %.1f strikes %s player %s" % [cart.get("state"), cart.get("along"), cart.get("strikes"), player.global_position])
	var L: float = cart.call("length")
	cart.set_process(false)
	var space := ranch.get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 1.0, 2.6)
	var steep := 0.0
	for s in int(L):
		var p: Vector3 = cart.call("_on", float(s))
		steep = maxf(steep, absf((cart.call("_on", s + 1.0) as Vector3).y - p.y))
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = box
		q.transform = Transform3D(Basis.looking_at(cart.call("_way", float(s)), Vector3.UP), p + Vector3(0, 1.1, 0))
		q.collision_mask = load("res://world/collision_layers.gd").PROPS
		for hit: Dictionary in space.intersect_shape(q, 4):
			print("EXIT BLOCKED %d m at %s by %s %s" % [s, p, (hit.collider as Node).name, (hit.collider as Node3D).global_position])
		var ray := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 40, 0), p - Vector3(0, 5, 0), load("res://world/collision_layers.gd").TERRAIN))
		if ray and absf(ray.position.y - p.y) > 0.3:
			print("EXIT BURIED %d m: ground %.2f, drawn %.2f" % [s, p.y, ray.position.y])
	print("EXIT length %.1f steepest %.2f per m" % [L, steep])
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	# Tailing it, 13 m behind; then stood still at the rut.
	for s: float in [50.0, 60.0, 66.0, 74.0, 84.0, L - 7.0]:
		cart.set("along", s)
		cart.call("_place")
		if s > L - 9.0:
			cart.call("_fade", 0.5)
		for still: bool in [false, true]:
			var a: Vector3 = cart.call("_on", 42.0 if still else s - 13.0)
			cam.global_position = a + Vector3(0, 2.4, 0)
			cam.look_at((cart.get("_cart") as Node3D).global_position + Vector3(0, 1.0, 0))
			cam.make_current()
			player.global_position = a + Vector3(0, 0.1, 0)
			await Boot.frames(self, 6)
			print("EXIT at %.0f from %s unseen %s" % [s, "the rut" if still else "behind", cart.call("_unseen")])
			await _shot(out, "b%03d_%s" % [int(s), "rut" if still else "tail"])
	var f := FileAccess.open(out.path_join("done.txt"), FileAccess.WRITE)
	f.store_string("ok")
	f.close()
	print("EXIT_DONE")
	quit()


func _shot(out: String, id: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(960, 540)
	img.save_jpg(out.path_join(id + ".jpg"), 0.9)
