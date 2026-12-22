extends SceneTree
## WHO MAKES THE WHITE HAZE? One pixel gone to infinity is smeared into a disc by the glow pass.
## Stands somewhere, watches one spot on screen, and hides the world branch by branch until the
## spot goes dark.   --at=x,z --turn=0..3 --spot=0.36,0.11 [--time=night]     GLOW <path> <lum>   GLOW_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Look := preload("res://scenes/test/look_world.gd")
var spot := Vector2(0.36, 0.11)


func _initialize() -> void:
	_run.call_deferred()


func _lum() -> float:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var s := 0.0
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			s += img.get_pixel(int(spot.x * img.get_width()) + dx * 5, int(spot.y * img.get_height()) + dy * 3).get_luminance()
	return s / 49.0


func _run() -> void:
	var o := {"at": "0,-2", "turn": "1", "time": "night", "spot": "0.36,0.11"}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			o[a.substr(2).get_slice("=", 0)] = a.substr(a.find("=") + 1)
	spot = Vector2(float(o.spot.get_slice(",", 0)), float(o.spot.get_slice(",", 1)))
	var ranch: Node = await Boot.boot(self)
	root.get_window().size = Vector2i(960, 540)
	var w: Object = ranch.get("_world")
	w.call("pin", Look.TIMES[o.time][0], Look.TIMES[o.time][1])
	ranch.get("sky_rig").call("apply_immediately", w)
	(ranch.get_node(^"NightLights")).call("set_level", 1.0)
	var player: Node3D = ranch.get("player")
	var x := float(str(o.at).get_slice(",", 0))
	var z := float(str(o.at).get_slice(",", 1))
	player.global_position = Vector3(x, float((ranch.get("terrain") as Node).call("height_at", x, z)) + 0.3, z)
	await Boot.frames(self, 45)
	(player.call("get_camera_pivot") as Node3D).rotation.y = PI * 0.5 * int(o.turn)
	await Boot.frames(self, 20)
	var base: float = await _lum()
	print("GLOW base %.3f" % base)
	paused = true
	var at: Node = ranch
	for depth in 8:
		var found: Node = null
		for c in at.get_children():
			if not (c is Node3D) or not (c as Node3D).visible:
				if not (c is Node) or c.get_child_count() == 0 or c is Node3D or c is CanvasItem:
					continue
			if c is Node3D:
				(c as Node3D).visible = false
				var l: float = await _lum()
				(c as Node3D).visible = true
				if absf(l - base) > 0.12:
					print("GLOW %s %.3f" % [c.get_path(), l])
					if l < base:
						found = c
						break
		if found == null:
			break
		at = found
	print("GLOW end %s" % at.get_path())
	if at is MeshInstance3D:
		var mi := at as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			print("GLOW mat %d %s %s" % [i, m, m.resource_name if m != null else ""])
	var f := FileAccess.open(str(o.get("out", "user://glow.txt")), FileAccess.WRITE)
	f.store_string("done")
	f.close()
	print("GLOW_DONE")
	quit()
