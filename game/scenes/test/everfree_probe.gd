extends SceneTree
## THE DEEP EVERFREE (world/deep_everfree.gd), in the real game.
##   -- --out=<abs> [--walk] [--spots=a,b]   EFP_DONE
## Stills from a pony's height along the way, and with --walk the tunnel at a walk: a frame each 0.4 m.
const SPOTS := {"valley": [Vector3(86, 0, 96), 180.0, false], "mouth": [Vector3(86, 0, 103), 180.0, false],
	"out": [Vector3(0, 0, 3), 180.0, true], "wood1": [Vector3(2, 0, 14), 180.0, true], "wood2": [Vector3(-5, 0, 32), 180.0, true],
	"wood3": [Vector3(-4, 0, 48), 200.0, true], "bog": [Vector3(8, 0, 64), 180.0, true], "gorge": [Vector3(-2, 0, 103), 180.0, true],
	"bridge": [Vector3(-2, 24.4, 114), 180.0, true], "castle": [Vector3(-2, 0, 135), 180.0, true], "hall": [Vector3(-2, 0.3, 147), 180.0, true],
	"back": [Vector3(0, 0, 14), 0.0, true]}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var only: Array = SPOTS.keys()
	var walk := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--spots="):
			only = Array(a.substr(8).split(",", false))
		walk = walk or a == "--walk"
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var player := ranch.get("player") as CharacterBody3D
	var rig := ranch.get("_rig") as Node3D
	var deep: Node3D = ranch.call("deep_everfree")
	var ghosts: Array[RID] = []
	for id: String in only:
		var s: Array = SPOTS[id]
		var p: Vector3 = s[0]
		if s[2]:
			if not deep.get("_built"):
				deep.call("_build")
			deep.set("inside", true)
			(ranch.get("rnl_world") as Node3D).visible = false
			ranch.call("in_the_wood", true)
			p = deep.call("at", p.x, p.z, p.y + 0.3)
		else:
			deep.set("inside", false)
			p.y = float(ranch.get("rnl_world").call("surface_at", p.x, p.z)) + 0.3
		player.global_position = p
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		rig.call("reset_look", deg_to_rad(float(s[1])))
		for i in 45:
			await process_frame
		await _shot(out.path_join(id + ".jpg"))
		print("EFP %s at %s fps=%d draws=%d" % [id, player.global_position, Engine.get_frames_per_second(),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	if walk:
		deep.set("inside", false)
		(ranch.get("rnl_world") as Node3D).visible = true
		ranch.call("in_the_wood", false)
		var line: PackedVector2Array = PackedVector2Array(deep.get("TUNNEL"))
		var start := Vector3(86, 0, 104)
		start.y = float(ranch.get("rnl_world").call("surface_at", start.x, start.z)) + 0.3
		player.global_position = start
		rig.call("reset_look", PI)
		for i in 30:
			await process_frame
		var ev := load("res://test_input/real_input.gd")
		ev.press(&"move_forward")
		var shot := 0
		var last := player.global_position
		var gone := 0.0
		for i in 1500:
			await physics_frame
			var here := player.global_position
			var foot: Vector3 = deep.get("MOUTH") + (deep.get("AWAY") if here.x > 500.0 else Vector3.ZERO)
			var q := Vector2(here.x - foot.x, here.z - foot.z)
			# Aim along the middle line, 3 m on.
			var aim := Vector2(16, 40)
			for k in line.size():
				if line[k].y > q.y + 2.2:
					aim = line[k]
					break
			var way := aim - q
			rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-way.x, -way.y), 0.12)
			var d := here.distance_to(last)
			last = here
			gone += d if d < 5.0 else 0.0
			if d > 5.0:
				print("EFP CROSSED at ", q, " shot ", shot)
			if gone > 0.4:
				gone = 0.0
				await _shot(out.path_join("walk_%03d.jpg" % shot), 640)
				shot += 1
			if q.y > 36.0:
				break
		ev.release(&"move_forward")
		print("EFP WALK end ", player.global_position, " inside=", deep.get("inside"))
	print("EFP_DONE")
	quit()


func _shot(path: String, w := 1280) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(w, w * 9 / 16)
	img.save_jpg(path, 0.9)
