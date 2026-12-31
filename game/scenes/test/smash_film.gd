extends SceneTree
## SMASHING BARRELS (world/barrels.gd), by each of the three, with the real key:   -- [--race=earth,pegasus,unicorn] [--spots=0,10] [--dusk|--night]
##   [--lens=side|game] [--hold] [--find=frog,pony,...] [--stills] [--frames=dir --every=s]
## SMASH <race> ... ; SMASHFILM_DONE. --stills: every spot from where you would walk up, one picture each (dir/s_00.jpg).
const Boot := preload("res://scenes/test/ps_boot.gd")
const RI := preload("res://test_input/real_input.gd")
var lens: Camera3D
var worst := 0.0
var _was := 0
var _shot_was := 0
## [ms, frame since the key, whether the frame before wrote a picture]
var _slow: Array = []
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
		_slow.append([(now - _was) / 1000.0, _slow.size(), ("picture " if _shot != _shot_was else "") + BootClock.take()])
	_shot_was = _shot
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
	if _has("hiders"):
		await _hiders(ranch, b, player)
		print("SMASHFILM_DONE")
		quit()
		return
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
	# (Whoever has a game is sent home: by the farmhouse the nurse's took her, and E was the nurse's. 05_smash_pony, 2026-12-31.)
	var enc: Object = ranch.get("hunt").get("encounters")
	for g: Variant in (enc.get("_games") as Dictionary).values():
		if is_instance_valid(g) and is_instance_valid(g.get("pony")):
			enc.call("_char_end", g.get("pony"))
	var sp: Node = ranch.get("spawner")
	for p: Node3D in sp.call("get_spawned"):
		sp.call("forget", p)
		p.queue_free()
	player.global_position = b.call("g", at - way * 4.0, 0.2)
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
	_slow.clear()
	_tail(player, "before")
	RI.press(&"interact")
	for k in 100 if _has("hold") else 4:
		await physics_frame
	RI.release(&"interact")
	var secs := 0.0
	while (b.get("had") as Array).size() == had and secs < 4.0:
		await physics_frame
		secs += 1.0 / 60.0
	print("SMASH burst seen at frame ", _slow.size())
	print("SMASH %s burst after %.2f s: %s" % [race, secs + (100 if _has("hold") else 4) / 60.0, (b.get("had") as Array).slice(had)], "" if (b.get("had") as Array).size() > had else " BAD")
	var her: StageActor = null
	for n in b.get_children():
		if n is StageActor and (n as StageActor).visible:
			her = n
	if her != null and _arg("lens", "side") == "side":
		# At her face, a little from the side, wherever there is room for the lens.
		var mid := her.global_position + Vector3(0, 0.95, 0)
		var best := 0.0
		for turn: float in [0.45, -0.45, 0.8, -0.8, 0.0]:
			var to := (-her.global_basis.z * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, turn)
			var far: float = b.call("_wall", mid, to, 4.4)
			if far > best + 0.4:
				best = far
				lens.look_at_from_position(mid + to * (far - 0.3) + Vector3(0, 0.25, 0), mid)
	for k in 60 * int(_arg("after", "4")):
		await physics_frame
		if k % 60 == 30:
			_tail(player, "%.1f s" % (k / 60.0))
		if is_instance_valid(her) and k % 60 == 30:
			var sk := (load("res://systems/game_kit.gd") as Script).call("skeleton_of", her) as Skeleton3D
			var head := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("DEF_Head")).origin
			print("SMASH she is %s: %.1f s, %.1f m off, plays %s, head at %.2f, feet over the ground %.2f, drawn %s" % [her.id, k / 60.0, her.global_position.distance_to(at),
				her.anim.current_animation, head.y - her.global_position.y, her.global_position.y - (b.call("g", her.global_position) as Vector3).y, her.is_visible_in_tree()])
	_watch = false
	_slow.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	print("SMASH slowest frames ", _slow.slice(0, 8))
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


## Each of those who hide, just out of it (h_<who>.jpg), and where they sit and go to.
func _hiders(ranch: Node3D, b: Node3D, player: CharacterBody3D) -> void:
	var out := _arg("frames")
	DirAccess.make_dir_recursive_absolute(out)
	var i := 11
	var s: Array = b.get("SPOTS")[i]
	var at: Vector3 = b.call("g", Vector3(s[0], 0, s[1]))
	var front := Vector3(sin(s[2]), 0, cos(s[2]))
	for id: StringName in b.get("LINES"):
		player.global_position = b.call("g", at + front * 1.3, 0.1)
		player.velocity = Vector3.ZERO
		await create_timer(0.3).timeout
		var her := StageActor.spawn(b, id, at)
		her.visible = false
		her.process_mode = Node.PROCESS_MODE_DISABLED
		b.set("_hider", {"i": i, "id": id, "her": her})
		b.call("_somepony", at + Vector3(0, 0.6, 0), Vector3.ZERO)
		for k in 100:
			await physics_frame
		var to: Vector3 = b.call("_leaves_to", her.global_position)
		print("SMASH %s sits %.2f m from you, will go %.1f m" % [id, her.global_position.distance_to(player.global_position), her.global_position.distance_to(to)])
		lens.current = true
		var face := -her.global_basis.z
		var mid := her.global_position + Vector3(0, 1.15, 0)
		lens.look_at_from_position(mid + face.rotated(Vector3.UP, 0.75) * 3.4 + Vector3(0, 0.3, 0), mid)
		for k in 8:
			await process_frame
		if DisplayServer.get_name() != "headless":
			var img := root.get_texture().get_image()
			img.resize(960, 540)
			img.save_jpg(out.path_join("h_%s.jpg" % id), 0.9)
			img.save_jpg(out.path_join("f_0000.jpg"), 0.9)
		var near := INF
		for k in 330:
			await physics_frame
			if is_instance_valid(her):
				near = minf(near, her.global_position.distance_to(player.global_position))
		print("SMASH %s nearest she came to you %.2f m" % [id, near])
		if is_instance_valid(her):
			her.queue_free()


## How her tail lies as drawn (read inside the skeleton's own update: after it the bones are the clip's again): each bone's place from her
## own middle, x to a side, y up, z behind her (the bones face +Z); and who has hold of it.
func _tail(player: Node3D, when: String) -> void:
	for sk: Skeleton3D in player.find_children("*", "Skeleton3D", true, false):
		if sk.is_visible_in_tree():
			sk.skeleton_updated.connect(_tail_now.bind(player, sk, when), CONNECT_ONE_SHOT)


func _tail_now(player: Node3D, sk: Skeleton3D, when: String) -> void:
	var said := ""
	for b in sk.get_bone_count():
		if sk.get_bone_name(b).to_lower().contains("tail"):
			var p := sk.get_bone_global_pose(b).origin * Vector3(1, 1, -1)
			said += "(%.2f %.2f %.2f) " % [p.x, p.y, p.z]
	for m in sk.get_children():
		if m.name in [&"TailCarry", &"SmashPose"]:
			said += "%s active %s carry %s spread %s; " % [m.name, m.active, m.get("carry"), m.get("spread")]
	print("SMASH tail ", when, ": ", said)
