extends SceneTree
## THE KNOTTED RAIL and LAMPS OUT, looked at (world/home_knots.gd, world/home_lamps.gd), with ponies out of the generator.
##   -- --frames=/abs/dir [--part=rail|lamps]      HOMEFILM_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Shot := preload("res://scenes/test/shot_image.gd")
const Generator := preload("res://systems/pony_generator.gd")
var out := ""
var part := "rail"
var n := 0
var cam: Camera3D
var ranch: Node3D
var player: Node3D
var pen: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _snap(id: String) -> void:
	cam.make_current()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var img := Shot.of(root)
		img.resize(960, 540)
		img.save_jpg(out.path_join("f_%04d.jpg" % n), 0.9)
	else:
		await process_frame
	print("HOMEFILM %d %s" % [n, id])
	n += 1


func _wait(s: float) -> void:
	for i in int(s * 60.0):
		await physics_frame


func _from(at: Vector3, to: Vector3) -> void:
	cam.global_position = at
	cam.look_at(to)


func _time(phase: int, day: int) -> void:
	var w: Object = ranch.get("_world")
	w.call("unpin") if w.has_method("unpin") else null
	w.call("set_elapsed", 1200.0 * day + [30.0, 400.0, 700.0, 900.0][phase])
	w.call("pin", phase, day)
	for id: StringName in [&"home_knots", &"home_lamps", &"pen_moments"]:
		(ranch.call(id) as Node).call("tick", phase, day)


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
		elif a.begins_with("--part="):
			part = a.substr(7)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	for s: Node in ranch.call("_plot_slots"):
		if s.call("get_built") != null:
			pen = s.call("get_built")
			break
	pen.set("capacity", 4)
	cam = Camera3D.new()
	cam.fov = 45.0
	root.add_child(cam)
	seed(11)
	for i in 4:
		var inst: PonyInstance = _pony(i)
		(ranch.get("_game_state") as Object).call("add_pony", inst)
		print("HOMEFILM pony %d in %s" % [i, pen.call("add_pony", inst)])
	_time(1, 3)
	var mid := pen.global_position
	var gate: Vector3 = pen.call("gate_point")
	var outw := ((gate - mid) * Vector3(1, 0, 1)).normalized()
	var side := Vector3(-outw.z, 0, outw.x)
	player.global_position = gate + outw * 3.0 + Vector3(0, 0.3, 0)
	await _wait(2.0)
	if part == "rail":
		await _rail(mid, gate, outw, side)
	else:
		await _lamps(mid, gate, outw, side)
	print("HOMEFILM_DONE")
	quit(0)


func _pony(i: int) -> PonyInstance:
	var inst := PonyInstance.create([&"stock_shy", &"stock_bold", &"stock_curious"][i % 3])
	inst.stock = Generator.generate(100 + i * 7).to_dict()
	return inst


func _rail(mid: Vector3, gate: Vector3, outw: Vector3, side: Vector3) -> void:
	var k: Node3D = ranch.call("home_knots")
	var m: Node3D = ranch.call("pen_moments")
	k.set("_wait", 0.0)
	var t := 0.0
	while t < 25.0 and ((m.get("now") as Dictionary).is_empty() or m.get("now").kind != &"knot"):
		await physics_frame
		t += 1.0 / 60.0
	if (m.get("now") as Dictionary).is_empty():
		print("HOMEFILM never tied")
	else:
		var spot: Vector3 = m.get("now").spot
		var away := ((spot - mid) * Vector3(1, 0, 1)).normalized()
		_from(spot + away * 2.6 + away.cross(Vector3.UP) * 1.5 + Vector3(0, 0.1, 0), spot + Vector3(0, -0.45, 0))
		for i in 11:
			await _snap("ties %d" % i)
			await _wait(0.5)
	# A week of it.
	var some: Array = pen.call("ponies")
	for i in 26:
		k.call("tie", pen, some[i % some.size()], k.call("free_place", pen))
	await _wait(2.5)
	_from(gate + outw * 5.5 + side * 3.0 + Vector3(0, 2.4, 0), mid + Vector3(0, 1.4, 0))
	await _snap("a week")
	_from(mid - outw * 6.5 + side * 2.0 + Vector3(0, 2.2, 0), mid - outw * 3.9 + Vector3(0, 1.8, 0))
	await _snap("a week, near")
	# One of them has gone.
	pen.call("remove_pony", some[0].uid)
	await _wait(1.5)
	await _snap("one gone, by day")
	_time(3, 3)
	await _wait(12.0)
	await _snap("one gone, by night")
	_from(gate + outw * 5.5 + side * 3.0 + Vector3(0, 2.4, 0), mid + Vector3(0, 1.4, 0))
	await _snap("one gone, by night, from the gate")


func _lamps(mid: Vector3, _gate: Vector3, outw: Vector3, side: Vector3) -> void:
	var l: Node3D = ranch.call("home_lamps")
	_time(2, 3)
	await _wait(4.0)
	var hook: Vector3 = l.call("hook", pen)
	_from(hook + outw * 1.8 + side * 0.9 + Vector3(0, 0.0, 0), hook + Vector3(0, -0.45, 0))
	await _snap("lamp, near")
	_from(hook + outw * 6.0 - side * 3.5 + Vector3(0, 1.4, 0), mid + Vector3(0, 0.9, 0))
	await _snap("lamp, dusk")
	_time(3, 3)
	await _wait(3.0)
	await _snap("lamp, night")
	var row: Dictionary = (l.get("lamps") as Dictionary).values()[0]
	row.kind = &"again"
	player.global_position = hook * Vector3(1, 0, 1) + outw * 0.8 + Vector3(0, hook.y - 1.7, 0)
	print("HOMEFILM offer '%s' used %s" % [l.call("offer", player.global_position), l.call("use")])
	for i in 5:
		await _wait(1.4)
		await _snap("to bed %d" % i)
	# Your back is turned.
	player.global_position += outw * 7.0
	await _wait(1.5)
	_from(hook + outw * 8.0 + Vector3(0, 1.0, 0), hook + outw * 20.0)
	await _wait(3.0)
	_from(hook + outw * 6.0 - side * 3.5 + Vector3(0, 1.4, 0), mid + Vector3(0, 0.9, 0))
	await _snap("lit again, somepony is up")
	await _wait(1.6)
	await _snap("and fast asleep")
