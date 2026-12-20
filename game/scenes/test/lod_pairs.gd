extends SceneTree
## LOD / draw-distance check (2026-12-20 lag pass): the same camera twice, "ref" (mesh LOD off,
## no draw distances: the old look) and "lod" (as shipped, High), plus "low" (Low's threshold).
## Writes <out>/<view>_<ref|lod|low>.png, prints LODPAIR lines.
const Boot := preload("res://scenes/test/ps_boot.gd")
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	_run.call_deferred()


func _first(ranch: Node, prefix: String) -> Vector3:
	for m in ranch.find_children(prefix + "*", "MultiMeshInstance3D", true, false):
		var mmi := m as MultiMeshInstance3D
		if mmi.multimesh != null and mmi.multimesh.instance_count > 0:
			return mmi.global_transform * mmi.multimesh.get_instance_transform(0).origin
	return Vector3.ZERO


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	root.get_window().size = Vector2i(1600, 900)
	await Boot.frames(self, 120)
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 60
	ranch.add_child(cam)
	cam.make_current()
	var chair := _first(ranch, "rnl_pool_table_chair")
	var tree := _first(ranch, "rnl_appleacres_tree_new1_revamp")
	var player: Node3D = ranch.get("player")
	var views := {
		"chairs45": [chair + Vector3(45, 10, 0), chair],
		"chairs85": [chair + Vector3(85, 16, 0), chair],
		"orchard": [tree + Vector3(-25, 12, 25), tree],
		"valley": [player.global_position + Vector3(0, 30, 40), player.global_position + Vector3(0, 0, -60)],
	}
	var mmis: Array = ranch.find_children("*", "MultiMeshInstance3D", true, false)
	var ranges := {}
	for m in mmis:
		ranges[m] = (m as GeometryInstance3D).visibility_range_end
	for v: String in views:
		var pair: Array = views[v]
		cam.global_position = pair[0]
		cam.look_at(pair[1])
		for mode in ["ref", "lod", "low"]:
			var vp := root.get_viewport()
			vp.mesh_lod_threshold = {"ref": 0.0, "lod": 1.0, "low": 4.0}[mode]
			for m in mmis:
				(m as GeometryInstance3D).visibility_range_end = 0.0 if mode == "ref" else float(ranges[m])
			await Boot.frames(self, 20)
			root.get_texture().get_image().save_png(out.path_join("%s_%s.png" % [v, mode]))
			print("LODPAIR %s %s prims=%d" % [v, mode, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	print("LODPAIR_DONE")
	quit(0)
