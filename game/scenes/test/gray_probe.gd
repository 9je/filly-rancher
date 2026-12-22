extends SceneTree
## THE ONE WHO GOT AWAY, FILMED (world/gray_pony.gd): Day 2, the trail from the gate, coming on
## the hollow, the gift, what happens.   -- --out=<abs dir>
##   GRAY <what> ...    GRAY_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
var out := ""
var n := 0


func _initialize() -> void:
	_run.call_deferred()


func _shoot() -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join("%02d.jpg" % n), 0.9)
	n += 1


func _film(every: float, most: float) -> void:
	var t0 := Time.get_ticks_msec()
	var cine := Cinematic.shared(self)
	while not cine.playing and Time.get_ticks_msec() - t0 < 4000:
		await process_frame
	var t := 0.0
	var next := 0.4
	while cine.playing and t < most:
		await process_frame
		t += 1.0 / 30.0
		if t >= next:
			next += every
			await _shoot()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	(ranch.get("_world") as Object).call("set_elapsed", float(load("res://systems/world_state.gd").CYCLE_SECONDS) + 200.0)
	# Clear skies (the boot seed's Day 2 may rain).
	(ranch.get("_world") as Object).call("pin", 1, 0)
	ranch.call("_refresh_yard")
	var gray: Node3D = ranch.call("gray_pony")
	var player := ranch.get("player") as CharacterBody3D
	var rig: Node3D = (ranch.get("hunt").get("encounters") as Node).get("rig")
	print("GRAY trail pieces ", gray.get_child_count())
	for leg: Array in [[Vector2(66, 31), Vector2(62, 39)], [Vector2(68, 48.5), Vector2(70, 54)]]:
		player.global_position = gray.call("_at", leg[0]) + Vector3(0, 0.2, 0)
		var d: Vector2 = leg[1] - leg[0]
		rig.call("reset_look", atan2(-d.x, -d.y))
		await Boot.frames(self, 40)
		await _shoot()
	# The trail from over the trees' feet, looking down along it.
	var cam := Camera3D.new()
	ranch.add_child(cam)
	for look: Array in [[Vector2(66, 28), 5.0, Vector2(62.5, 38)], [Vector2(63, 40), 5.0, Vector2(68, 50)], [Vector2(70, 53), 4.0, Vector2(79, 59.5)]]:
		cam.global_position = gray.call("_at", look[0]) + Vector3(0, look[1], 0)
		cam.look_at(gray.call("_at", look[2]))
		cam.make_current()
		await Boot.frames(self, 6)
		await _shoot()
	cam.queue_free()
	(rig.find_children("*", "Camera3D", true, false)[0] as Camera3D).make_current()
	var inv: Object = ranch.call("_current_inventory")
	print("GRAY offer empty-handed '", gray.call("offer", gray.call("hollow"), inv), "'")
	player.global_position = gray.call("_at", Vector2(72, 55.5)) + Vector3(0, 0.2, 0)
	rig.call("reset_look", atan2(-7.0, -4.0))
	await _film(1.1, 12.0)
	await Boot.frames(self, 30)
	await _shoot()
	inv.call("add", &"daffodil", 1)
	player.global_position = gray.call("_at", Vector2(77.6, 59.0)) + Vector3(0, 0.2, 0)
	await Boot.frames(self, 30)
	await _shoot()
	print("GRAY offer '", gray.call("offer", player.global_position, inv), "' state ", gray.get("state"))
	var bits: int = int(ranch.get("_game_state").get("bits"))
	print("GRAY gave ", gray.call("give", inv, func(b: int) -> void: print("GRAY paid ", b)))
	await _film(1.0, 24.0)
	await Boot.frames(self, 20)
	await _shoot()
	print("GRAY after state ", gray.get("state"), " fed ", gray.call("fed_today"), " offer '", gray.call("offer", player.global_position, inv), "' shots ", n)
	print("GRAY_DONE")
	quit(0)
