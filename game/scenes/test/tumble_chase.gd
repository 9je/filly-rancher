extends SceneTree
## TUMBLE BEHIND A HOPPING PLAYER (playtest 2026-12-21 N38: "a teleporting mess ... as you bhop
## around looks like shit"), then stopped beside her (N17). A camera to the side holds
## them both. JUMP lines: she moved further in one tick than her top speed allows.
##   -s res://scenes/test/tumble_chase.gd -- --out=<dir>    CHASE_DONE jumps=<n> seen=<n> far=<m>
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0].trim_prefix("--out=")
	var ranch: Node3D = await Boot.boot(self)
	for f in ["intro_mayor", "has_scoop", "tumble_joined", "met_fennel", "tour_done"]:
		ranch.get("_game_state").get("story").call("set_flag", f)
	(ranch.get("_world") as Object).call("pin", 1, 0)
	await Boot.frames(self, 60)
	paused = false
	var player := ranch.get("player") as CharacterBody3D
	player.set("autohop", true)
	player.global_position = Vector3(-20, 5, -96)
	await Boot.frames(self, 30)
	ranch.get("people").call("populate")
	await Boot.frames(self, 5)
	var t: CharacterBody3D = ranch.get("people").call("npc", &"tumble")
	if t == null:
		print("CHASE_DONE no tumble")
		quit(1)
		return
	t.global_position = player.global_position + Vector3(1.5, 0.2, 1.5)
	t.call("set_mode_follow", player)
	await Boot.frames(self, 30)
	# The player steers by the camera that is current: hers, but for the frames that are kept.
	var hers := root.get_camera_3d()
	var cam := Camera3D.new()
	cam.fov = 60.0
	ranch.add_child(cam)
	hers.make_current()
	Input.action_press(&"move_forward")
	Input.action_press(&"jump")
	var was := t.global_position
	var jumps := 0
	var seen := 0
	var far := 0.0
	var n := 0
	var ticks := 0
	var dir := Vector3.LEFT
	while n < 16:
		await physics_frame
		ticks += 1
		var moved := was.distance_to(t.global_position)
		was = t.global_position
		var gap := t.global_position.distance_to(player.global_position)
		far = maxf(far, gap)
		if moved > 0.45:
			jumps += 1
			var on_screen := hers.is_position_in_frustum(t.global_position)
			seen += int(on_screen)
			print("JUMP tick %d moved %.2f gap %.1f on_screen %s" % [ticks, moved, gap, on_screen])
		var v := player.velocity
		v.y = 0
		if v.length() > 1.0:
			dir = dir.slerp(v.normalized(), 0.05).normalized()
		# From above and to the side, both of them in it.
		var mid := (player.global_position + t.global_position) * 0.5
		cam.global_position = mid + dir.cross(Vector3.UP) * (4.0 + gap * 0.6) + Vector3(0, 3.5 + gap * 0.4, 0)
		cam.look_at(mid + Vector3(0, 0.6, 0))
		if ticks == 540:
			Input.action_release(&"move_forward")
			Input.action_release(&"jump")
		if ticks % 45 == 0:
			cam.make_current()
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out.path_join("%02d.jpg" % n))
			print("CHASE %d gap %.1f speed %.1f tumble %.1f" % [n, gap, v.length(), t.velocity.length()])
			n += 1
			hers.make_current()
	print("CHASE_DONE jumps=%d seen=%d far=%.1f" % [jumps, seen, far])
	quit(0)
