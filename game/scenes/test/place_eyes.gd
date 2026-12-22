extends SceneTree
## THE VALLEY AS A PLAYER SEES IT: stands her at each landmark and shoots through her own camera,
## four ways round. The art pass's list of ugly things comes from this (2026-12-22).
##   --out=/abs [--time=dawn|day|dusk|night|nightrain] [--at=name:x,z;name:x,z]      EYES_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Look := preload("res://scenes/test/look_world.gd")
const RnlLayout := preload("res://world/rnl_layout.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var o := {"out": "", "time": "day", "at": ""}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			o[a.substr(2).get_slice("=", 0)] = a.substr(a.find("=") + 1)
	DirAccess.make_dir_recursive_absolute(o.out)
	var ranch: Node = await Boot.boot(self)
	root.get_window().size = Vector2i(960, 540)
	var w: Object = ranch.get("_world")
	w.call("pin", Look.TIMES[o.time][0], Look.TIMES[o.time][1])
	ranch.get("sky_rig").call("apply_immediately", w)
	var lamps: Node = ranch.get_node_or_null(^"NightLights")
	if lamps != null:
		lamps.call("set_level", 0.0 if o.time == "day" else 0.6 if o.time in ["dusk", "dawn"] else 1.0)
	var places := {}
	if o.at != "":
		for c: String in str(o.at).split(";"):
			var v := c.get_slice(":", 1).split(",")
			places[c.get_slice(":", 0)] = Vector2(float(v[0]), float(v[1]))
	else:
		places["home"] = RnlLayout.home2(Vector2(4, 12))
		places["plaza"] = Vector2(0, 10)
		for r: StringName in RnlLayout.REGION_CENTRES:
			places[String(r)] = RnlLayout.REGION_CENTRES[r]
		places["strip"] = Vector2(28, 74)
	var player: Node3D = ranch.get("player")
	var pivot: Node3D = player.call("get_camera_pivot")
	for n: String in places:
		var p: Vector2 = places[n]
		var y := float((ranch.get("terrain") as Node).call("height_at", p.x, p.y))
		player.global_position = Vector3(p.x, RnlLayout.ground_y(player, Callable(), p.x, p.y) if y == 0.0 else y + 0.3, p.y)
		await Boot.frames(self, 45)
		for i in 4:
			pivot.rotation.y = PI * 0.5 * i
			await Boot.frames(self, 14)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [o.out, n, i], 0.9)
		print("EYES %s stood=%s" % [n, player.global_position])
	print("EYES_DONE")
	quit()
