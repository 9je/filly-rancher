extends SceneTree
## WHERE A PONY'S ARRIVAL GOES (perf_daycycle.gd: every arrival 50-200 ms on the main thread,
## model already loaded). Per pony, model cached first: instantiate, hair sim, Retarget.dress,
## add to the tree (_ready of every part), PonyLod.apply, then the first frame she is in view;
## then a whole spawn_guest for the same pony. BUILD id=<> inst hair dress add lod frame1 guest
const Boot := preload("res://scenes/test/ps_boot.gd")
const PonyRigScript := preload("res://scripts/pony_rig.gd")
const PonyLodScript := preload("res://actors/pony/pony_lod.gd")
const IDS := [&"pinkiepie", &"carrottop", &"twilight", &"spitfire", &"rarity", &"lyra"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	while Cinematic.shared(self).playing:
		await process_frame
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport().get_viewport_rid(), true)
	await Boot.frames(self, 30)
	var player: Node3D = ranch.get("player")
	var spawner: Node = ranch.get("spawner")
	var ahead := player.global_position + player.global_transform.basis.z * -4.0
	for id: StringName in IDS:
		var data := load("res://data/ponies/%s.tres" % String(id)) as PonyData
		if data == null:
			continue
		var scene := load(data.model_path) as PackedScene
		await Boot.frames(self, 5)
		var t := Time.get_ticks_usec()
		var pony: Node3D = scene.instantiate()
		var t_inst := Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		PonyRigScript.attach_hair_simulation(pony)
		var t_hair := Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		Retarget.dress(pony, data.model_path)
		var t_dress := Time.get_ticks_usec() - t
		var holder := Node3D.new()
		t = Time.get_ticks_usec()
		ranch.add_child(holder)
		holder.global_position = ahead
		holder.add_child(pony)
		var t_add := Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		PonyLodScript.apply(pony)
		var t_lod := Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		await process_frame
		var t_f1 := Time.get_ticks_usec() - t
		holder.queue_free()
		await Boot.frames(self, 10)
		t = Time.get_ticks_usec()
		var g: Node3D = spawner.call("spawn_guest", data, {}, ahead, 0.0)
		var t_guest := Time.get_ticks_usec() - t
		var vp := root.get_viewport().get_viewport_rid()
		var frames := []
		for k in 3:
			t = Time.get_ticks_usec()
			await process_frame
			frames.append("%.0f(r%.1f g%.1f)" % [(Time.get_ticks_usec() - t) / 1000.0,
				RenderingServer.viewport_get_measured_render_time_cpu(vp),
				RenderingServer.viewport_get_measured_render_time_gpu(vp)])
		print("BUILD_FRAMES id=%s %s" % [id, " ".join(frames)])
		var t_gf := 0
		print("BUILD id=%s inst=%.1f hair=%.1f dress=%.1f add=%.1f lod=%.1f frame1=%.1f | guest=%.1f guest_frame1=%.1f ms" % [
			id, t_inst / 1000.0, t_hair / 1000.0, t_dress / 1000.0, t_add / 1000.0, t_lod / 1000.0,
			t_f1 / 1000.0, t_guest / 1000.0, t_gf / 1000.0])
		if g != null:
			g.queue_free()
		await Boot.frames(self, 10)
	await Boot.frames(self, 30)
	var baked := 0
	for k in PonyLodScript._cache:
		var m: Variant = PonyLodScript._cache[k]
		if m is ArrayMesh and (m as ArrayMesh).has_meta(&"source"):
			baked += 1
	print("BUILD_LODCACHE entries=%d from_bake=%d pending=%d" % [PonyLodScript._cache.size(), baked, PonyLodScript._pending.size()])
	print("BUILD_DONE")
	quit(0)
