extends "res://scenes/test/apple_play.gd"
## THE SALT & CIDER, PLAYED with keys (world/salt_bar.gd): in at the batwings, the first lick, a contest
## won, one lost, one walked away from, a lick skipped.
##   -- --out=<abs> [--every=0.25] [--wide=640] [--only=lick]   SALT_DONE
var bar: Node3D


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--every="):
			every = a.substr(8).to_float()
		elif a.begins_with("--wide="):
			wide = a.substr(7).to_int()
	DirAccess.make_dir_recursive_absolute(out)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	rig = ranch.get("_rig")
	town = ranch.call("appleloosa")
	tale = town.get("story")
	chase = tale.get("chase")
	bar = tale.get("salt")
	town.set("force_open", true)
	town.call("tick", 0, 3)
	await create_timer(1.0).timeout
	town.call("show_for_probe")
	await create_timer(0.5).timeout
	tale.call("set_flag", "apple_ticket")
	tale.call("set_flag", "apple_met")
	ranch.call("_place_player", town.call("at", -5.5, 1.6, 0.5), PI * 0.5)
	tale.call("arrived")
	t0 = Time.get_ticks_msec()
	_film()
	await create_timer(1.0).timeout
	await walk(Vector2(-13.2, 0.7), 0.5, Callable(), 6.0)
	await create_timer(1.6).timeout
	mark("at the bar %s offer=%s" % [here(), town.call("offer", player.global_position)])
	await tap(&"interact")
	await until(func() -> bool: return Cinematic.is_playing(), 4.0)
	_measure()
	await until(func() -> bool: return String(bar.get("act")) == "", 20.0)
	mark("licked, at %s offer=%s" % [here(), town.call("offer", player.global_position)])
	await create_timer(1.0).timeout
	if "--only=lick" not in OS.get_cmdline_user_args():
		var bits := int((ranch.get("_economy") as Object).get("bits"))
		await _play(true)
		mark("won, bits +%d offer=%s" % [int((ranch.get("_economy") as Object).get("bits")) - bits, town.call("offer", player.global_position)])
		await _play(false)
		mark("lost")
		await create_timer(1.0).timeout
		await tap(&"interact")
		mark("act=%s" % bar.get("act"))
		await create_timer(3.0).timeout
	if "--only=lick" not in OS.get_cmdline_user_args():
		# Walked away from, and the first scene let go of in the middle of the hit.
		await walk(Vector2(-13.2, 2.2), 0.4, Callable(), 6.0)
		await tap(&"interact")
		await create_timer(4.5).timeout
		await tap(&"move_back")
		await create_timer(0.3).timeout
		mark("walked away act=%s busy=%s" % [bar.get("act"), tale.get("_busy")])
		((ranch.get("_game_state") as Object).get("story").get("flags") as Dictionary).erase("apple_lick")
		await walk(Vector2(-13.2, 0.7), 0.5, Callable(), 6.0)
		await tap(&"interact")
		await create_timer(4.9).timeout
		mark("skip, roll=%.3f" % bar.get("_roll"))
		Cinematic.shared(self).skip()
		await until(func() -> bool: return String(bar.get("act")) == "", 3.0)
		await create_timer(0.3).timeout
		mark("skipped: camera level %.3f, physics %s, body %s" % [root.get_camera_3d().global_basis.x.y, player.is_physics_processing(), (player.get("visuals") as Node3D).get_child(0).transform.basis.y])
	# And out again on her own feet.
	hold(&"move_back", true)
	await create_timer(0.4).timeout
	hold(&"move_back", false)
	await create_timer(0.5).timeout
	await walk(Vector2(-5.5, 1.6), 0.8, Callable(), 8.0)
	mark("END at %s busy=%s" % [here(), tale.get("_busy")])
	print("SALT_DONE")
	quit()


## Nearest her tongue comes to the block's face.
func _measure() -> void:
	while String(bar.get("act")) == "film":
		await process_frame
		var l: SkeletonModifier3D = bar.get("_lick")
		if is_instance_valid(l) and float(l.get("out")) > 0.95 and Engine.get_process_frames() % 6 == 0:
			var sk := l.get_skeleton()
			var o: Vector3 = town.get("o")
			var at: Vector3 = l.get("tip") - o
			mark("tongue bone x=%.2f y=%.2f z=%.2f, floor %.2f" % [at.x, at.y, at.z, player.global_position.y - o.y])


func _play(win: bool) -> void:
	var kx := 0.0
	# The barkeep's end of the bar once the salt is a lick again.
	if town.call("offer", player.global_position) == "lick the salt":
		await walk(Vector2(-13.2, 2.2), 0.4, Callable(), 6.0)
	mark("offer=%s" % town.call("offer", player.global_position))
	await tap(&"interact")
	await until(func() -> bool: return String(bar.get("act")) == "contest", 4.0)
	while String(bar.get("act")) == "contest":
		await create_timer(0.1).timeout
		var x := float(bar.get("lean"))
		var on := bool(bar.get("standing"))
		hold(&"move_left", win and on and x > 0.25)
		hold(&"move_right", win and on and x < -0.25)
	hold(&"move_left", false)
	hold(&"move_right", false)
