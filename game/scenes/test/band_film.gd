extends SceneTree
## THE INSTRUMENTS IN THE GRASS AND WHO FOLLOWS, from the player's own lens (owner 2026-12-26, Q7: "they walk through a rock"): five
## presses, and then she trots along beside them.   -- --frames=<abs> --every=0.25 [--still]   BAND_DONE


func _initialize() -> void:
	_run.call_deferred()


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await physics_frame


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var player := ranch.get("player") as CharacterBody3D
	var odd: Node3D = ranch.call("odd_things")
	var more: Node = odd.get("more")
	await _wait(1.0)
	paused = false
	var at: Vector3 = odd.call("_spot", "band")
	ranch.call("_place_player", at + Vector3(1.0, 0.1, 1.1), PI * 0.5 - 0.1)
	ranch.set("_interactive", true)
	await _wait(2.5)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	for k in 5:
		print("BAND %d offer '%s'" % [k, odd.call("offer", player.global_position)])
		Input.action_press(&"interact")
		await _wait(0.12)
		Input.action_release(&"interact")
		await _wait(1.3)
	if "--still" in OS.get_cmdline_user_args():
		await _wait(17.0)
		print("BAND_DONE")
		quit()
		return
	# Along beside them, on the south of them, a lens behind her that looks where they go.
	for i in int(17.0 * 60.0):
		var file: Array = (more.get("_file") as Array).filter(func(s: Variant) -> bool: return is_instance_valid(s) and (s as Node3D).visible)
		if file.is_empty():
			if i > 200:
				break
		else:
			var lead := (file[file.size() / 2] as Node3D).global_position
			var want := lead + Vector3(2.6, 0, 2.2)
			var to := (want - player.global_position) * Vector3(1, 0, 1)
			if to.length() > 0.6:
				var q := ranch.call("_ground_point", player.global_position + to.normalized() * minf(to.length(), 0.05)) as Vector3
				player.global_position = Vector3(q.x, maxf(q.y, player.global_position.y - 0.05), q.z)
		await physics_frame
	print("BAND_DONE")
	quit()
