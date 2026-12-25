extends SceneTree
## OCTAVIA TUNES THE VALLEY (world/sour_note.gd) with the real keys.
##   -- [--from=0..2] [--only] [--bad] (one jug too full) [--after] (the machine is dead)   SNP_DONE
var ranch: Node
var player: CharacterBody3D
var s: Node3D
var bad := 0
var sloppy := false


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	bad += int(not good)
	print("SNP %s %s" % ["ok  " if good else "BAD ", what])


func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await physics_frame
		t += 1.0 / 60.0


func _till(f: Callable, secs: float) -> bool:
	var t := 0.0
	while t < secs:
		if f.call():
			return true
		await physics_frame
		t += 1.0 / 60.0
	return false


func _press() -> void:
	Input.action_press(&"interact")
	await physics_frame
	await physics_frame
	Input.action_release(&"interact")


func _go(to: Vector3, near: float, secs: float) -> void:
	await _till(func() -> bool:
		var d := (to - player.global_position) * Vector3(1, 0, 1)
		if d.length() < near:
			return true
		root.get_viewport().get_camera_3d().set_meta(&"forward", d.normalized())
		Input.action_press(&"move_forward")
		return false, secs)
	Input.action_release(&"move_forward")
	root.get_viewport().get_camera_3d().remove_meta(&"forward")


func _run() -> void:
	var first := 0
	var last := 2
	var after := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			first = int(a.substr(7))
		elif a == "--bad":
			sloppy = true
		elif a == "--after":
			after = true
		elif a == "--only":
			last = first
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	player = ranch.get("player")
	var story: Object = ranch.call("get_story")
	(load("res://world/kept_turns.gd") as Script).set("looked_at", "tune")
	for f in ["has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "rec_met", "rec_done"]:
		story.call("set_flag", f)
	story.call("set_var", "rec_pages", 15)
	story.call("set_flag", (load("res://encounters/canon_spots.gd") as Script).call("flag", &"octavia"))
	if after:
		story.call("set_flag", (load("res://world/last_night.gd") as Script).get("FLAG"))
	story.call("set_var", "tune_n", first)
	((ranch.get("_game_state") as Object).get("ledger") as Object).call("shut", 40)
	s = ranch.call("sour_note")
	var world: Object = ranch.get("_world")
	for p: Node3D in ranch.call("_plot_slots"):
		if p.call("get_built") != null:
			var inst: PonyInstance = PonyInstance.create(&"octavia")
			(ranch.get("_game_state") as Object).call("add_pony", inst)
			(p.call("get_built") as Node).call("add_pony", inst)
			break
	for d in range(first, last + 1):
		world.call("set_elapsed", (6.0 + d) * 1200.0 + 260.0)
		await _wait(1.0)
		for q in 14:
			for what in ["morning_card", "letter_panel", "show_menu", "depot_menu"]:
				var m := ranch.get(what) as Node
				if m != null and bool(m.call("is_open")):
					m.call("close" if m.has_method("close") else "hide")
			if Cinematic.is_playing():
				Cinematic.shared(self).skip()
			await _wait(1.0)
			if bool(ranch.call("scene_free")):
				break
		var rec: Node3D = ranch.get("_recital")
		ranch.call("_place_player", rec.call("_s", Vector3(0, 0.1, 12.0)), 0.0)
		await _till(func() -> bool: return int(s.get("state")) == 1, 6.0)
		_ok(int(s.get("state")) == 1, "day %d: she is out (due %s, free %s, phase %s, rec %s)" % [d, s.call("_due"), ranch.call("scene_free"), world.call("phase"), rec.get("cellist")])
		if int(s.get("state")) != 1:
			break
		_ok(String((ranch.call("current_objective") as Dictionary).get("words", "")) == "Something is out of tune", "the card: %s" % (ranch.call("current_objective") as Dictionary).get("words"))
		await _wait(2.5)
		await _go((s.get("_cellist") as Node3D).global_position, 2.4, 12.0)
		_ok(String(s.call("offer", player.global_position)) == "help Octavia tune", "offer '%s'" % s.call("offer", player.global_position))
		await _press()
		match d:
			0:
				await _till(func() -> bool: return int(s.get("state")) == 3, 12.0)
				var t := 0.0
				while int(s.get("state")) == 3 and t < 60.0:
					# Toward it, and off the key as it gets near.
					var off := float(s.get("off"))
					var key := &"move_left" if off > 0.0 else &"move_right"
					if absf(off) > 12.0 and float(s.get("_rest")) <= 0.0:
						Input.action_press(key)
						for i in (14 if absf(off) > 90.0 else 5):
							await physics_frame
						Input.action_release(key)
					await physics_frame
					await physics_frame
					t += 0.08
				_ok(int(s.get("k")) == 3, "the hen: %d notes, off %.0f turn %.2f after %.0f s" % [s.get("k"), s.get("off"), s.get("_turn"), t])
			1:
				await _till(func() -> bool: return int(s.get("state")) == 4, 12.0)
				for i in 4 + int(sloppy):
					await _till(func() -> bool: return float(s.get("_rest")) <= 0.0, 4.0)
					await _wait(0.3)
					Input.action_press(&"interact")
					var far := 120.0 if sloppy and i == 1 else -20.0
					await _till(func() -> bool: return float(s.get("off")) >= far, 8.0)
					Input.action_release(&"interact")
					await _wait(0.7)
				await _till(func() -> bool: return int(s.get("state")) != 4, 4.0)
				_ok(int(s.get("k")) == 4 and int(s.get("spilt")) == int(sloppy), "the jugs: %d, spilt %d" % [s.get("k"), s.get("spilt")])
			2:
				if not after:
					await _till(func() -> bool: return int(s.get("state")) == 5, 12.0)
					for i in 3:
						await _go(s.call("_spot", i), 0.9, 20.0)
						await _wait(0.8)
						await _press()
						await _wait(0.4)
						_ok(int(s.get("seek_at")) == i + 1, "spot %d (%.1f away)" % [i, s.call("_far", s.call("_spot", i))])
				await _wait(2.0)
		await _till(func() -> bool: return int(s.get("state")) == 6, 60.0)
		_ok(int(story.call("get_var", "tune_n", 0)) == d + 1, "tuned: %s" % story.call("get_var", "tune_n", 0))
		await _wait(2.0)
		ranch.call("_place_player", rec.call("_s", Vector3(0, 0.1, -30.0)), 0.0)
		await _wait(1.0)
		_ok(int(s.get("state")) == 0 and (s.get("_doubles") as Array).is_empty(), "put away")
	_ok(last < 2 or bool(story.call("has_flag", "tune_done")), "done")
	print("SNP_DONE bad=%d" % bad)
	quit()
