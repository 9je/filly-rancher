extends SceneTree
## THE WALK IN, on a later day: the trees with faces, and a bed of poison joke, with real keys.
##   -- --people [--out=<abs>] [--every=0.5]                                                           WILD_WALK_DONE
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var n := 0


func _initialize() -> void:
	_run.call_deferred()


func _wait(secs: float) -> void:
	await create_timer(secs).timeout


func _film(out: String) -> void:
	while out != "":
		await _wait(0.5)
		var img: Image = preload("res://scenes/test/shot_image.gd").of(root)
		if img != null:
			img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
			img.save_jpg(out.path_join("f_%04d.jpg" % n), 0.88)
			n += 1


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out=") and DisplayServer.get_name() != "headless":
			out = a.substr(6)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	player = ranch.get("player")
	rig = ranch.get("_rig")
	var ev: Object = load("res://test_input/real_input.gd")
	var world: Object = ranch.get("_world")
	var story: Object = ranch.call("get_story")
	world.call("set_elapsed", 1200.0 * 14 + 430.0)
	var today := int(world.call("cycle_index"))
	for f: String in ["wood_met", "wood_found", "wood_kept", "wood_splinter", "wood_counted"]:
		story.call("set_flag", f)
	story.call("set_var", "wood_day", today - 1)
	var place: Node3D = ranch.call("deep_everfree")
	var tale: Node3D = place.get("story")
	tale.call("tick", 1, today)
	place.call("_build")
	place.set("inside", true)
	(place.get("rnl") as Node3D).visible = false
	ranch.call("in_the_wood", true)
	ranch.call("_place_player", place.call("at", 0.0, 6.0, 0.2), PI)
	var faces: Node3D = tale.get("faces")
	var joke: Node3D = tale.get("joke")
	var t := 0.0
	while ((faces.get("trees") as Array).size() < 5 or (joke.get("beds") as Array).is_empty()) and t < 60.0:
		await _wait(0.2)
		t += 0.2
	print("WALK laid out after %.1f s: %d trees, beds %s" % [t, (faces.get("trees") as Array).size(), joke.get("beds")])
	_film(out)
	var bits := int(ranch.get("_economy").get("bits"))
	var goals: Array = []
	for d: Dictionary in faces.get("trees"):
		goals.append(["face", (d.n as Node3D).global_position])
	goals.insert(1, ["joke", place.call("at", joke.get("beds")[0].x, joke.get("beds")[0].y)])
	for g: Array in goals:
		t = 0.0
		ev.press(&"move_forward")
		while t < 25.0:
			var d: Vector3 = (g[1] as Vector3) - player.global_position
			if Vector2(d.x, d.z).length() < (3.1 if g[0] == "face" else 0.8):
				break
			if player.is_on_wall() and int(t * 60.0) % 45 == 0:
				ev.press(&"jump")
			else:
				ev.release(&"jump")
			rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), 0.2)
			await physics_frame
			t += 1.0 / 60.0
		ev.release(&"move_forward")
		await _wait(1.2)
		print("WALK %s in %.1f s; faces %s; size %.2f" % [g[0], t, (faces.get("trees") as Array).map(func(d: Dictionary) -> int: return int(d.s)), (player.get("visuals") as Node3D).scale.x])
		if g[0] == "joke":
			await _wait(4.0)
			print("WALK   after a while: size %.2f" % (player.get("visuals") as Node3D).scale.x)
	t = 0.0
	while bool(joke.get("small_now")) and t < 60.0:
		await _wait(0.5)
		t += 0.5
	await _wait(1.0)
	print("WALK her own size again: %.2f; bits +%d" % [(player.get("visuals") as Node3D).scale.x, int(ranch.get("_economy").get("bits")) - bits])
	print("WILD_WALK_DONE")
	if out != "":
		preload("res://scenes/test/shot_image.gd").of(root).save_jpg(out.path_join("end.jpg"), 0.86)
	quit()
