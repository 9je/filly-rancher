extends SceneTree
## THE MAYOR'S TEA (world/tea_morning.gd) with the real keys. good: goes to whoever is out, pours when
## she turns that way; idle: does nothing.  Run with --fixed-fps 60.
##   -- [--how=good|idle] [--n=8] [--out=<abs>]   TEP_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var how := "good"
	var n := 8
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--how="):
			how = a.substr(6)
		elif a.begins_with("--n="):
			n = int(a.substr(4))
		elif a.begins_with("--out=") and DisplayServer.get_name() != "headless":
			out = a.substr(6)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	var cin := Cinematic.shared(self)
	cin.skip()
	var player := ranch.get("player") as CharacterBody3D
	var story: Object = ranch.call("get_story")
	story.call("set_var", "reveal_route", "heist")
	story.call("set_var", "heist_day", 1)
	for f in ["first_sight", "heist_seen", "heist_jar", "heist_key", "heist_hole", "heist_cello", "heist_night"]:
		story.call("set_flag", f)
	story.call("set_var", "heist_night_day", 7)
	story.call("set_var", "heist_out", ["lyra", "carrottop", "berrypunch", "minuette", "bonbon", "caramel", "cheerilee", "flitter"].slice(0, n))
	var h: Node3D = ranch.call("heist_board")
	h.call("tick", 0, 8)
	h.call("tick", 0, 8)
	var tea: Node3D = h.get("tea")
	print("TEP state=%d at=%s calling=%s" % [tea.get("state"), tea.get("at"), h.call("calling")])
	if int(tea.get("state")) != 1:
		print("TEP_DONE")
		quit()
		return
	ranch.call("_place_player", (tea.call("_g", Vector2(1.6, 2.4)) as Vector3) + Vector3(0, 0.1, 0), 0.0)
	for i in 10:
		await physics_frame
	print("TEP offer=%s" % h.call("offer", player.global_position))
	h.call("use")
	var bits: int = (ranch.get("_economy") as Object).get("bits") if "bits" in ranch.get("_economy") else -1
	var t := 0.0
	var said := 0.0
	var shot := 0
	var press := 0.0
	while t < 160.0 and int(tea.get("state")) != 4:
		await physics_frame
		t += 1.0 / 60.0
		press -= 1.0 / 60.0
		Input.action_release(&"move_forward")
		if int(tea.get("state")) == 3 and how == "good":
			var here: Vector2 = tea.call("_flat", player.global_position)
			var want := here
			var worst := INF
			for p: Dictionary in tea.get("ponies"):
				if int(p.where) == 1 and float(p.on) > 0.8:
					var q: Vector2 = tea.call("path", p, p.on)
					var off := absf(Vector2(-sin(float(tea.get("look"))), -cos(float(tea.get("look")))).angle_to(q)) * 3.0 + here.distance_to(q) * 0.4
					if off < worst:
						worst = off
						want = q.limit_length(5.6)
			var o := str(tea.call("offer", player.global_position))
			if press <= 0.0 and (o == "shoo" or o == "more tea" and worst < 5.0):
				h.call("use")
				press = 0.3
			if worst == INF:
				want = Vector2(0.0, 2.2)
			if here.distance_to(want) > 1.2:
				# Round the table, not through it.
				var d := (want - here).normalized()
				if here.length() < 2.6 and d.dot(-here.normalized()) > 0.5:
					d = Vector2(-here.y, here.x).normalized() * (1.0 if here.cross(want) > 0 else -1.0)
				(player.get_node(^"CameraPivot/CameraRig") as Node).call("reset_look", atan2(-d.x, -d.y))
				Input.action_press(&"move_forward")
		if t > said:
			said += 10.0 if out == "" else 2.5
			print("TEP %5.1f s state=%d clock=%.0f statues=%d slices=%d out=%s you=%s look=%.1f" % [t, tea.get("state"), tea.get("clock"), tea.get("statues"), tea.get("slices"), (tea.get("ponies") as Array).map(func(p: Dictionary) -> int: return p.where), tea.call("_flat", player.global_position), tea.get("look")])
			if out != "":
				DirAccess.make_dir_recursive_absolute(out)
				await preload("res://scenes/test/shot_image.gd").drawn()
				var img := preload("res://scenes/test/shot_image.gd").of(root)
				img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
				img.save_jpg(out.path_join("tea_%02d.jpg" % shot), 0.9)
				shot += 1
	Input.action_release(&"move_forward")
	print("TEP end state=%d statues=%d slices=%d out=%s gone=%s" % [tea.get("state"), tea.get("statues"), tea.get("slices"), story.call("get_var", "heist_out", []), story.call("get_var", "heist_gone", [])])
	h.call("tick", 0, 8)
	print("TEP after: calling=%s tea=%d" % [h.call("calling"), tea.get("state")])
	print("TEP_DONE")
	quit()
