extends SceneTree
## THE FOUR LOCKED GATES (2026-12-22): each from 9 m outside, at a pony's height, with the prompt.
##   -- --out=<abs> [--bits=N] [--open]     GATE_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var bits := 0
	var open := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--bits="):
			bits = int(a.substr(7))
		open = open or a == "--open"
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var player := ranch.get("player") as CharacterBody3D
	var rig := ranch.get("_rig") as Node3D
	if bits > 0:
		ranch.get("_economy").set("bits", bits)
	for f: RegionFence in ranch.call("get_region_fences"):
		if f.region().permit_cost <= 0:
			continue
		var id := String(f.region().id)
		for off: float in [9.0, 2.2]:
			var at := f.gate_point(off)
			var into := f.gate_point(0.0) - at
			at.y = float(ranch.get("terrain").call("height_at", at.x, at.z)) + 0.2
			player.global_position = at
			player.velocity = Vector3.ZERO
			rig.global_rotation.y = atan2(-into.x, -into.z)
			for i in 40:
				await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(960, 540)
			img.save_jpg(out.path_join("%s_%d.jpg" % [id, int(off)]), 0.9)
			print("GATE %s off=%.1f player=%s gate=%s prompt=%s" % [id, off, player.global_position.round(), f.gate_position().round(), ranch.get("_prompt_text")])
	if open:
		var ev := load("res://test_input/real_input.gd")
		var f: RegionFence = ranch.call("_next_permit_fence")
		var at := f.gate_point(2.2)
		at.y = float(ranch.get("terrain").call("height_at", at.x, at.z)) + 0.2
		player.global_position = at
		for i in 30:
			await process_frame
		ev.press(&"interact")
		await process_frame
		await process_frame
		ev.release(&"interact")
		for i in 170:
			await process_frame
			if i % 24 == 0:
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				img.resize(960, 540)
				img.save_jpg(out.path_join("z_open_%03d.jpg" % i), 0.9)
		print("GATE opened=%s bits=%s" % [f.is_open(), ranch.call("_current_bits")])
		# A bought permit must not shut what was already open (the Everfree, 2026-12-22).
		for g: RegionFence in ranch.call("get_region_fences"):
			print("GATE after: %s open=%s" % [g.region().id, g.is_open()])
	print("GATE_DONE")
	quit()
