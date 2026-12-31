extends SceneTree
## SMASHING BARRELS (world/barrels.gd), by each of the three, with the real key:   -- [--race=earth,pegasus,unicorn] [--spots=0,10] [--dusk|--night]
##   [--lens=side|game] [--hold] [--find=frog,pony,...] [--stills] [--frames=dir --every=s]
## SMASH <race> ... ; SMASHFILM_DONE. --stills: every spot from where you would walk up, one picture each (dir/s_00.jpg).
const Boot := preload("res://scenes/test/ps_boot.gd")
const RI := preload("res://test_input/real_input.gd")
var lens: Camera3D
var worst := 0.0
var _was := 0
var _watch := false


func _arg(name: String, other := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.split("=", true, 1)[1]
	return other


func _has(name: String) -> bool:
	return OS.get_cmdline_user_args().has("--" + name)


func _initialize() -> void:
	_run.call_deferred()


func _process(_d: float) -> bool:
	var now := Time.get_ticks_usec()
	if _watch and _was > 0:
		worst = maxf(worst, (now - _was) / 1000.0)
	_was = now
	return false


func _run() -> void:
	OS.set_environment("FILLY_LIVE", "1")
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	var player: CharacterBody3D = ranch.get("player")
	var phase := 3 if _has("night") else 2 if _has("dusk") else 1
	ranch.get("_world").call("set_elapsed", 1200.0 + [100.0, 300.0, 700.0, 1000.0][phase])
	ranch.get("_world").call("pin", phase, 0)
	for i in 30:
		await process_frame
	var b: Node3D = ranch.call("barrels")
	b.call("tick", phase, 1)
	for i in 700 if phase != 1 else 60:
		await process_frame
	var spots: Array = b.get("SPOTS")
	print("SMASH up ", (b.get("_up") as Array).size(), " of ", spots.size())
	lens = Camera3D.new()
	root.add_child(lens)
	lens.fov = 50.0
	if _has("stills"):
		await _stills(b, spots, player)
		print("SMASHFILM_DONE")
		quit()
		return
	if _arg("lens", "side") == "side" or _arg("find") != "":
		b.set("eye", (ranch.get("_rig") as Object).call("get_camera"))
	if _arg("frames") != "" and DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(_arg("frames"))
		RenderingServer.frame_post_draw.connect(_snap)
	var which := _arg("spots", "10,11,12").split(",")
	var n := 0
	for race in _arg("race", "earth,pegasus,unicorn").split(","):
		var look: PlayerLook = (ranch.get("_game_state") as Object).get("player")
		look.race = ["earth", "pegasus", "unicorn"].find(race)
		player.call("apply_look", look)
		for i in 20:
			await process_frame
		var i := int(which[n % which.size()])
		n += 1
		if _arg("find") != "":
			i = await _find(b, _arg("find").split(",")[(n - 1) % _arg("find").split(",").size()])
		await _go(ranch, b, player, race, i)
		if _has("again"):
			await _go(ranch, b, player, race, int(which[n % which.size()]))
	print("SMASHFILM_DONE")
	quit()


## A few of each: from the key to the pieces lying.
func _snap() -> void:
	if not _watch:
		return
	_n += 1
	if _n % int(_arg("every", "4")) != 0 or _n > int(_arg("till", "110")):
		return
	var img := root.get_texture().get_image()
	img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
	img.save_jpg("%s/f_%04d.jpg" % [_arg("frames"), _shot], 0.88)
	_shot += 1


var _n := 0
var _shot := 0


## A day and a spot with that in it.
func _find(b: Node3D, what: String) -> int:
	for d in range(1, 400):
		for i in (b.get("SPOTS") as Array).size():
			if what == "pony" and int(b.call("hides_in", d)) == i or what != "pony" and String(b.call("inside", i, d)[0]) == what and int(b.call("hides_in", d)) != i:
				# (The ranch tells it the day, so it is the ranch's day that is set.)
				var world: Object = (b.get("ranch") as Object).get("_world")
				world.set("_elapsed", 1200.0 * d + 300.0)
				b.call("tick", 1, d)
				for k in 60:
					await process_frame
				return i
	return 0


func _go(ranch: Node3D, b: Node3D, player: CharacterBody3D, race: String, i: int) -> void:
	var s: Array = b.get("SPOTS")[i]
	var at: Vector3 = b.call("g", Vector3(s[0], 0, s[1]))
	var front := Vector3(sin(s[2]), 0, cos(s[2]))
	var side := front.cross(Vector3.UP)
	var way := (-front + side * float(_arg("slant", "0"))).normalized()
	player.global_position = b.call("g", at - way * 5.0, 0.2)
	player.velocity = Vector3.ZERO
	(ranch.get("_rig") as Object).call("reset_look", atan2(-way.x, -way.z))
	((ranch.get("_rig") as Object).call("get_camera") as Camera3D).current = true
	lens.current = false
	# (A pony in it is put together as you walk up.)
	for k in 30 if _arg("find") != "pony" else 200:
		await physics_frame
	RI.press(&"move_forward")
	var t := 0
	while Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() > 1.75 and t < 150:
		await physics_frame
		t += 1
	RI.release(&"move_forward")
	if _arg("lens", "side") == "side":
		lens.current = true
		way = (at - player.global_position) * Vector3(1, 0, 1)
		way = way.normalized()
		var mid := at + Vector3(0, 0.85, 0) + way * 0.35
		var best := 0.0
		for turn: float in [1.0, -1.0, 0.75, -0.75, 0.5, -0.5]:
			var to := (-way).rotated(Vector3.UP, turn * PI * 0.5)
			var far: float = b.call("_wall", mid, to, 5.2)
			if far > best + 0.4:
				best = far
				lens.look_at_from_position(mid + to * (far - 0.4) + Vector3(0, 0.6, 0), mid)
	for k in 20:
		await physics_frame
	var hud := ranch.get_node_or_null(^"HUD")
	print("SMASH %s spot %d prompt '%s' gap %.2f" % [race, i, b.call("offer", player.global_position), Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length()], " card '", ranch.get("_card_said"), "' ", hud != null)
	var bits := int(ranch.call("_current_bits"))
	var had: int = (b.get("had") as Array).size()
	worst = 0.0
	_watch = true
	_n = 0
	RI.press(&"interact")
	for k in 100 if _has("hold") else 4:
		await physics_frame
	RI.release(&"interact")
	var secs := 0.0
	while (b.get("had") as Array).size() == had and secs < 4.0:
		await physics_frame
		secs += 1.0 / 60.0
	print("SMASH %s burst after %.2f s: %s" % [race, secs + (100 if _has("hold") else 4) / 60.0, (b.get("had") as Array).slice(had)], "" if (b.get("had") as Array).size() > had else " BAD")
	for k in 60 * int(_arg("after", "4")):
		await physics_frame
	_watch = false
	print("SMASH %s worst frame %.1f ms, bits +%d, pieces left %d, busy %s" % [race, worst, int(ranch.call("_current_bits")) - bits, (b.get("_bits") as Array).size(), b.get("busy")])


func _stills(b: Node3D, spots: Array, player: CharacterBody3D) -> void:
	var out := _arg("frames")
	DirAccess.make_dir_recursive_absolute(out)
	lens.current = true
	for i in spots.size():
		var s: Array = spots[i]
		var at: Vector3 = b.call("g", Vector3(s[0], 0, s[1]))
		var front := Vector3(sin(s[2]), 0, cos(s[2]))
		player.global_position = b.call("g", at + front * 2.2 + front.cross(Vector3.UP) * 1.4, 0.1)
		var from: Vector3 = b.call("g", at + front.rotated(Vector3.UP, -0.35) * 7.0, 2.4)
		lens.look_at_from_position(from, at + Vector3(0, 0.8, 0))
		for k in 25:
			await process_frame
		if DisplayServer.get_name() != "headless":
			var img := root.get_texture().get_image()
			img.resize(960, 540)
			img.save_jpg(out.path_join("s_%02d.jpg" % i), 0.9)
	var img2: Image = null
	img2 = root.get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if img2 != null:
		img2.save_jpg(out.path_join("f_0000.jpg"))
