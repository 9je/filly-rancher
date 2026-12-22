extends SceneTree
## THE FIRST MINUTES ON A NEW PC (playtest 2026-12-21 N4/N5/N12: "laggy as shit", then "all of
## a sudden frames are normal 5 mins in"). Run with no shader caches (a fresh XDG_DATA_HOME and
## MESA_SHADER_CACHE_DISABLE=true, taskset to a few cores): once a second prints fps, the worst
## frame and how many render pipelines were compiled, by kind, while the player walks the valley.
##   COLD s=<sec> fps worst mesh surface draw spec gpu    --secs=40 (default)
const Boot := preload("res://scenes/test/ps_boot.gd")
const KINDS := [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
	Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]


func _initialize() -> void:
	_run.call_deferred()


func _counts() -> Array:
	return KINDS.map(func(k: int) -> int: return int(Performance.get_monitor(k)))


func _run() -> void:
	var secs := 40
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--secs="):
			secs = int(a.trim_prefix("--secs="))
	var t0 := Time.get_ticks_msec()
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	print("COLD boot_ms=%d compiled=%s" % [Time.get_ticks_msec() - t0, _counts()])
	Engine.max_fps = 0
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var player: Node3D = ranch.get("player")
	var home := player.global_position
	var last := _counts()
	var seen := {}
	var added: Array[String] = []
	var view := {}
	node_added.connect(func(n: Node) -> void: added.append("%s:%s" % [n.name, n.get_class()]))
	_new_looks(seen)
	for s in secs:
		# A slow lap: out to a new place every five seconds, looking a new way each second.
		if s % 5 == 0 and s > 0:
			var a := s * 0.7
			player.global_position = home + Vector3(cos(a) * s * 1.6, 6.0, sin(a) * s * 1.6)
		player.rotation.y = s * 0.9
		var from := Time.get_ticks_usec()
		var frames := 0
		var worst := 0.0
		var gpu := 0.0
		while Time.get_ticks_usec() - from < 1000000:
			var f := Time.get_ticks_usec()
			await process_frame
			var ms := (Time.get_ticks_usec() - f) / 1000.0
			worst = maxf(worst, ms)
			if ms > 45.0:
				print("COLD_SPIKE s=%d %.0f ms pipes=%s added=%s" % [s, ms, _counts(), " ".join(added.slice(-12))])
				var vis := _in_view()
				print("COLD_VIEW new: ", " ".join(vis.keys().filter(func(k: String) -> bool: return not view.has(k) and not "pen_small" in k and not "PlotMarks" in k).slice(0, 60)))
				view = vis
			elif s < 5:
				view = _in_view()
			added.clear()
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			frames += 1
		var now := _counts()
		var d := range(4).map(func(i: int) -> int: return now[i] - last[i])
		last = now
		print("COLD s=%d fps=%d worst=%.0f mesh=%d surface=%d draw=%d spec=%d gpu=%.1f" % [
			s, frames, worst, d[0], d[1], d[2], d[3], gpu / maxf(frames, 1.0)])
		var fresh := _new_looks(seen)
		if d[1] + d[2] > 0:
			print("COLD_NEW s=%d at=%s %s" % [s, player.global_position.round(), " | ".join(fresh.slice(0, 14))])
	print("COLD_DONE total=%s" % [last])
	quit(0)


## What is in the tree now that was not before: lights casting shadows, viewports, materials.
func _new_looks(seen: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for n in root.find_children("*", "", true, false):
		var tag := ""
		if n is Light3D:
			var l := n as Light3D
			tag = "%s shadow=%s vis=%s" % [l.get_class(), l.shadow_enabled, l.is_visible_in_tree()]
		elif n is SubViewport:
			var v := n as SubViewport
			tag = "SubViewport msaa=%d transp=%s mode=%d %s" % [v.msaa_3d, v.transparent_bg, v.render_target_update_mode, v.get_parent().name]
		elif n is ReflectionProbe or n is Decal or n is FogVolume or n is GPUParticles3D or n is CPUParticles3D:
			tag = "%s vis=%s" % [n.get_class(), (n as Node3D).is_visible_in_tree()]
		elif n is GeometryInstance3D and (n as Node3D).is_visible_in_tree():
			for m in _mats(n):
				var sh := ""
				if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
					sh = (m as ShaderMaterial).shader.resource_path + "#%d" % (m as ShaderMaterial).shader.get_instance_id()
				elif m is StandardMaterial3D:
					var b := m as StandardMaterial3D
					sh = "std t%d c%d s%d e%s tex%s bb%d" % [b.transparency, b.cull_mode, b.shading_mode, b.emission_enabled, b.albedo_texture != null, b.billboard_mode]
				if sh != "" and not seen.has(sh):
					seen[sh] = true
					out.append("%s <- %s" % [sh, str(root.get_path_to(n)).right(70)])
			continue
		if tag != "" and not seen.has(tag):
			seen[tag] = true
			out.append(tag + " <- " + str(root.get_path_to(n)).right(60))
	return out


func _mats(n: Node) -> Array:
	var gi := n as GeometryInstance3D
	var out := [gi.material_override, gi.material_overlay]
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		for i in (n as MeshInstance3D).mesh.get_surface_count():
			out.append((n as MeshInstance3D).get_active_material(i))
	return out.filter(func(m: Variant) -> bool: return m != null)


## Every drawable in the camera's view right now, by path (what a spike may have just met).
func _in_view() -> Dictionary:
	var cam := root.get_camera_3d()
	var planes := cam.get_frustum()
	var out := {}
	for n in root.find_children("*", "VisualInstance3D", true, false):
		var v := n as VisualInstance3D
		if not v.is_visible_in_tree():
			continue
		var box := v.global_transform * v.get_aabb()
		var inside := true
		for pl: Plane in planes:
			if pl.distance_to(box.get_support(-pl.normal)) > 0.0:
				inside = false
				break
		if inside:
			out[str(root.get_path_to(v)).right(64) + ":" + v.get_class()] = true
	return out
