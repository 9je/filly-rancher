extends SceneTree
## THE BALLOON, ridden by somebody with keys (world/balloon_ride.gd).
##   look.sh <tag> balloon_film BALLOON_DONE 12 [--short]     BALLOON <what> ...
const Boot := preload("res://scenes/test/ps_boot.gd")
const Shot := preload("res://scenes/test/shot_image.gd")
const RI := preload("res://test_input/real_input.gd")
var out := ""
var every := 12
var shots := 0
var f := 0
var _on := false
var worst := 0.0
var _last := 0
var low := INF


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
		elif a.begins_with("--every="):
			every = int(a.substr(8))
	_run.call_deferred()


func _tick() -> void:
	f += 1
	if out == "" or not _on or f % every != 0:
		return
	var img := Shot.of(root)
	img.resize(960, 540)
	img.save_jpg(out.path_join("f_%04d.jpg" % shots), 0.9)
	shots += 1


func _process(_d: float) -> bool:
	var now := Time.get_ticks_usec()
	if _last > 0 and _on:
		worst = maxf(worst, (now - _last) / 1000.0)
	_last = now
	return false


func _run() -> void:
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	var player: CharacterBody3D = ranch.get("player")
	var rig: Object = ranch.get("hunt").get("encounters").get("rig")
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 + 300.0)
	(ranch.get("_world") as Object).call("pin", 1, 0)
	var b: Node3D = ranch.call("balloon_ride")
	b.call("tick", 1, 1)
	RenderingServer.frame_post_draw.connect(_tick)
	var bag: Node3D = b.get("bag")
	for i in 200:
		await physics_frame
		b.call("tick", 1, 1)
		if b.get("her") != null:
			break
	for i in 40:
		await physics_frame
	# (The ranch looks itself over once it is up, and puts her back at the door when it has.)
	for i in 300:
		await physics_frame
	player.global_position = b.call("g", bag.global_position + Vector3(3.0, 0, -8.0), 0.3)
	rig.call("reset_look", atan2(3.0, -8.0))
	_on = true
	print("BALLOON her ", b.get("her"), " at ", bag.global_position)
	for i in 70:
		await physics_frame
	print("BALLOON you before ", player.global_position)
	RI.press(&"move_forward")
	var t := 0
	while String(b.call("offer", player.global_position)) == "" and t < 300:
		_toward(rig, bag.global_position - player.global_position)
		await physics_frame
		t += 1
		if t % 30 == 0:
			print("BALLOON  .. ", player.global_position)
	RI.release(&"move_forward")
	print("BALLOON offered after ", t, " you ", player.global_position, " cam ", root.get_camera_3d().get_path(), " prompt ", ranch.call("interaction_prompt") if ranch.has_method("interaction_prompt") else "?")
	for i in 20:
		await physics_frame
	await _press_e()
	for i in 30:
		await physics_frame
	print("BALLOON riding ", b.call("riding"))
	if not bool(b.call("riding")):
		print("BALLOON_BAD E did not get you in")
		b.call("use")
	for i in 200:
		await physics_frame
	# Round the valley: toward each of these, by turning the lens the way a hand would and holding forward.
	RI.press(&"move_forward")
	for goal: Vector2 in [Vector2(-28, -34), Vector2(-70, 22)] if "--short" in OS.get_cmdline_user_args() else [Vector2(-28, -34), Vector2(0, 25), Vector2(62, 24), Vector2(74, -52), Vector2(26, -88), Vector2(-74, -49), Vector2(-89, -14), Vector2(-70, 22)]:
		t = 0
		while Vector2(bag.global_position.x - goal.x, bag.global_position.z - goal.y).length() > 7.0 and t < 1300:
			var way := goal - Vector2(bag.global_position.x, bag.global_position.z)
			_toward(rig, Vector3(way.x, 0, way.y))
			low = minf(low, bag.global_position.y - float(b.call("clear_height", bag.global_position, false)))
			await physics_frame
			t += 1
		print("BALLOON at ", goal, " after ", t, " y ", snappedf(bag.global_position.y, 0.1), " popped ", b.get("popped"))
	RI.release(&"move_forward")
	print("BALLOON nearest to a roof ", snappedf(low, 0.01), " worst frame ", int(worst), " ms")
	for i in 60:
		await physics_frame
	await _press_e()
	t = 0
	while bool(b.call("riding")) and t < 1500:
		await physics_frame
		t += 1
	print("BALLOON down after ", t, " bag ", bag.global_position, " you ", player.global_position)
	for i in 90:
		await physics_frame
	print("BALLOON you now ", player.global_position, " floor ", player.is_on_floor())
	print("BALLOON_DONE")
	quit()


func _press_e() -> void:
	RI.press(&"interact")
	for i in 4:
		await physics_frame
	RI.release(&"interact")
	await physics_frame


func _toward(rig: Object, way: Vector3) -> void:
	var yaw: float = (rig as Node3D).global_rotation.y
	rig.call("add_look_delta", clampf(-angle_difference(yaw, atan2(-way.x, -way.z)), -0.06, 0.06), 0.0)
