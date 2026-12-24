extends SceneTree
## THE VALLEY GOING GRAY (world/gray_valley.gd): the same three views at four stages.
##   -- --out=<abs>   GRP_DONE
const VIEWS := {"her": [Vector3.ZERO, Vector3.ZERO], "home": [Vector3(-58, 9, 26), Vector3(-90, 3, 0)], "town": [Vector3(-10, 14, 40), Vector3(-10, 3, -10)], "lawn": [Vector3(-70, 5, 26), Vector3(-84, 2, 12)], "far": [Vector3(-70, 26, 70), Vector3(20, 6, -40)]}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var story: Object = ranch.get("_game_state").get("story")
	(ranch.get("_world") as Object).call("set_elapsed", 7.0 * 1200.0 + 420.0)
	story.call("set_var", "reveal_route", "steward")
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	var g: Node = ranch.call("gray_valley")
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 60.0
	for n: int in [0, 1, 5, 14, 60]:
		story.call("set_var", "gray_sent", n)
		g.call("_find_plain")
		g.call("_show", g.call("want"))
		for id: String in VIEWS:
			var v: Array = VIEWS[id]
			if id == "her":
				var p: Node3D = ranch.get("player")
				v = [p.global_position + Vector3(3.4, 1.7, 3.4), p.global_position + Vector3.UP * 0.8]
			cam.make_current()
			cam.look_at_from_position(v[0], v[1])
			for i in 45:
				await process_frame
			var img := root.get_texture().get_image()
			img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
			img.save_jpg(out.path_join("%02d_%s.jpg" % [n, id]), 0.9)
		print("GRP %d gone=%.2f fps=%d" % [n, g.get("shown"), Engine.get_frames_per_second()])
	# The going itself, from the town and from far.
	story.call("set_var", "gray_sent", 2)
	g.call("_show", g.call("want"))
	story.call("set_var", "gray_sent", 5)
	var a0: float = g.get("shown")
	var a1: float = g.call("want")
	for step in 7:
		g.call("_show", lerpf(a0, a1, step / 6.0))
		for id: String in ["town", "far"]:
			cam.look_at_from_position(VIEWS[id][0], VIEWS[id][1])
			for i in 8:
				await process_frame
			var img := root.get_texture().get_image()
			img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
			img.save_jpg(out.path_join("go_%s_%d.jpg" % [id, step]), 0.9)
	_who(ranch)
	print("GRP_DONE")
	quit()


## What is not drawn by a shader that knows the gray: shader or material kind, how many, two examples.
func _who(ranch: Node) -> void:
	var seen := {}
	for mi: GeometryInstance3D in ranch.find_children("*", "GeometryInstance3D", true, false):
		if not mi.is_visible_in_tree():
			continue
		var mats: Array[Material] = []
		if mi.material_override != null:
			mats.append(mi.material_override)
		elif mi is MeshInstance3D and (mi as MeshInstance3D).mesh != null:
			for i in (mi as MeshInstance3D).mesh.get_surface_count():
				mats.append((mi as MeshInstance3D).get_active_material(i))
		elif mi is MultiMeshInstance3D and (mi as MultiMeshInstance3D).multimesh != null and (mi as MultiMeshInstance3D).multimesh.mesh != null:
			var me: Mesh = (mi as MultiMeshInstance3D).multimesh.mesh
			for i in me.get_surface_count():
				mats.append(me.surface_get_material(i))
		for m in mats:
			var k := "none"
			if m is ShaderMaterial:
				var sh := (m as ShaderMaterial).shader
				if sh.code.contains("gray.gdshaderinc"):
					if (m as ShaderMaterial).get_shader_parameter(&"keeps_color") != true:
						continue
					k = "keeps_color"
				else:
					k = sh.resource_path.get_file() if sh.resource_path != "" else "inline:" + sh.code.left(60).replace("\n", " ")
			elif m != null:
				var sm := m as StandardMaterial3D
				if sm == null or sm.albedo_texture == null or sm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
					continue
				k = "picture:" + sm.resource_name + sm.albedo_texture.resource_path.get_file()
			if not seen.has(k):
				seen[k] = [0, []]
			seen[k][0] += 1
			if (seen[k][1] as Array).size() < 40:
				var where := str(ranch.get_path_to(mi)).right(70)
				(seen[k][1] as Array).append(where)
	for k: String in seen:
		var ex: Array = seen[k][1]
		var few: Array = []
		for i in range(0, ex.size(), maxi(1, ex.size() / 7)):
			few.append(ex[i])
		print("WHO %s x%d: %s" % [k, seen[k][0], " | ".join(few)])
