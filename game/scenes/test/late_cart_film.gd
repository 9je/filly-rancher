extends SceneTree
## THE LATE CART AND WHAT COMES OF IT, FILMED (world/late_cart.gd, world/gray_pony.gd).
##   -- --out=<abs dir> [--part=road|gray]     LATE <what> ...   LATE_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
var out := ""
var part := "road"
var n := 0
var ranch: Node3D
var player: CharacterBody3D
var rig: Node3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--part="):
			part = a.substr(7)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _shoot() -> void:
	await preload("res://scenes/test/shot_image.gd").drawn()
	var img := preload("res://scenes/test/shot_image.gd").of(root)
	img.resize(960, 540)
	img.save_jpg(out.path_join("%02d.jpg" % n), 0.9)
	n += 1


func _look_at(p: Vector3) -> void:
	var d := p - player.global_position
	rig.call("reset_look", atan2(-d.x, -d.z))


func _run() -> void:
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	player = ranch.get("player")
	rig = (ranch.get("hunt").get("encounters") as Node).get("rig")
	var world: Object = ranch.get("_world")
	world.call("set_elapsed", 1200.0 + (830.0 if part == "road" else 200.0))
	world.call("pin", 3 if part == "road" else 1, 0)
	ranch.call("_refresh_yard")
	if part == "gray":
		await _gray()
	else:
		await _road()
	print("LATE_DONE")
	quit()


func _road() -> void:
	var cart: Node3D = ranch.call("late_cart")
	player.global_position = cart.call("_on", 0.0) + Vector3(9, 0.6, 14)
	_look_at(cart.call("_on", 1.0))
	var t0 := Time.get_ticks_msec()
	var cine := Cinematic.shared(self)
	while int(cart.get("state")) == 0 and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	print("LATE state ", cart.get("state"), " length ", cart.call("length"))
	await _shoot()
	# Clear of props all the way? The cart's box against the world, every metre.
	var space := ranch.get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 1.0, 2.6)
	for s in int(cart.call("length")):
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = box
		var way: Vector3 = cart.call("_way", float(s))
		q.transform = Transform3D(Basis.looking_at(way, Vector3.UP), cart.call("_on", float(s)) + Vector3(0, 1.1, 0))
		q.collision_mask = load("res://world/collision_layers.gd").PROPS
		for hit: Dictionary in space.intersect_shape(q, 4):
			print("LATE BLOCKED %d m at %s by %s" % [s, cart.call("_on", float(s)), (hit.collider as Node).get_path()])
	var next := 0.0
	var clock := 0.0
	var caught := false
	# (--end: behind it to where it is gone.)
	var to_the_end := "--end" in OS.get_cmdline_user_args()
	while clock < (150.0 if to_the_end else 62.0) and Time.get_ticks_msec() - t0 < (260000 if to_the_end else 110000):
		await process_frame
		var dt := 1.0 / 30.0
		clock += dt
		if int(cart.get("state")) == 0:
			break
		if not cine.playing and (to_the_end or float(cart.get("along")) < 46.8):
			# Keep behind it at 12 m; once, on the first look, stand in the light.
			var gap := 5.5 if int(cart.get("_looked")) == 1 and not caught else 13.5
			if int(cart.get("strikes")) > 0:
				caught = true
			var s: float = float(cart.get("along")) - gap
			var want: Vector3 = cart.call("_on", s)
			if s < 0.0:
				want = cart.call("_on", 0.0) - (cart.call("_way", 1.0) as Vector3) * -s
				want.y = ranch.get("rnl_world").call("height_at", want.x, want.z)
			player.global_position = player.global_position.move_toward(want + Vector3(0, 0.1, 0), dt * 7.0)
			_look_at(cart.call("_on", float(cart.get("along")) + 3.0))
		if clock >= next:
			next += 1.0 if cine.playing else 4.0
			print("LATE t %.1f along %.1f state %d strikes %d cine %s jar %s" % [clock, cart.get("along"), cart.get("state"), cart.get("strikes"), cine.playing, cart.get("jar") != null])
			await _shoot()
	var at: Vector3 = cart.get("jar_at")
	print("LATE jar at ", at)
	if at != Vector3.INF:
		player.global_position = at + Vector3(1.6, 0.3, 1.0)
		_look_at(at)
		await Boot.frames(self, 40)
		await _shoot()
		print("LATE offered ", ranch.call("interaction_candidates"))
		print("LATE take ", cart.call("take"), " flag ", (ranch.get("_game_state").get("story") as Object).call("has_flag", "color_jar"))


func _gray() -> void:
	var gray: Node3D = ranch.call("gray_pony")
	var story: Object = ranch.get("_game_state").get("story")
	story.call("set_flag", "gray_seen")
	story.call("set_flag", "color_jar")
	gray.call("jar_changed")
	player.global_position = gray.call("_at", Vector2(66, 31)) + Vector3(0, 0.2, 0)
	_look_at(gray.call("_at", Vector2(62, 39)))
	await Boot.frames(self, 40)
	await _shoot()
	player.global_position = gray.call("_at", Vector2(77.0, 58.7)) + Vector3(0, 0.2, 0)
	_look_at(gray.call("hollow"))
	await Boot.frames(self, 60)
	await _shoot()
	print("LATE offer '", gray.call("offer", player.global_position, ranch.call("_current_inventory")), "' state ", gray.get("state"))
	gray.call("give", ranch.call("_current_inventory"), func(b: int) -> void: print("LATE paid ", b))
	var cine := Cinematic.shared(self)
	var clock := 0.0
	var next := 0.6
	await Boot.frames(self, 3)
	while (cine.playing or clock < 1.0) and clock < 25.0:
		await process_frame
		clock += 1.0 / 30.0
		if clock >= next:
			next += 1.25
			await _shoot()
	await Boot.frames(self, 60)
	await _shoot()
	print("LATE whole ", gray.call("whole"), " color ", gray.get("_color"))
	# The next day: she is about, in color.
	(ranch.get("_world") as Object).call("set_elapsed", 2400.0 + 200.0)
	gray.call("new_day", 2)
	await Boot.frames(self, 60)
	await _shoot()
	print("LATE next day her ", gray.get("her") != null, " color ", gray.get("_color"))
