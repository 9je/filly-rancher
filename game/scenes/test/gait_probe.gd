extends SceneTree
## HOW THEY MOVE, IN NUMBERS (2026-12-24, "make sure the walking and running animation stays show style accurate").
## Drives the real player with the real keys through every gait, a turn, a stop and a hill, lets wild ponies and
## townsponies go their own way, and writes where every joint was on every drawn frame, after her hooves were planted.
## tools/gait_report.py reads that: hoof slide, strides a second, bob, pitch, pops, and a strip of stick figures.
##   XDG_DATA_HOME=<scratch> tools/bin/godot --headless --audio-driver Dummy --fixed-fps 60 --path game \
##     -s res://scenes/test/gait_probe.gd -- --out=/abs/file.json [--only=player,wild,town]
## With a screen, `--film=/abs/dir` also films it from the side, 30 pictures a second, over a squared floor (a hoof that
## slides is seen against the squares).
const PlayerScene := "res://actors/player/player.tscn"
const PonyScene := "res://actors/pony/pony.tscn"
const Shot := preload("res://scenes/test/shot_image.gd")
const SLOPE := 0.26
const LEGS := [
	[["LeftShoulder", "DEF_FrontUpperLeg.L"], ["LeftForearm", "DEF_LowerFrontLeg.L"], ["LeftHand", "DEF_FrontHoof.L"], ["LeftBall"]],
	[["RightShoulder", "DEF_FrontUpperLeg.R"], ["RightForearm", "DEF_LowerFrontLeg.R"], ["RightHand", "DEF_FrontHoof.R"], ["RightBall"]],
	[["LeftLeg1", "DEF_RearUpperLeg.L"], ["LeftLeg2", "DEF_RearLowerLeg.L"], ["LeftFoot", "DEF_RearHoof.L"], []],
	[["RightLeg1", "DEF_RearUpperLeg.R"], ["RightLeg2", "DEF_RearLowerLeg.R"], ["RightFoot", "DEF_RearHoof.R"], []],
]
const LINE := [["Pelvis", "DEF_Hip"], ["Chest2", "DEF_Chest2"], ["Neck", "DEF_Neck1"], ["Head", "DEF_Head"]]

var out := ""
var only: PackedStringArray = ["player", "wild", "town"]
var world: Node3D
var tracks := {}
var film := ""
var _shots := 0
var _view: SubViewport
var _eye: Camera3D
var _side := Vector3.RIGHT
var _note: Label


static func ground(x: float, z: float) -> float:
	return maxf(0.0, -z * SLOPE) if x > 60.0 else 0.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--film="):
			film = a.substr(7)
		if a.begins_with("--only="):
			only = a.substr(7).split(",")
	_run.call_deferred()


func _floor() -> void:
	var flat := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(800, 2, 800)
	c.shape = b
	c.position = Vector3(-340, -1, 0)
	flat.add_child(c)
	world.add_child(flat)
	var hill := StaticBody3D.new()
	var hc := CollisionShape3D.new()
	var hb := BoxShape3D.new()
	hb.size = Vector3(80, 2, 300)
	hc.shape = hb
	hill.add_child(hc)
	world.add_child(hill)
	hill.rotation.x = atan(SLOPE)
	hill.position = Vector3(105, 0, 0) - hill.basis.y * 1.0
	HoofPlanter.default_ground = ground
	if film == "":
		return
	DirAccess.make_dir_recursive_absolute(film)
	for spec: Array in [[flat, c], [hill, hc]]:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = ((spec[1] as CollisionShape3D).shape as BoxShape3D).size
		m.mesh = box
		var sh := Shader.new()
		sh.code = "shader_type spatial; varying vec3 w; void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; } void fragment() { float s = mod(floor(w.x * 2.0 + 0.001) + floor(w.z * 2.0 + 0.001), 2.0); ALBEDO = mix(vec3(0.33, 0.55, 0.28), vec3(0.42, 0.66, 0.35), s); ROUGHNESS = 1.0; }"
		var mat := ShaderMaterial.new()
		mat.shader = sh
		m.material_override = mat
		(spec[1] as Node3D).add_child(m)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.7, 0.84, 0.95)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.5
	world.add_child(env)
	# Its own view: her keys go by the screen's camera, which must stay behind her.
	_view = SubViewport.new()
	_view.size = Vector2i(1280, 720)
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	_eye = Camera3D.new()
	_eye.fov = 32.0
	_view.add_child(_eye)
	_eye.current = true
	_note = Label.new()
	_note.position = Vector2(24, 16)
	_note.add_theme_font_size_override(&"font_size", 30)
	_note.add_theme_color_override(&"font_color", Color.BLACK)
	_view.add_child(_note)


func _run() -> void:
	world = Node3D.new()
	root.add_child(world)
	_floor()
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.position = Vector3(0, 4, 12)
	cam.current = true
	for i in 3:
		await physics_frame
	if "player" in only:
		await _player()
	if "wild" in only:
		await _wild()
	if "town" in only:
		await _town()
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(tracks))
	f.close()
	if film != "":
		print("GAIT_FILM ", _shots)
	print("GAIT_PROBE_OK ", out)
	quit()


# --- recording ----------------------------------------------------------------------------------------------------

func watch(key: String, on: Node3D, anim: AnimationPlayer) -> Dictionary:
	var sk: Skeleton3D = on.find_children("*", "Skeleton3D", true, false)[0]
	var rec := {"key": key, "sk": sk, "anim": anim, "on": on, "phase": "", "frames": [], "legs": [], "line": [], "pick": [], "t": 0.0}
	for leg: Array in LEGS:
		var ids := []
		for names: Array in leg:
			var b := -1
			for n: String in names:
				b = maxi(b, sk.find_bone(n))
			ids.append(b)
		if ids[3] < 0:
			ids[3] = ids[2]
		var rest := sk.get_bone_global_rest(ids[3])
		# (Mane Allgood stands lower in her own space.)
		ids.append(rest.affine_inverse() * Vector3(rest.origin.x, -0.245 if rest.origin.y < 0.05 else 0.0, rest.origin.z))
		rec.legs.append(ids)
	for names: Array in LINE:
		rec.line.append(maxi(sk.find_bone(names[0]), sk.find_bone(names[1])))
	for leg: Array in rec.legs:
		rec.pick.append_array(leg.slice(0, 3))
	rec.pick.append(sk.find_bone("CON_Belly"))
	rec.pick.append(rec.line[3])
	var tail := []
	for b in sk.get_bone_count():
		var n := sk.get_bone_name(b).to_lower()
		if n.contains("tail") and not n.contains("con_") and not n.contains("fk_") and tail.size() < 5:
			tail.append(b)
	rec["tail"] = tail
	sk.skeleton_updated.connect(_sample.bind(rec))
	tracks[key] = []
	return rec


static func _p(v: Vector3) -> Array:
	return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)]


func _sample(rec: Dictionary) -> void:
	if rec.phase == "":
		return
	var sk: Skeleton3D = rec.sk
	var xf := sk.global_transform
	var legs := []
	for leg: Array in rec.legs:
		var pts := []
		for k in 3:
			pts.append(_p(xf * sk.get_bone_global_pose(leg[k]).origin))
		pts.append(_p(xf * (sk.get_bone_global_pose(leg[3]) * (leg[4] as Vector3))))
		legs.append(pts)
	var line := []
	for b: int in rec.line:
		line.append(_p(xf * sk.get_bone_global_pose(b).origin))
	var head := xf * sk.get_bone_global_pose(rec.line[3])
	var hr := sk.get_bone_global_rest(rec.line[3])
	line.append(_p(head * (hr.affine_inverse() * (hr.origin + Vector3(0, 0.12, 0.5)))))
	var tail := []
	for b: int in rec.tail:
		tail.append(_p(xf * sk.get_bone_global_pose(b).origin))
	var q := []
	for b: int in rec.pick:
		var r := sk.get_bone_pose_rotation(b)
		q.append([snappedf(r.x, 0.00001), snappedf(r.y, 0.00001), snappedf(r.z, 0.00001), snappedf(r.w, 0.00001)])
	var fwd := xf.basis.z.normalized()
	var belly := xf.basis.orthonormalized() * (sk.get_bone_global_pose(rec.line[0]).basis * sk.get_bone_global_rest(rec.line[0]).basis.inverse()) * Vector3(0, 0, 1)
	var skull := xf.basis.orthonormalized() * (sk.get_bone_global_pose(rec.line[3]).basis * hr.basis.inverse()) * Vector3(0, 0, 1)
	var anim: AnimationPlayer = rec.anim
	(tracks[rec.key] as Array).append({
		"f": Engine.get_process_frames(), "ph": rec.phase, "clip": String(anim.current_animation),
		"pos": anim.current_animation_position if anim.current_animation != &"" else -1.0, "scale": anim.speed_scale,
		"at": _p(xf.origin), "fwd": _p(fwd), "size": xf.basis.get_scale().y, "legs": legs, "line": line, "tail": tail, "q": q,
		"gy": ground(xf.origin.x, xf.origin.z),
		"pitch": rad_to_deg(asin(clampf(belly.normalized().y, -1, 1))), "head": rad_to_deg(asin(clampf(skull.normalized().y, -1, 1)))})


func _for(rec: Dictionary, phase: String, frames: int) -> void:
	rec.phase = phase
	for i in frames:
		if film != "":
			_aim_eye(rec)
		await process_frame
		if film != "" and phase != "" and Engine.get_process_frames() % 2 == 0:
			await Shot.drawn()
			Shot.of(_view).save_jpg(film.path_join("%05d.jpg" % _shots), 0.88)
			_shots += 1


## Beside her, going along with her.
func _aim_eye(rec: Dictionary) -> void:
	var on: Node3D = rec.on
	var fwd := on.global_basis.z.normalized()
	var side := Vector3(-fwd.z, 0, fwd.x).normalized()
	if side.dot(_side) < 0.0:
		side = -side
	_side = _side.slerp(side, 0.06).normalized() if _side.angle_to(side) > 0.01 else side
	var at := on.global_position + Vector3(0, 0.62, 0)
	_eye.global_position = at + _side * 5.6 + Vector3(0, 0.5, 0)
	_eye.look_at(at)
	var anim: AnimationPlayer = rec.anim
	_note.text = "%s  %s  (%s x%.2f)" % [rec.key, rec.phase, anim.current_animation, anim.speed_scale]


# --- the player ---------------------------------------------------------------------------------------------------

func _player() -> void:
	var p: CharacterBody3D = (load(PlayerScene) as PackedScene).instantiate()
	world.add_child(p)
	p.global_position = Vector3(0, 0.05, 0)
	for i in 20:
		await process_frame
	var rec := watch("player", p.get(&"visuals"), p.call(&"get_animation_player"))
	await _for(rec, "stand", 40)
	Input.action_press(&"sneak")
	Input.action_press(&"move_forward")
	await _for(rec, "sneak", 180)
	Input.action_release(&"move_forward")
	Input.action_release(&"sneak")
	await _for(rec, "stop_sneak", 40)
	Input.action_press(&"move_forward")
	await _for(rec, "go", 20)
	await _for(rec, "sprint", 160)
	print("GAIT player sprinting %s at %.2f" % [p.call(&"is_sprinting"), p.call(&"get_ground_speed")])
	Input.action_release(&"move_forward")
	await _for(rec, "stop_sprint", 50)
	Input.action_press(&"sprint")
	await process_frame
	await process_frame
	Input.action_release(&"sprint")
	Input.action_press(&"move_forward")
	await _for(rec, "go_run", 20)
	await _for(rec, "run", 160)
	print("GAIT player plain %s at %.2f" % [p.call(&"is_sprinting"), p.call(&"get_ground_speed")])
	Input.action_release(&"move_forward")
	await _for(rec, "stop_run", 50)
	# A stick half way: the speeds between the keys.
	for part: Array in [["stick_35", 0.35], ["stick_50", 0.5], ["stick_70", 0.7]]:
		Input.action_press(&"move_forward", part[1])
		await _for(rec, "", 20)
		await _for(rec, part[0], 120)
		print("GAIT player %s at %.2f" % [part[0], p.call(&"get_ground_speed")])
	Input.action_release(&"move_forward")
	Input.action_press(&"sprint")
	await _for(rec, "", 2)
	Input.action_release(&"sprint")
	Input.action_press(&"move_forward")
	await _for(rec, "", 60)
	Input.action_release(&"move_forward")
	Input.action_press(&"move_left")
	await _for(rec, "turn", 40)
	Input.action_release(&"move_left")
	Input.action_press(&"move_right")
	await _for(rec, "about", 40)
	Input.action_release(&"move_right")
	# Taps: on and off the key.
	await _for(rec, "", 40)
	for i in 5:
		Input.action_press(&"move_forward")
		await _for(rec, "taps", 7)
		Input.action_release(&"move_forward")
		await _for(rec, "taps", 9)
	p.global_position = Vector3(100, ground(100, -5) + 0.05, -5)
	p.velocity = Vector3.ZERO
	await _for(rec, "", 30)
	await _for(rec, "stand_hill", 30)
	Input.action_press(&"move_forward")
	await _for(rec, "", 30)
	await _for(rec, "uphill", 120)
	Input.action_release(&"move_forward")
	Input.action_press(&"move_back")
	await _for(rec, "", 30)
	await _for(rec, "downhill", 90)
	Input.action_release(&"move_back")
	rec.phase = ""
	p.queue_free()
	await process_frame
	await process_frame


# --- wild ponies, on their own ------------------------------------------------------------------------------------

func _wild() -> void:
	var reg := PonyRegistry.new()
	reg.load_all("res://data/ponies")
	var at := Vector3(-40, 0.05, 0)
	var recs := []
	for id: StringName in [&"lyra", &"fluttershy", &"rainbowdash", &"pinkiepie", &"scootaloo", &"mane_allgood"]:
		var p: CharacterBody3D = (load(PonyScene) as PackedScene).instantiate()
		p.set(&"roam_radius", 14.0)
		p.position = at
		at.x -= 34.0
		p.call(&"setup", reg.by_id(id))
		world.add_child(p)
		for i in 4:
			await process_frame
		# The camera beside her: far ones are animated on fewer ticks.
		var cam := root.get_viewport().get_camera_3d()
		cam.global_position = p.global_position + Vector3(0, 3, 10)
		cam.look_at(p.global_position)
		var rec := watch("wild_%s" % id, p.get(&"visuals"), p.get(&"_anim"))
		p.set(&"_state_timer", 6.0)
		p.set(&"_wander_target", p.global_position + Vector3(9, 0, 2))
		p.set(&"state", 1)
		await _for(rec, "wander", 240)
		p.set(&"_bolt_origin", p.global_position + Vector3(0, 0, 3))
		p.set(&"_bolt_left", 3.0)
		p.set(&"state", 3)
		await _for(rec, "flee_start", 25)
		await _for(rec, "flee", 80)
		rec.phase = ""
		recs.append(p)
	for p: Node in recs:
		p.queue_free()
	await process_frame


# --- townsponies --------------------------------------------------------------------------------------------------

func _town() -> void:
	var at := Vector3(-40, 0.05, 60)
	for id: String in ["mayor", "tumble"]:
		var n: CharacterBody3D = (load("res://actors/npc/npc.gd") as GDScript).new()
		n.position = at
		world.add_child(n)
		n.call(&"setup", load("res://data/characters/%s.tres" % id))
		for i in 4:
			await process_frame
		var cam := root.get_viewport().get_camera_3d()
		cam.global_position = n.global_position + Vector3(0, 3, 10)
		var rec := watch("town_%s" % id, n.get(&"_visuals"), n.get(&"_anim"))
		n.call(&"set_mode_walk_to", n.global_position + Vector3(8, 0, 0))
		await _for(rec, "walk", 260)
		var lead := Node3D.new()
		world.add_child(lead)
		lead.global_position = n.global_position + Vector3(4, 0, 0)
		n.call(&"set_mode_follow", lead)
		for speed: float in [2.5, 5.0, 7.8]:
			for i in 200:
				lead.global_position.x += speed / 60.0
				cam.global_position = n.global_position + Vector3(0, 3, 10)
				await _for(rec, "" if i < 60 else "follow_%.1f" % speed, 1)
		rec.phase = ""
		n.queue_free()
		lead.queue_free()
		at.z += 40.0
		await process_frame
