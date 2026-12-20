extends SceneTree
const Boot := preload("res://scenes/test/ps_boot.gd")
const PonyRigScript := preload("res://scripts/pony_rig.gd")
const PonyVisualsScript := preload("res://actors/pony/pony_visuals.gd")
const PonyLodScript := preload("res://actors/pony/pony_lod.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	await Boot.frames(self, 30)
	var sp: Node = ranch.get("spawner")
	for data: PonyData in sp.call("_spawnable_entries"):
		if not data.id in [&"twilight", &"rainbowdash"]:
			continue
		for pass_i in 2:
			var t := [Time.get_ticks_usec()]
			var lap := func(tag: String) -> String:
				var now := Time.get_ticks_usec()
				var s := "%s=%.0f" % [tag, (now - int(t[0])) / 1000.0]
				t[0] = now
				return s
			var out: Array[String] = []
			var scene: PackedScene = load(data.model_path)
			out.append(lap.call("load"))
			var pony: Node3D = scene.instantiate()
			out.append(lap.call("inst"))
			PonyRigScript.attach_hair_simulation(pony)
			out.append(lap.call("hair"))
			Retarget.dress(pony, data.model_path)
			out.append(lap.call("retarget"))
			pony.free()
			var full := PonyVisualsScript.build(data, "")
			out.append(lap.call("full_build"))
			root.add_child(full)
			out.append(lap.call("add"))
			for mi: MeshInstance3D in full.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh is ArrayMesh:
					print("PTWI   key %s cached=%s" % [PonyLodScript._key(mi.mesh), PonyLodScript._cached(PonyLodScript._key(mi.mesh)) != null])
			PonyLodScript.apply(full)
			out.append(lap.call("lod"))
			var store := {}
			for mi: MeshInstance3D in full.find_children("*", "MeshInstance3D", true, false):
				var t0 := Time.get_ticks_usec()
				ToonStyler.style(mi, &"pony", store)
				var ms := (Time.get_ticks_usec() - t0) / 1000.0
				if ms > 5.0:
					var names: Array = []
					for i in mi.mesh.get_surface_count():
						var m := mi.get_active_material(i)
						names.append(m.resource_name if m else "")
					print("PTWI   slow mesh %s %.0f ms %s" % [mi.name, ms, names])
			out.append(lap.call("style"))
			print("PTWI %s pass%d %s" % [data.id, pass_i, " ".join(out)])
			full.queue_free()
			await Boot.frames(self, 5)
	FileAccess.open("/home/admin/Documents/filly-rancher/scratchpad/ptwi.done", FileAccess.WRITE).store_string("ok")
	quit(0)
