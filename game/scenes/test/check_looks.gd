extends SceneTree
## THE CHECKER'S ROUND (docs/playtest-2026-12-24.md): the statues, the pool with the tower, a grid of views over the whole valley
## from a pony's height, and the face and the whole of every pony that stands about on a few days.
##   -- --out=<abs dir> [--only=statues,pool,grid,ponies,critters] [--days=3,10]     CHECK_LOOKS_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const DecorScript := preload("res://systems/decor.gd")
var out := ""
var only: PackedStringArray = []
var days: PackedStringArray = ["3", "10"]
var ranch: Node3D
var cam: Camera3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7).split(",")
		elif a.begins_with("--days="):
			days = a.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _on(p: String) -> bool:
	return only.is_empty() or only.has(p)


func _snap(called: String, eye: Vector3, to: Vector3, fov := 50.0, wide := 640) -> void:
	cam.fov = fov
	cam.global_position = eye
	cam.look_at(to)
	cam.current = true
	await Boot.frames(self, 6)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(wide, wide * 9 / 16, Image.INTERPOLATE_LANCZOS)
	img.convert(Image.FORMAT_RGB8)
	img.save_jpg(out.path_join(called + ".jpg"), 0.88)


func _h(x: float, z: float) -> float:
	return float(ranch.get("rnl_world").call("height_at", x, z))


func _run() -> void:
	ranch = await Boot.boot(self) as Node3D
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	paused = false
	(ranch.get("_world") as Object).call("pin", 1, 0)
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 4000.0
	ranch.add_child(cam)
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	if _on("statues"):
		await _statues()
	if _on("pool"):
		await _snap("pool_a", Vector3(-22, 5, 14), Vector3(-30, 3, 3))
		await _snap("pool_b", Vector3(-37, 4, -6), Vector3(-29.7, 3.6, 3))
		await _snap("pool_c", Vector3(-24, 3.6, -4), Vector3(-30, 4.6, 0))
		await _snap("pool_hosp", Vector3(47, 6, -72), Vector3(47, 2.4, -60))
	if _on("grid"):
		(ranch.get("player") as Node3D).visible = false
		for ix in range(-4, 5):
			for iz in range(-4, 5):
				var x := ix * 29.0
				var z := iz * 29.0
				var y := _h(x, z) + 1.9
				var away := Vector3(x, 0, z).normalized() if ix != 0 or iz != 0 else Vector3.BACK
				await _snap("grid_%+04d_%+04d" % [x, z], Vector3(x, y, z), Vector3(x, y, z) + away * 10.0 + Vector3(0, -1.2, 0), 70.0, 480)
	if _on("ponies"):
		for d in days:
			await _ponies(int(d))
	print("CHECK_LOOKS_DONE")
	quit()


func _statues() -> void:
	var layer: Object = null
	for n in ranch.find_children("*", "Node3D", true, false):
		if n.get_script() != null and String((n.get_script() as Script).resource_path).ends_with("decor_layer.gd"):
			layer = n
	if layer == null:
		print("STATUES no decor layer")
		return
	for id: StringName in [&"rainbowdash", &"fluttershy", &"twilight", &"pinkiepie", &"applejack", &"rarity"]:
		var s := layer.call("_statue", id) as Node3D
		ranch.add_child(s)
		s.global_position = Vector3(5.2, _h(5.2, -6.6), -6.6)
		s.rotation.y = PI
		await Boot.frames(self, 12)
		var p := s.global_position
		var f := -s.global_basis.z
		var r := f.cross(Vector3.UP)
		await _snap("statue_%s_whole" % id, p + f * 4.6 + r * 2.0 + Vector3(0, 2.2, 0), p + Vector3(0, 1.6, 0))
		for sk: Skeleton3D in s.find_children("*", "Skeleton3D", true, false):
			var b := sk.find_bone("Head")
			if b < 0:
				b = sk.find_bone("DEF_Head")
			if b >= 0:
				var h := (sk.global_transform * sk.get_bone_global_pose(b)).origin
				await _snap("statue_%s_face" % id, h + f * 1.5 + r * 0.35 + Vector3(0, 0.25, 0), h + Vector3(0, 0.2, 0))
				await _snap("statue_%s_side" % id, h + f * 0.7 + r * 1.3 + Vector3(0, 0.25, 0), h + Vector3(0, 0.2, 0))
				break
		s.queue_free()
		await process_frame


## Everypony with a skeleton that is drawn, on day `d` at noon: her face, and the whole of her down to the grass.
func _ponies(d: int) -> void:
	var w: Object = ranch.get("_world")
	w.call("set_elapsed", 1200.0 * (d - 1) + 300.0)
	await Boot.frames(self, 60)
	ranch.call("_place_canon_ponies")
	await Boot.frames(self, 120)
	Cinematic.shared(self).skip()
	var k := 0
	for sk: Skeleton3D in ranch.find_children("*", "Skeleton3D", true, false):
		if not is_instance_valid(sk) or not sk.is_visible_in_tree():
			continue
		var b := sk.find_bone("Head")
		if b < 0:
			b = sk.find_bone("DEF_Head")
		if b < 0:
			continue
		var h := (sk.global_transform * sk.get_bone_global_pose(b)).origin
		if absf(h.x) > 135.0 or absf(h.z) > 135.0 or h.y < -20.0 or h.y > 60.0:
			continue
		var f := sk.global_basis.z.normalized()
		f.y = 0.0
		# (Which way she faces: the head lies in front of the hips.)
		var hip := sk.find_bone("Pelvis")
		if hip < 0:
			hip = sk.find_bone("DEF_Hip")
		if hip >= 0:
			f = h - (sk.global_transform * sk.get_bone_global_pose(hip)).origin
			f.y = 0.0
		f = f.normalized()
		var r := f.cross(Vector3.UP)
		var feet := Vector3(h.x, _h(h.x, h.z), h.z)
		var who := sk as Node
		while who.get_parent() != null and who.get_parent() != ranch and who.get_parent().get_script() == null:
			who = who.get_parent()
		print("PONY d%d %03d %s at %.1f,%.1f,%.1f ground %.2f" % [d, k, ranch.get_path_to(sk), h.x, h.y, h.z, feet.y])
		await _snap("p%02d_%03d" % [d, k], h + f * 2.3 + r * 1.5 + Vector3(0, 0.35, 0), h - f * 0.3 + Vector3(0, -0.45, 0), 45.0, 480)
		k += 1
