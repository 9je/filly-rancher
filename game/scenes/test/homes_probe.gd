extends SceneTree
## THE HOUSES THEY BUILD (world/saved_homes.gd): one raised with the real key, then a look at all the lots.
## -- [--lots] [--out=<abs>]   HMP_DONE
func _initialize() -> void:
	_run.call_deferred()


func _shot(out: String, n: String) -> void:
	if out != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, n])


func _run() -> void:
	var out := ""
	var lots := false
	for a in OS.get_cmdline_user_args():
		if a == "--lots":
			lots = true
		elif a.begins_with("--out=") and DisplayServer.get_name() != "headless":
			out = a.substr(6)
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var player := ranch.get("player") as CharacterBody3D
	var story: Object = ranch.call("get_story")
	story.call("set_var", "reveal_route", "heist")
	story.call("set_var", "heist_day", 1)
	for f in ["first_sight", "heist_seen", "heist_jar", "heist_key", "heist_hole", "heist_lantern", "heist_cake", "heist_cloud", "heist_cello", "heist_night", "heist_tea"]:
		story.call("set_flag", f)
	story.call("set_var", "heist_night_day", 7)
	story.call("set_var", "heist_tea_day", 8)
	story.call("set_var", "heist_out", ["lyra", "carrottop", "berrypunch", "minuette", "bonbon", "caramel", "cheerilee", "flitter", "redheart", "cloudchaser", "soarin"])
	var h: Node3D = ranch.call("heist_board")
	for i in 90:
		h.call("tick", 0, 9)
		await physics_frame
		if h.get("homes") != null and int((h.get("homes") as Object).get("state")) == 1:
			break
	var homes: Node3D = h.get("homes")
	print("HMP state=%d wants=%s at=%s" % [homes.get("state"), h.call("wants"), homes.call("spot")])
	for i in 60:
		await physics_frame
	ranch.call("_place_player", (homes.call("spot") as Vector3) + Vector3(0, 0.1, 0.8), 0.0)
	for i in 40:
		await physics_frame
	await _shot(out, "a_found")
	print("HMP you=%s cin=%s covered=%s night=%s last=%s own=%s" % [player.global_position, Cinematic.is_playing(), h.call("covered"), (h.get("night") as Object).get("state"), (h.get("last") as Object).call("on"), homes.call("offer", player.global_position)])
	print("HMP offer=%s use=%s" % [h.call("offer", player.global_position), h.call("use")])
	var t := 0.0
	var n := 0
	var last := -1
	var every := 0.0
	while t < 60.0 and int(homes.get("state")) != 0:
		await physics_frame
		t += 1.0 / 30.0
		every -= 1.0 / 30.0
		Input.action_release(&"interact")
		if int(homes.get("state")) == 3:
			var at := float(homes.get("_t"))
			var b := int(roundf(at / 1.15))
			if b != last and b > 0 and absf(at - b * 1.15) < 0.12:
				last = b
				Input.action_press(&"interact")
		if every <= 0.0:
			every = 1.3
			await _shot(out, "b_%02d" % n)
			n += 1
	print("HMP raised in %.0f s, pulls=%d up=%.2f homes=%s" % [t, homes.get("pulls"), homes.get("up"), story.call("get_var", "homes_up", [])])
	if lots:
		var all: Array = (homes.get_script() as Script).call("pairs", story.call("get_var", "heist_out", []))
		story.call("set_var", "homes_up", all)
		var cam := Camera3D.new()
		cam.fov = 50.0
		root.add_child(cam)
		for i in all.size():
			var x: Transform3D = homes.call("_lot_at", i)
			ranch.call("_place_player", ranch.call("_ground_point", x * Vector3(3.0, 0, 9.0)) + Vector3(0, 0.1, 0), 0.0)
			for k in 60:
				homes.call("tick", 1, 10)
				await physics_frame
			cam.global_position = x * Vector3(6.0, 3.6, 14.0)
			cam.look_at(x * Vector3(0, 2.0, 0))
			cam.make_current()
			for k in 4:
				await process_frame
			await _shot(out, "lot_%d" % i)
	print("HMP_DONE")
	quit()
