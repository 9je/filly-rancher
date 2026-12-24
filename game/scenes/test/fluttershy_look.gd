extends "res://scenes/test/cine_ingame.gd"
## FLUTTERSHY'S CATCH, both halves, in the real valley: her scene, then her game played by its own bot.
##   gpu_run.sh fs_look <out>/done.txt --fixed-fps 30 -s res://scenes/test/fluttershy_look.gd -- \
##       --out=<abs> [--every=6] [--part=scene|game|both] [--wide=960] [--wrong=S]
## Writes <out>/scene/f*.jpg and <out>/game/f*.jpg. --wrong: the bot plays badly for S seconds first.
## Prints CIN_SHOT per shot, LOOK_WON or LOOK_TIMEOUT, then CINE_DONE.

var part := "both"
var wide := 960
var wrong := 0.0
## --geo (works headless): twice a second, where her face and you are in the picture (0..1), how far her
## lowest bone is over the ground.
var geo := false
var _yaw := 0.0
var _held := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = a.substr(7)
		elif a.begins_with("--wide="):
			wide = int(a.substr(7))
		elif a == "--geo":
			geo = true
		elif a.begins_with("--wrong="):
			wrong = float(a.substr(8))
	super()


func _grab() -> void:
	if geo and saving != "" and Engine.get_process_frames() % 15 == 0:
		_say_geo()
	if saving == "" or not frames or Engine.get_process_frames() % every != 0 or DisplayServer.get_name() == "headless":
		return
	var img := root.get_viewport().get_texture().get_image()
	img.resize(wide, wide * 9 / 16)
	img.save_jpg(saving.path_join("f%05d.jpg" % Engine.get_process_frames()), 0.9)


func _run() -> void:
	await _boot()
	var cin := Cinematic.shared(self)
	for i in 600:
		await process_frame
		if cin.playing:
			break
	await _wait(0.6)
	cin.skip()
	for i in 900:
		await process_frame
		if cin.playing or bool(ranch.get("_derpy_opening_on")):
			cin.skip()
		elif i > 200:
			break
	var story := _story()
	for f: String in ["has_scoop", "wood_found", CanonSpots.flag(CanonSpots.DERPY)]:
		story.call("set_flag", f)
	ranch.call("_place_canon_ponies")
	for i in 60:
		await process_frame
	for id: StringName in CanonSpots.ids():
		var other := _pony(id)
		if other != null and id != &"fluttershy":
			other.remove_meta(&"canon_id")
	var her := _pony(&"fluttershy")
	if her == null:
		print("CINE_MISSING fluttershy")
		return
	var canon: Node = (ranch.get("hunt") as Node).get("canon")
	var from := her.global_position + CanonSpots.you_dir(&"fluttershy") * 8.0
	from.y = float((ranch.get("terrain") as Object).call("height_at", from.x, from.z)) + 0.3
	player.global_position = from
	_aim(her.global_position)
	Cinematic.log_shots = true
	if part != "game":
		saving = out.path_join("scene")
		DirAccess.make_dir_recursive_absolute(saving)
	RealInputScript.press(&"move_forward")
	var t := 0.0
	while not bool(canon.get("busy")) and t < 12.0:
		await process_frame
		t += 1.0 / 30.0
	RealInputScript.release(&"move_forward")
	if not bool(canon.get("busy")):
		print("CINE_NO_TRIGGER fluttershy")
		return
	var t0 := Engine.get_process_frames()
	if part == "game":
		await _wait(1.0)
		cin.skip()
	while bool(canon.get("busy")):
		await process_frame
	print("CINE_SCENE fluttershy %.1f s" % ((Engine.get_process_frames() - t0) / 30.0))
	saving = ""
	if part != "scene":
		saving = out.path_join("game")
		DirAccess.make_dir_recursive_absolute(saving)
		await _play_it()
	_finish()


func _find_game() -> Node:
	for n in root.find_children("*", "Node3D", true, false):
		var s := n.get_script() as Script
		if s != null and s.resource_path.ends_with("char_games/fluttershy.gd"):
			return n
	return null


func _play_it() -> void:
	var g: Node = null
	for i in 300:
		await process_frame
		g = _find_game()
		if g != null:
			break
	if g == null:
		print("LOOK_MISSING no game")
		return
	var t := 0.0
	var was := ""
	while is_instance_valid(g) and t < 90.0:
		await process_frame
		if not is_instance_valid(g):
			break
		t += 1.0 / 30.0
		var now := "%s got=%s misses=%s" % [g.get("phase"), g.get("got"), g.get("misses")]
		if now != was:
			was = now
			print("LOOK %.1f s f%d %s" % [t, Engine.get_process_frames(), now])
		if bool(g.get("won")):
			_steer(Vector3.ZERO)
			print("LOOK_WON %.1f s misses=%s" % [t, g.get("misses")])
			await _wait(3.5)
			return
		var b: Dictionary = g.call("bot", t > wrong)
		var to: Vector3 = b.get("to", Vector3.INF)
		var d := (to - player.global_position) * Vector3(1, 0, 1) if to != Vector3.INF else Vector3.ZERO
		if d.length() > 0.3:
			if g.get("phase") == &"play":
				_yaw = lerp_angle(_yaw, atan2(-d.x, -d.z), 0.12)
				_rig().call("reset_look", _yaw)
			_steer(d.normalized())
		else:
			_steer(Vector3.ZERO)
	_steer(Vector3.ZERO)
	if t >= 90.0:
		print("LOOK_TIMEOUT")


## Real keys: the ones nearest the way we want, as the camera sees it.
func _steer(d: Vector3) -> void:
	var want := {}
	var cam := root.get_viewport().get_camera_3d()
	if d != Vector3.ZERO and cam != null:
		var f := (-cam.global_transform.basis.z * Vector3(1, 0, 1)).normalized()
		var r := f.cross(Vector3.UP)
		if d.dot(f) > 0.38:
			want[&"move_forward"] = true
		elif d.dot(f) < -0.38:
			want[&"move_back"] = true
		if d.dot(r) > 0.38:
			want[&"move_right"] = true
		elif d.dot(r) < -0.38:
			want[&"move_left"] = true
	for k: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right"]:
		if want.has(k) and not _held.has(k):
			RealInputScript.press(k)
			_held[k] = true
		elif not want.has(k) and _held.has(k):
			RealInputScript.release(k)
			_held.erase(k)


func _say_geo() -> void:
	var cam := root.get_viewport().get_camera_3d()
	var her: StageActor = null
	for n in ranch.get_children():
		if n is StageActor:
			her = n
	if cam == null or her == null or not is_instance_valid(player):
		return
	for n in ranch.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g is MultiMeshInstance3D and g.multimesh != null and g.multimesh.mesh != null and g.is_visible_in_tree():
			for i in g.multimesh.instance_count:
				var box: AABB = (g.global_transform * g.multimesh.get_instance_transform(i)) * g.multimesh.mesh.get_aabb()
				if box.get_longest_axis_size() > 1.0 and box.get_longest_axis_size() < 30.0 and box.grow(1.2).has_point(cam.global_position):
					print("NEAR_LENS %s#%d %s" % [g.get_path(), i, box])
		elif not g is MultiMeshInstance3D and g.is_visible_in_tree() and not player.is_ancestor_of(g):
			var box: AABB = g.global_transform * g.get_aabb()
			if box.get_longest_axis_size() < 30.0 and box.get_longest_axis_size() > 1.0 and box.grow(1.2).has_point(cam.global_position):
				print("NEAR_LENS %s %s" % [g.get_path(), box])
	var size := Vector2(root.get_viewport().get_visible_rect().size)
	var see := func(p: Vector3) -> String:
		if cam.is_position_behind(p):
			return "behind"
		return str((cam.unproject_position(p) / size).snapped(Vector2.ONE * 0.01))
	var sk := her.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var low := INF
	var bone := ""
	for i in sk.get_bone_count():
		var p := (sk.global_transform * sk.get_bone_global_pose(i)).origin
		var up := p.y - float((ranch.get("terrain") as Object).call("height_at", p.x, p.z))
		if up < low and String(sk.get_bone_name(i)).begins_with("DEF_"):
			low = up
			bone = sk.get_bone_name(i)
	print("GEO f%d face %s at %.1f m, eye %.2f up, you %s at %.1f m, low %.2f %s, lens %.2f up" % [Engine.get_process_frames(), see.call(her.face_point()),
		cam.global_position.distance_to(her.face_point()), her.face_point().y - her.global_position.y, see.call(player.global_position + Vector3(0, 1.3, 0)), cam.global_position.distance_to(player.global_position + Vector3(0, 1.3, 0)), low, bone,
		cam.global_position.y - float((ranch.get("terrain") as Object).call("height_at", cam.global_position.x, cam.global_position.z))])
