extends SceneTree
## Face close-ups for the acting work (cinema proof, 2026-12-15): a staged set (sky, key,
## fill and rim light), one pony at a time, the camera framed on her Head bone.
## Each shot is a named face state; output is one PNG per shot plus sheet order in shots.txt.
## Run: gpu_run.sh face "<out>/done.png" -s res://scenes/test/face_closeup.gd -- --out=<abs dir> [--ponies=derpyhooves,maudpie] [--shots=a,b]
var out := ""
var ponies: PackedStringArray = ["derpyhooves", "maudpie"]
var only: PackedStringArray = []
## --flex="name:Key=v+Key=v;name2:..." adds three-quarter shots with those blend shapes set.
var flex_shots := []
## --faces=a,b (or all): one shot per PonyActing face.
var faces: PackedStringArray = []
## Flex/face shots: camera distance, how far below the eyes to aim, and yaw.
var flex_dist := 1.5
var flex_drop := 0.0
var flex_yaw := 25.0

## name: [camera yaw deg (0 = straight at her face), pitch deg, distance m, setup callable name]
const SHOTS := [
	["front", 0.0, 4.0, 1.7, "neutral"],
	["three_q", 35.0, 3.0, 1.8, "neutral"],
	["profile", 88.0, 2.0, 2.0, "neutral"],
	["happy", 30.0, 3.0, 1.7, "happy"],
	["coy", 30.0, 3.0, 1.7, "coy"],
	["sad", 30.0, 3.0, 1.7, "sad"],
	["talk", 30.0, 3.0, 1.7, "talk"],
	["blink", 30.0, 3.0, 1.7, "blink"],
	["wide", 40.0, 8.0, 6.0, "neutral"],
]

var cam: Camera3D
var holder: Node3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--ponies="):
			ponies = a.substr(9).split(",")
		elif a.begins_with("--dist="):
			flex_dist = float(a.substr(7))
		elif a.begins_with("--drop="):
			flex_drop = float(a.substr(7))
		elif a.begins_with("--yaw="):
			flex_yaw = float(a.substr(6))
		elif a.begins_with("--faces="):
			faces = a.substr(8).split(",")
			if faces[0] == "all":
				faces = PackedStringArray()
				for f: StringName in PonyActing.FACES:
					faces.append(String(f))
		elif a.begins_with("--flex="):
			for part in a.substr(7).split(";"):
				var kv := part.split(":")
				var keys := {}
				for e in kv[1].split("+"):
					var p := e.split("=")
					keys[p[0]] = float(p[1])
				flex_shots.append([kv[0], keys])
		elif a.begins_with("--shots="):
			only = a.substr(8).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.42, 0.62, 0.92)
	sm.sky_horizon_color = Color(0.82, 0.88, 0.95)
	sm.ground_horizon_color = Color(0.7, 0.78, 0.6)
	sm.ground_bottom_color = Color(0.45, 0.6, 0.35)
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.78, 0.84, 0.95)
	e.ambient_light_energy = 0.32
	# The ranch's own grade (ranch.tscn, PortraitBaker): the toon coats burn white otherwise.
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 4.5
	e.tonemap_exposure = 0.8
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.08
	e.adjustment_saturation = 1.3
	env.environment = e
	root.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, 35, 0)
	key.light_energy = 0.85
	key.shadow_enabled = true
	root.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 200, 0)
	rim.light_energy = 0.35
	rim.light_color = Color(1.0, 0.93, 0.8)
	root.add_child(rim)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.48, 0.66, 0.32)
	ground.material_override = gm
	root.add_child(ground)
	cam = Camera3D.new()
	cam.fov = 30.0
	root.add_child(cam)
	cam.current = true


func _face(p: Node) -> PonyFace:
	var f := p.find_children("Face", "SkeletonModifier3D", true, false)
	return f[0] as PonyFace if not f.is_empty() else null


func _setup(face: PonyFace, kind: String) -> void:
	face.mood = PonyFace.Mood.NEUTRAL
	face.talking = false
	face.talk_amount = 0.0
	face.eyes_closed = false
	face.blink_interval = Vector2(9999, 9999)
	match kind:
		"happy": face.mood = PonyFace.Mood.HAPPY
		"coy": face.mood = PonyFace.Mood.COY
		"sad": face.mood = PonyFace.Mood.SAD
		"talk":
			face.talking = true
			face.talk_amount = 1.0
		"blink": face.eyes_closed = true


## Midway between her eye bones: the middle of the face, whatever the rig calls its head.
func _eyes_mid(sk: Skeleton3D) -> Vector3:
	var pts := []
	for b in ["LeftEye", "RightEye", "CON_Eye.L", "CON_Eye.R", "DEF_Eye.L", "DEF_Eye.R"]:
		var i := sk.find_bone(b)
		if i >= 0:
			pts.append(sk.global_transform * sk.get_bone_global_pose(i).origin)
	if pts.is_empty():
		return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin
	var m := Vector3.ZERO
	for p: Vector3 in pts:
		m += p
	return m / pts.size()


func _flex(pony: Node, keys: Dictionary) -> void:
	for mi: MeshInstance3D in pony.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.get_blend_shape_count():
			mi.set_blend_shape_value(i, 0.0)
		for k: String in keys:
			if k.begins_with("@"):
				continue
			var i := mi.find_blend_shape_by_name(k)
			if i >= 0:
				mi.set_blend_shape_value(i, keys[k])


## "@Bone.x=deg" keys: hold the animation and turn that bone about its local axis.
func _bones(pony: Node, keys: Dictionary) -> void:
	var ap := pony.find_children("*", "AnimationPlayer", true, false)
	var sk := pony.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var any := false
	for k: String in keys:
		if k.begins_with("@") and not k.begins_with("@fly") and k != "@spread":
			any = true
	if not ap.is_empty():
		if any:
			(ap[0] as AnimationPlayer).pause()
		elif not (ap[0] as AnimationPlayer).is_playing():
			(ap[0] as AnimationPlayer).play(&"idle")
	var fl := pony.find_children("Flight", "SkeletonModifier3D", true, false)
	if keys.has("@fly"):
		var f := PonyFlight.attach(pony)
		PonyWings.set_spread(pony, true)
		f._planter(false)
		f.amount = 1.0
		f.hold_phase = keys["@fly"]
		for k: String in keys:
			if k.begins_with("@fly."):
				f.set(k.substr(5), keys[k])
	elif not fl.is_empty():
		(fl[0] as PonyFlight).amount = 0.0
	if keys.has("@spread"):
		PonyWings.set_spread(pony, keys["@spread"] > 0.5)
	for k: String in keys:
		if not k.begins_with("@") or k == "@spread" or k.begins_with("@fly"):
			continue
		var bn := k.substr(1).get_slice(".", 0)
		var ax := k.get_slice(".", 1)
		var i := sk.find_bone(bn)
		if i < 0:
			print("NO_BONE ", bn)
			continue
		var v := Vector3(1, 0, 0) if ax == "x" else (Vector3(0, 1, 0) if ax == "y" else Vector3(0, 0, 1))
		sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(v, deg_to_rad(keys[k])))


func _run() -> void:
	root.get_window().size = Vector2i(960, 720)
	_stage()
	var order := []
	for id in ponies:
		holder = Node3D.new()
		root.add_child(holder)
		var pony := PonyVisuals.build(load(("res://data/ponies/%s.tres" if ResourceLoader.exists("res://data/ponies/%s.tres" % id) else "res://data/hidden/%s.tres").replace("%s", id)))
		holder.add_child(pony)
		# The game's own look (Pony._apply_stock_tint): toon coat, eye shader, Derpy's eyes.
		ToonStyler.style(pony, &"pony", {})
		ToonStyler.cross_eyes(pony, StringName(id))
		# The rigs face -Z; turn her to face +Z so yaw 0 looks her in the face.
		holder.rotation_degrees.y = 180.0
		var ap := pony.find_children("*", "AnimationPlayer", true, false)
		if not ap.is_empty():
			(ap[0] as AnimationPlayer).play(&"idle")
		for i in 20:
			await process_frame
		var sk := pony.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var face := _face(pony)
		var acting := PonyActing.attach(pony) if not faces.is_empty() else null
		if acting != null:
			acting.blink_interval = Vector2(9999, 9999)
		print("FACE_DBG ", id, " face=", face, " ch=", face.channels_found() if face else {}, " active=", face.active if face else false)
		var shots := SHOTS.duplicate()
		for fname in faces:
			shots.append(["face_" + fname, 25.0, 3.0, 1.5, "act:" + fname])
		for fs: Array in flex_shots:
			shots.append([fs[0], flex_yaw, 3.0, flex_dist, "flex", fs[1]])
		for s: Array in shots:
			if not only.is_empty() and not only.has(s[0]) and s[4] != "flex" and not String(s[4]).begins_with("act:"):
				continue
			if face != null:
				_setup(face, s[4])
			if acting != null and String(s[4]).begins_with("act:"):
				acting.express(StringName(String(s[4]).substr(4)), 0.0)
			_flex(pony, s[5] if s.size() > 5 else {})
			_bones(pony, s[5] if s.size() > 5 else {})
			for i in 30:
				await process_frame
			var head := _eyes_mid(sk)
			var look := head + Vector3(0, 0.02, 0) if s[0] != "wide" else head - Vector3(0, 0.55, 0)
			if s[4] == "flex":
				look = head - Vector3(0, flex_drop, 0)
			var dir := Vector3(sin(deg_to_rad(s[1])), 0, cos(deg_to_rad(s[1]))).rotated(Vector3.RIGHT, 0.0)
			dir.y = sin(deg_to_rad(s[2]))
			cam.global_position = look + dir.normalized() * float(s[3])
			cam.look_at(look)
			await process_frame
			await process_frame
			if face:
				var mats := []
				for mi: MeshInstance3D in pony.find_children("*", "MeshInstance3D", true, false):
					for k in mi.mesh.get_surface_count():
						var m := mi.get_active_material(k)
						if m is ShaderMaterial and (m as ShaderMaterial).shader == PonyFace.EYE_SHADER:
							mats.append([mi.name, (m as ShaderMaterial).get_shader_parameter(&"lid")])
				print("FACE_DBG ", s[0], " eyes=", mats)
			var name := "%s_%s" % [id, s[0]]
			root.get_texture().get_image().save_png(out.path_join(name + ".png"))
			order.append(name)
		holder.queue_free()
		await process_frame
	var f := FileAccess.open(out.path_join("shots.txt"), FileAccess.WRITE)
	f.store_string("\n".join(order))
	f.close()
	root.get_texture().get_image().save_png(out.path_join("done.png"))
	print("FACE_OK")
	quit(0)
