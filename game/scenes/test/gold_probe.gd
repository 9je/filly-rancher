extends SceneTree
## THE STEWARD'S GOLD (world/gold_ranch.gd), bought piece by piece.   -- [--out=<abs>]   GLP_DONE
var bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	bad += int(not good)
	print("GLP %s %s" % ["ok  " if good else "BAD ", what])


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out=") and DisplayServer.get_name() != "headless":
			out = a.substr(6)
			DirAccess.make_dir_recursive_absolute(out)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	var story: Object = ranch.call("get_story")
	var player := ranch.get("player") as CharacterBody3D
	var g: Node3D = ranch.call("gold_ranch")
	g.call("tick", 1)
	_ok(g.get("_bucket") == null, "no present for those who sent nopony")
	story.call("set_var", "reveal_route", "steward")
	story.call("set_flag", "first_sight")
	story.call("set_var", "gray_sent", 9)
	(ranch.get("_economy") as Object).call("grant", 40000)
	g.call("tick", 1)
	_ok(g.get("_bucket") != null and g.call("lead") != null, "a present")
	var before := int(ranch.call("_current_bits"))
	ranch.call("_place_player", (g.get("_bucket") as Node3D).global_position + Vector3(1.2, 0.1, 0), 0.0)
	await physics_frame
	_ok(g.call("offer", player.global_position) == "take the paint", "take it")
	g.call("use")
	for id: String in ["mailbox", "farmhouse", "market", "barn", "depot", "fences", "statue", "sun"]:
		var at: Vector3 = g.call("_where", id)
		if at == Vector3.INF:
			_ok(false, "nowhere: %s" % id)
			continue
		var stand: Vector3 = at + Vector3(3.0, 0, 3.0) if id == "mailbox" else at + Vector3(5.0, 0, 5.0)
		ranch.call("_place_player", (ranch.call("_ground_point", stand) as Vector3) + Vector3(0, 0.1, 0), 0.0)
		await physics_frame
		# (Other stories begin around it by now.)
		while Cinematic.is_playing():
			Cinematic.shared(self).skip()
			await physics_frame
		var said: String = g.call("offer", player.global_position)
		_ok(said.begins_with("gild ") and String(g.call("_near")) == id, "%s: %s" % [id, said])
		g.call("use")
		for i in 40:
			await physics_frame
		if out != "":
			var cam := Camera3D.new()
			root.add_child(cam)
			var away: float = {"mailbox": 4.0, "statue": 15.0, "sun": 60.0, "fences": 12.0}.get(id, 16.0)
			cam.global_position = at + (Vector3(-0.9, 0.45, 0.5) if id in ["statue", "sun"] else Vector3(0.7, 0.35, 0.7)).normalized() * away + Vector3(0, 1.0, 0)
			cam.look_at(at + Vector3(0, 1.0 if away < 5.0 else 3.0, 0))
			cam.make_current()
			player.visible = false
			for i in 190:
				await physics_frame
			cam.queue_free()
			player.visible = true
			preload("res://scenes/test/shot_image.gd").of(root).save_png("%s/%s.png" % [out, id])
	_ok((g.call("has") as Array).size() == 8, "all of it: %s" % [g.call("has")])
	_ok(before - int(ranch.call("_current_bits")) == 17850, "paid %d" % (before - int(ranch.call("_current_bits"))))
	_ok(g.get("_bucket") == null and not bool(g.get("held")), "the bucket is empty")
	_ok(g.call("offer", player.global_position) == "", "nothing more")
	print("GLP_DONE bad=%d" % bad)
	quit()
