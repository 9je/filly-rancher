extends SceneTree
## WHICH STEP OF BUILDING A PONY COSTS 300-600 MS (playtest 2026-12-20 P1). Prints PBUILD.
const Boot := preload("res://scenes/test/ps_boot.gd")
const PonyRigScript := preload("res://scripts/pony_rig.gd")
const ToonStylerScript := preload("res://systems/toon_styler.gd")
const PonyLodScript := preload("res://actors/pony/pony_lod.gd")
const PonyVisualsScript := preload("res://actors/pony/pony_visuals.gd")
var ranch: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	ranch = await Boot.boot(self)
	await Boot.frames(self, 60)
	var sp: Node = ranch.get("spawner")
	var n := 0
	for data: PonyData in sp.call("_spawnable_entries"):
		if ResourceLoader.has_cached(data.model_path):
			continue
		var t := [Time.get_ticks_usec()]
		var lap := func(tag: String) -> String:
			var now := Time.get_ticks_usec()
			var s := "%s=%.0f" % [tag, (now - int(t[0])) / 1000.0]
			t[0] = now
			return s
		var out: Array[String] = []
		var scene: PackedScene = load(data.model_path)
		out.append(lap.call("load"))
		for v in ["none", "planter", "face", "physbone", "mods"]:
			var full := PonyVisualsScript.build(data, "")
			var kill: Array = []
			if v in ["anim", "all"]:
				kill.append_array(full.find_children("*", "AnimationPlayer", true, false))
			if v in ["spring", "all"]:
				kill.append_array(full.find_children("*", "SpringBoneSimulator3D", true, false))
			for m in full.find_children("*", "SkeletonModifier3D", true, false):
				if m is SpringBoneSimulator3D:
					continue
				var nm: String = m.get_class() if m.get_script() == null else (m.get_script() as Script).resource_path.get_file()
				if v == "mods" or (v == "planter" and nm == "hoof_planter.gd") or (v == "face" and nm == "pony_face.gd") or (v == "physbone" and nm == "PhysicalBoneSimulator3D"):
					kill.append(m)
			if v == "none":
				var names: Array = []
				for m in full.find_children("*", "SkeletonModifier3D", true, false):
					names.append(m.get_class() if m.get_script() == null else (m.get_script() as Script).resource_path.get_file())
				out.append(str(names))
			for k in kill:
				k.get_parent().remove_child(k)
				k.free()
			lap.call("x")
			root.add_child(full)
			out.append(lap.call("add_minus_" + v))
			full.queue_free()
			await process_frame
			lap.call("x")
		print("PBUILD %-14s %s" % [data.id, " ".join(out)])
		n += 1
		if n >= 5:
			break
		await Boot.frames(self, 10)
	FileAccess.open("/home/admin/Documents/filly-rancher/scratchpad/pbuild.done", FileAccess.WRITE).store_string("ok")
	quit(0)
