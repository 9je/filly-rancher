extends SceneTree
## THE INSTALLER'S PONY PICTURES (owner 2026-12-21: "i want the installer to be cuter more pony
## pics"). The canon ponies, each built the way the game builds her (pony.tscn + setup()), shot
## on a transparent background in the portrait studio's light (ui/portrait_baker.gd): a
## whole-body three-quarter and a nearer-the-front one, from her right and her left.
## tools/installer/make_art.py cuts and arranges them into the wizard's bitmaps.
##   gpu_run.sh ... -s res://scenes/test/installer_portraits.gd -- --out=/abs/dir [--only=id,id]

const PonyScene := preload("res://actors/pony/pony.tscn")
const PONIES := ["fluttershy", "rainbowdash", "twilight", "pinkiepie", "applejack", "rarity",
	"octavia", "derpyhooves", "trixie"]
const SIZE := Vector2i(1024, 1024)
## Her face for the picture (pony_acting.gd FACES); a rig without flexes keeps her own.
const FACE := {"rainbowdash": &"grin", "trixie": &"smug",
	"derpyhooves": &"dazed_goofy"}

var _out := ""
var _only: PackedStringArray = []
var _vp: SubViewport
var _stage: Node3D
var _cam: Camera3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--only="):
			_only = a.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _build_stage() -> void:
	_vp = SubViewport.new()
	_vp.size = SIZE
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_8X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	_cam = Camera3D.new()
	_vp.add_child(_cam)
	_cam.current = true
	# The portrait studio (ui/portrait_baker.gd): a warm key, a cool even fill, the field's
	# filmic curve and grade, so the coats are the coats she has in the game.
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35.0, 150.0, 0.0)
	key.light_energy = 0.85
	_vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20.0, -30.0, 0.0)
	rim.light_energy = 0.35
	_vp.add_child(rim)
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.92, 0.90, 1.0)
	e.ambient_light_energy = 0.36
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 4.5
	e.tonemap_exposure = 0.78
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.08
	e.adjustment_saturation = 1.3
	var we := WorldEnvironment.new()
	we.environment = e
	_vp.add_child(we)


func _run() -> void:
	_build_stage()
	await _frames(5)
	for id: String in PONIES:
		if not _only.is_empty() and not (id in _only):
			continue
		await _shoot(id)
	print("INSTALLER_PORTRAITS_OK out=", _out)
	quit(0)


func _shoot(id: String) -> void:
	var p: CharacterBody3D = PonyScene.instantiate()
	p.set("calm", 999.0)
	_stage.add_child(p)
	p.call("setup", load("res://data/ponies/%s.tres" % id))
	p.set_physics_process(false)
	await _frames(6)
	p.global_position = Vector3.ZERO
	p.set_physics_process(false)
	var vis: Node3D = p.get_node_or_null("Visuals")
	if vis == null:
		vis = p
	if vis.get_child_count() > 0:
		var acting := PonyActing.attach(vis.get_child(0))
		acting.blink_interval = Vector2(1000.0, 1000.0)
		acting.set("_blink_left", 1000.0)
		acting.express(FACE.get(id, &"happy"), 0.0)
		print("INSTALLER_FACE %s flexes=%s" % [id, acting.has_face()])
	await _frames(4)
	var box := _bounds(p)
	var c := box.get_center()
	var sc := box.size.y
	var eye := _eye_point(p, box)
	var fwd := eye - c
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3(0, 0, -1)
	var right := fwd.cross(Vector3.UP).normalized()
	var size := box.size.length()
	for side: Array in [["r", 1.0], ["l", -1.0]]:
		var s: float = side[1]
		# Nearer the front: her face clear of a mane that falls on the lens's side.
		await _snap("%s_front_%s" % [id, side[0]],
			c + (fwd * 0.93 + right * s * 0.36).normalized() * size * 1.4 + Vector3.UP * sc * 0.3,
			c + Vector3.UP * sc * 0.04, 30.0)
		await _snap("%s_body_%s" % [id, side[0]],
			c + (fwd * 0.78 + right * s * 0.62).normalized() * size * 1.4 + Vector3.UP * sc * 0.35,
			c + Vector3.UP * sc * 0.04, 30.0)
	p.queue_free()
	await _frames(2)


func _snap(tag: String, from: Vector3, at: Vector3, fov: float) -> void:
	_cam.fov = fov
	_cam.global_position = from
	_cam.look_at(at)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	img.save_png("%s/%s.png" % [_out, tag])


func _bounds(a: Node) -> AABB:
	var box := AABB()
	var first := true
	for m in a.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return AABB((a as Node3D).global_position, Vector3.ONE)
	return box


## Between her eyes: the skeleton's eye bones (as pony_turntable.gd finds them).
func _eye_point(a: Node, box: AABB) -> Vector3:
	for s in a.find_children("*", "Skeleton3D", true, false):
		var sk := s as Skeleton3D
		var acc := Vector3.ZERO
		var n := 0
		for b in sk.get_bone_count():
			var bn := sk.get_bone_name(b).to_lower()
			if "eye" in bn and not ("lid" in bn or "brow" in bn or "lash" in bn):
				acc += sk.global_transform * sk.get_bone_global_pose(b).origin
				n += 1
		if n > 0:
			return acc / n
	print("INSTALLER_PORTRAITS_NOEYE ", a.name)
	return box.get_center() + Vector3(0, box.size.y * 0.35, 0)
