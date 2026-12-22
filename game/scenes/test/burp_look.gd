extends SceneTree
## SPIKE'S FACES AND CLIPS, close (before world/hoard.gd plans a shot on them), and the lawn round him.
##   -- --out=<abs dir>      LOOK_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const FACES := [{}, {"jaw_open": 1.0}, {"mouth_full": 1.0}, {"mouth_full": 1.0, "l_wide": 1.0, "r_wide": 1.0}, {"grin": 1.0, "l_happy": 1.0, "r_happy": 1.0}, {"big_grin": 1.0},
	{"mouth_O": 1.0, "l_wide": 1.0, "r_wide": 1.0}, {"l_sad": 1.0, "r_sad": 1.0, "l_frown": 1.0, "r_frown": 1.0}, {"l_smirk": 1.0}, {"eye_closer_left": 1.0, "eye_closer_right": 1.0}, {"mouth_pucker": 1.0}, {"lip_bite": 1.0, "l_wide": 1.0, "r_wide": 1.0}]
const CLIPS := [["sit", 1.0], ["sleep", 1.0], ["cower", 0.3], ["fire", 0.7], ["fire", 1.3], ["fire", 2.0], ["cheer", 0.7], ["point", 0.9], ["talk", 1.0], ["shrug", 0.8], ["lie", 1.0], ["eat", 1.2]]


func _initialize() -> void:
	_run.call_deferred()


func _snap(path: String) -> Image:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if path != "":
		img.resize(960, 540)
		img.save_jpg(path, 0.9)
	return img


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	ranch.get("_world").call("set_elapsed", 1530.0)
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	var player: Node3D = ranch.get("player")
	player.visible = false
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	cam.fov = 50.0
	var s: Node3D = ranch.get("spike")
	s.set("staged", true)
	s.rotation.y = PI * 0.25
	var c := s.global_position
	var n := 0
	for e: Array in [[Vector3(12, 3, 11), Vector3(-6, 5, -4)], [Vector3(10, 2.2, 14), Vector3(-4, 3, 0)], [Vector3(0, 2, 22), Vector3(-3, 4, 0)], [Vector3(-12, 3, 12), Vector3(0, 1, 0)], [Vector3(-4, 1.6, 6), Vector3(1, 1, 0)], [Vector3(6, 2, 4), Vector3(-10, 9, -8)]]:
		player.global_position = c + e[0]
		cam.global_position = c + e[0]
		cam.look_at(c + e[1])
		for i in 20:
			await process_frame
		await _snap(out.path_join("p%d.jpg" % n))
		n += 1
	player.global_position = c + Vector3(0, 0, 8)
	var ap: AnimationPlayer = s.call("animation_player")
	var body := s.find_child("spike_body", true, false) as MeshInstance3D
	var f := s.global_basis.z
	var r := s.global_basis.x
	var sheet := Image.create(1600, 1200, false, Image.FORMAT_RGB8)
	cam.fov = 28.0
	cam.global_position = c + f * 2.4 + r * 0.8 + Vector3(0, 1.0, 0)
	cam.look_at(c + Vector3(0, 0.95, 0))
	ap.pause()
	var k := 0
	for face: Dictionary in FACES:
		for i in body.get_blend_shape_count():
			body.set_blend_shape_value(i, 0.0)
		for key: String in face:
			body.set_blend_shape_value(body.find_blend_shape_by_name(key), face[key])
		var img: Image = await _snap("")
		img.convert(Image.FORMAT_RGB8)
		img.resize(400, 225)
		sheet.blit_rect(img, Rect2i(0, 0, 400, 225), Vector2i(k % 4 * 400, k / 4 * 200))
		k += 1
	for i in body.get_blend_shape_count():
		body.set_blend_shape_value(i, 0.0)
	cam.fov = 40.0
	cam.global_position = c + f * 2.8 + r * 1.6 + Vector3(0, 1.0, 0)
	cam.look_at(c + Vector3(0, 0.65, 0))
	for e: Array in CLIPS:
		ap.play(e[0], 0.0)
		ap.seek(e[1], true)
		ap.pause()
		var img: Image = await _snap("")
		img.convert(Image.FORMAT_RGB8)
		img.resize(400, 225)
		sheet.blit_rect(img, Rect2i(0, 0, 400, 200), Vector2i(k % 4 * 400, k / 4 * 200))
		k += 1
	sheet.save_jpg(out.path_join("faces.jpg"), 0.9)
	var sk := s.find_child("Skeleton3D", true, false) as Skeleton3D
	for b in ["Head", "Spine2", "Pelvis", "ValveBiped.Bip01_R_Hand"]:
		print("BONE ", b, " ", s.to_local(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b)).origin))
	print("LOOK_DONE")
	quit()
