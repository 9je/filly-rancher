extends SceneTree
## THE CRYSTAL CAVES (world/crystal_caves.gd), in the real game.
##   -- --out=<abs> [--step=n] [--spots=a,b] [--day=n]   CVP_DONE
## Stills from the game's own lens: at each spot, with `step` of the light done (a spot can ask for its own).
## [x, z, yaw (0: on into the caves), pitch, in the caves?, steps done]
const SPOTS := {
	"valley": [0, -16, 0, -4, false, 0], "mouth": [-3, -8, 12, 0, false, 0], "hillside": [16, -14, 50, -6, false, 0],
	"enter": [0, 2, 0, 0, true, 0], "one": [1, 8, 0, 4, true, 0], "one_lit": [1, 8, 0, 4, true, 2], "pane": [-4.6, 19, 90, 0, true, 2],
	"split": [-1, 45, 0, -4, true, 2], "split_b": [-1.5, 62, -28, -4, true, 3], "split_lit": [-2, 45, 0, -2, true, 5], "on_way": [8.4, 73, -35, -4, true, 4],
	"looking": [-1, 103, -14, -2, true, 5], "looking_b": [1.0, 114.5, -65, -2, true, 6], "looking_lit": [-3, 104, -18, 0, true, 8], "crate": [0.4, 115, 20, -14, true, 6],
	"heart_dark": [0, 141, 0, 4, true, 8], "heart_2": [-3, 146, 0, 6, true, 10], "heart_lit": [-6, 146, -8, 10, true, 12], "heart_wide": [-15, 151, -45, 14, true, 12], "heart_back": [6, 178, 165, 8, true, 14], "nook": [0, 185, 0, 0, true, 17]}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var only: Array = SPOTS.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--spots="):
			only = Array(a.substr(8).split(",", false))
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var player := ranch.get("player") as CharacterBody3D
	var rig := ranch.get("_rig") as Node3D
	var caves: Node3D = ranch.call("crystal_caves")
	var light: Node3D = caves.get("light")
	var story: Object = (ranch.get("_game_state") as Object).get("story")
	for id: String in only:
		var s: Array = SPOTS[id]
		var yaw := -PI * 0.5 + deg_to_rad(float(s[2]))
		if s[4]:
			if not caves.get("_built"):
				story.call("set_flag", "caves_met")
				caves.call("_build")
				print("CVP pieces ", caves.get("step_ms"))
				for i in 4:
					await physics_frame
			while int(light.get("_step")) < int(s[5]):
				light.call("_do", light.get("_step"), true)
				light.set("_step", int(light.get("_step")) + 1)
				light.call("_hand_on", true)
			for l: Dictionary in light.get("_lamps"):
				(l.l as OmniLight3D).light_energy = float(l.e) if int(l.at) <= int(light.get("_step")) else 0.0
			if int(s[5]) >= 12 and int(s[5]) < 17:
				(caves.get("story") as Object).call("_seek")
			for k in (light.get("_gems") as Array).size():
				for st: Array in light.STEPS:
					if st[2] == k and (light.STEPS as Array).find(st) < int(s[5]):
						light.get("_gems")[k].dir = light.call("_way_to", k, light.call("_target", (light.STEPS as Array).find(st)).at)
			if not caves.get("inside"):
				caves.call("step_in", true)
			player.global_position = caves.call("at", float(s[0]), float(s[1]), 0.3)
			if not is_nan(float(light.call("board", s[0], s[1]))):
				player.global_position.y = (caves.get("o") as Vector3).y + 0.4
		else:
			if caves.get("inside"):
				caves.call("step_in", false)
			player.global_position = (caves.get("story") as Object).call("_out", float(s[0]), float(s[1]), 0.3)
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		player.call("face", yaw)
		rig.call("reset_look", yaw)
		rig.call("add_look_delta", 0.0, -deg_to_rad(float(s[3])))
		var top := 0
		for i in 130:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(1280, 720)
		img.save_jpg(out.path_join(id + ".jpg"), 0.9)
		print("CVP %s at %s fps=%d draws=%d" % [id, caves.call("local", player.global_position), Engine.get_frames_per_second(),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	print("CVP_DONE")
	quit()
