extends SceneTree
## CLOUDSDALE'S VAT (world/cloud_vat.gd), with the real key.   -- [--pour] [--out=<abs>]   VAT_DONE
var out := ""
var _n := 0
var tale: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _shot(n: String) -> void:
	if out != "":
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(960, 540)
		img.save_jpg("%s/%02d_%s.jpg" % [out, _n, n], 0.85)
		_n += 1


func _until(mode_ok: Callable, tag: String, limit := 60.0) -> void:
	var t := 0.0
	var next := 0.0
	while t < limit and not bool(mode_ok.call()):
		await physics_frame
		t += 1.0 / 60.0
		if t >= next:
			next += 1.1
			await _shot(tag)


func _run() -> void:
	var pour := false
	for a in OS.get_cmdline_user_args():
		if a == "--pour":
			pour = true
		elif a.begins_with("--out=") and DisplayServer.get_name() != "headless":
			out = a.substr(6)
			DirAccess.make_dir_recursive_absolute(out)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var player := ranch.get("player") as CharacterBody3D
	var city: Node3D = ranch.call("cloudsdale")
	tale = city.get("shift")
	city.set("force_open", true)
	(ranch.get("_economy") as Object).call("grant", 500)
	tale.call("set_val", ranch.get("DELIVERED_IDS_VAR"), ["pinkiepie", "berrypunch"])
	for f in ["cloud_met", "cloud_done", "cloud_hers"]:
		tale.call("set_flag", f)
	city.call("show_for_probe")
	var seat := (load("res://world/game_props.gd") as Script).call("make_cloud", &"cl_step") as Node3D
	tale.add_child(seat)
	tale.set("_lift", seat)
	seat.global_position = tale.call("_dock_at")
	tale.set("guide", tale.call("_actor", null, tale.call("guide_id")))
	(tale.get("guide") as StageActor).flight.take_off(0.1)
	tale.call("tick", 1, 4)
	await tale.call("_arrive", false)
	var vat: Node3D = tale.get("turn")
	print("VAT wants=%s daily=%s" % [vat.call("wants"), tale.get("daily")])
	tale.set("mode", "vat")
	vat.call("begin")
	await _until(func() -> bool: return int(vat.get("state")) == 1, "begin")
	var at: Vector3 = vat.call("_vat_at")
	ranch.call("_place_player", at + Vector3(0.3, 0.2, 2.4 if pour else -2.4), 0.0 if pour else PI)
	for i in 30:
		await physics_frame
	await _shot("stand")
	print("VAT offer='%s' use=%s" % [tale.call("offer", player.global_position), tale.call("use")])
	if not pour:
		var next := 0.0
		var t := 0.0
		var last := -1
		while t < 40.0 and int(vat.get("state")) != 0:
			await physics_frame
			t += 1.0 / 60.0
			Input.action_release(&"interact")
			var turn_ := int(float(vat.get("_t")) * 2.6 / TAU + 0.5)
			if int(vat.get("state")) == 3 and turn_ != last and cos(float(vat.get("_t")) * 2.6) > 0.8:
				last = turn_
				Input.action_press(&"interact")
			if t >= next:
				next += 0.8
				await _shot("tip")
	else:
		await _until(func() -> bool: return int(vat.get("state")) == 0, "pour")
	print("VAT state=%d pushes=%d mode=%s tipped=%s bits=%d" % [vat.get("state"), vat.get("pushes"), tale.get("mode"), tale.call("flag", "cloud_tipped"), (ranch.get("_economy") as Object).get("bits")])
	if not pour:
		city.call("be_inside", false)
		vat.call("tick", 6)
		var beds: Array = vat.get("_beds")
		print("VAT beds=%d bits=%d mail=%s" % [beds.size(), (ranch.get("_economy") as Object).get("bits"), (ranch.call("get_story") as Object).call("has_mail", &"sunny_spill")])
		var cam := Camera3D.new()
		root.add_child(cam)
		for b: Node3D in beds:
			ranch.call("_place_player", b.global_position + Vector3(0, 0.2, 3.0), 0.0)
			for i in 40:
				await physics_frame
			cam.global_position = b.global_position + Vector3(2.0, 2.4, 4.6)
			cam.look_at(b.global_position)
			cam.make_current()
			await process_frame
			await process_frame
			await _shot("bed")
	print("VAT_DONE")
	quit()
