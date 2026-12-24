extends SceneTree
## THE GLASSES AND THE HEART AS THE PLAYER SEES THEM, in motion (world/caves_story.gd _turned, _faces;
## world/cave_light.gd). Steps are set; walking and leaning are by the controls.
##   -- --out=<abs> [--only=rail,long,room,heart,behind]   CVK_DONE
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var caves: Node3D
var light: Node3D
var tale: Node3D
var ev: Object
var out := ""
var shot := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := PackedStringArray(["rail", "long", "room", "heart", "behind"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	player = ranch.get("player")
	rig = ranch.get("_rig")
	ev = load("res://test_input/real_input.gd")
	caves = ranch.call("crystal_caves")
	light = caves.get("light")
	tale = caves.get("story")
	var story: Object = (ranch.get("_game_state") as Object).get("story")
	story.call("set_flag", "caves_met")
	caves.call("_build")
	caves.call("step_in", true)
	if "rail" in only:
		await _steps(2)
		await _at(-5.6, 13.0, Vector3(-8.5, 1.5, 18.0))
		await _at(-5.2, 19.0, Vector3(-11.0, 1.2, 19.0))
		await _film("rail_front", 2)
		await _at(-4.6, 17.0, Vector3(-9.5, 1.2, 19.2))
		await _walk(Vector2(-4.8, 21.5), Vector3(-9.5, 1.2, 19.2), "rail", 16)
	if "long" in only:
		await _steps(5)
		await _at(8.9, 74.6, Vector3(11.5, 1.2, 77.0))
		await _walk(Vector2(7.6, 80.0), Vector3(12.5, 1.2, 79.0), "long", 30)
	if "room" in only:
		await _steps(5)
		await _at(-4.0, 105.4, Vector3(14.0, 1.7, 116.0))
		await _film("room_look", 2)
		await _lean(Vector3(14.0, 1.65, 116.0), "room_five", 14)
		await _at(2.6, 114.4, Vector3(14.0, 1.6, 116.0))
		await _film("room_stump", 3)
		await _lean(Vector3(-5.0, 1.65, 122.5), "room_wrong", 6)
		await _press(&"interact")
		await _lean(Vector3(21.0, 1.65, 122.5), "room_hers", 14)
		await _steps(8)
		await _at(4.4, 117.0, Vector3(9.0, 1.4, 124.0))
		await _walk(Vector2(3.4, 126.4), Vector3(12.0, 1.3, 125.0), "room_leaves", 30)
	if "heart" in only:
		await _steps(11)
		await _at(9.0, 174.6, Vector3(0.0, 5.0, 164.0))
		await _film("heart_asks", 6)
		await _lean(light.get("_gates")[3].at, "gate_no", 26)
		await _press(&"interact")
		await _steps(11)
		await _lean(light.HEART_AT, "heart_on", 16)
		for i in 100:
			if Cinematic.is_playing():
				break
			await process_frame
		var k := 0
		while Cinematic.is_playing() and k < 60:
			await _film("cine", 1, 14)
			k += 1
		await _at(0.0, 142.2, _pane())
		await _film("pane_wait", 3)
		await _lean(_pane(), "pane_on", 24)
		await _lean(_pane(), "pane_dodge", 34, true)
		await _press(&"interact")
		# From the side, and from behind.
		var n: Node3D = (light.get("_panes") as Array)[int(light.get("pane"))].n
		for a: float in [-60.0, -35.0, 0.0, 35.0, 60.0, 180.0]:
			var l: Vector3 = caves.call("local", n.global_transform * (Vector3(sin(deg_to_rad(a)), 0, cos(deg_to_rad(a))) * 5.0))
			await _at(l.x, l.z, _pane())
			await _film("side_%03d" % int(a + 200), 1)
		await _at(1.5, 176.5, Vector3(0, 0.0, 183.5))
		await _film("door", 2)
	if "behind" in only:
		await _steps(13)
		tale.call("_seek")
		var n: Node3D = (light.get("_panes") as Array)[int(light.get("pane"))].n
		for a: float in [-60.0, 0.0, 60.0, 180.0]:
			var l: Vector3 = caves.call("local", n.global_transform * (Vector3(sin(deg_to_rad(a)), 0, cos(deg_to_rad(a))) * 6.0))
			await _at(l.x, l.z, _pane())
			await _film("behind_%03d" % int(a + 200), 1)
	# The file scratchpad/gpu_run.sh waits for.
	shot = 250
	await _film("door", 1)
	print("CVK_DONE")
	quit()


func _pane() -> Vector3:
	return (light.get("_panes") as Array)[maxi(int(light.get("pane")), 0)].at


func _steps(n: int) -> void:
	while int(light.get("_step")) < n:
		light.call("_do", light.get("_step"), true)
		light.set("_step", int(light.get("_step")) + 1)
		light.call("_hand_on", true)
	# A grown way is firm from the next tick.
	await physics_frame
	await physics_frame
	for l: Dictionary in light.get("_lamps"):
		(l.l as OmniLight3D).light_energy = float(l.e) if int(l.at) <= int(light.get("_step")) else 0.0


func _at(x: float, z: float, look: Vector3) -> void:
	player.global_position = caves.call("at", x, z, 0.25)
	if not is_nan(float(light.call("board", x, z))):
		player.global_position.y = (caves.get("o") as Vector3).y + 0.4
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_turn(look, 9.0)
	await process_frame
	for i in 45:
		_turn(look, 9.0)
		await physics_frame


func _turn(to: Vector3, most: float) -> void:
	var cam := root.get_camera_3d()
	var d := (caves.call("place", to) as Vector3) - cam.global_position
	var look := -cam.global_basis.z
	rig.call("add_look_delta", -clampf(angle_difference(atan2(-look.x, -look.z), atan2(-d.x, -d.z)), -most, most), -clampf(asin(d.normalized().y) - asin(look.y), -most, most))


func _press(a: StringName) -> void:
	ev.press(a)
	await create_timer(0.1).timeout
	ev.release(a)


func _walk(to: Vector2, look: Vector3, name: String, frames: int) -> void:
	var held: StringName = &""
	for i in frames * 3:
		var l: Vector3 = caves.call("local", player.global_position)
		var d := to - Vector2(l.x, l.z)
		if d.length() < 0.4:
			break
		_turn(look, 0.05)
		# Which key goes that way, as the lens stands.
		var w: Vector3 = caves.call("dir_to_world", Vector3(d.x, 0, d.y).normalized())
		var f := -rig.global_basis.z
		var r := rig.global_basis.x
		var key: StringName = &"move_forward" if w.dot(f) > 0.7 else (&"move_back" if w.dot(f) < -0.7 else (&"move_right" if w.dot(r) > 0.0 else &"move_left"))
		if key != held:
			if held != &"":
				ev.release(held)
			ev.press(key)
			held = key
		await physics_frame
		if i % 3 == 0:
			await _film(name, 1, 1)
	if held != &"":
		ev.release(held)


func _lean(at: Vector3, name: String, frames: int, follow := false) -> void:
	if int(light.get("on")) < 0:
		await _press(&"interact")
	for i in frames * 5:
		_turn(_pane() if follow else at, 0.04)
		await physics_frame
		if i % 5 == 0:
			await _film(name, 1, 1)


func _film(name: String, n: int, gap := 12) -> void:
	for k in n:
		for i in gap:
			await process_frame
		if DisplayServer.get_name() == "headless":
			shot += 1
			print("CVK ", shot, " ", name)
			continue
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(1120, 630)
		img.save_jpg(out.path_join("%03d_%s.jpg" % [shot, name]), 0.86)
		shot += 1
