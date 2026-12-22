extends Node
## SHADER WARM-UP (playtest 2026-12-21 N4/N5: "first frames laggy", a 600 ms freeze ~20 s in).
## The pony games build their props from plain StandardMaterial3D variants (char_game.gd's
## prop(): plain, glowing; plus see-through, flat-lit, two-sided ones and the billboard
## sprites) that nothing else in the world draws. Each variant's shader compiles the first
## frame it is seen, and the first game you walk near froze the game for 150-700 ms while they
## did (perf_hitch: Berry Punch's setup took 15 ms, the next frame 625 ms).
##
## So at load, behind the fade, one tiny copy of every variant is drawn just in front of the
## camera, with shadows, for a few frames, and then freed: the compiles happen while the
## player cannot see or play. Prints SHADER_WARMUP <n> variants <ms>.

const GroundCueScript := preload("res://world/ground_cue.gd")
const FRAMES := 4
## KEPT FOR THE SESSION. A StandardMaterial3D's shader (and its compiled pipelines) is freed
## with the last material that uses it, so freeing the warm-up's copies threw the compiles away
## and the first pony game built them again mid-play (perf_hitch --verbose: a "Shader cache
## miss" and a 470 ms frame as Berry Punch set out her tubs). The materials stay referenced
## here, and the sprites (each holds its generated material) stay hidden in the ranch.
static var _keep: Array = []
var _nodes: Array[Node3D] = []
var _frames := 0
var _t0 := 0


func _ready() -> void:
	_build.call_deferred()


func _variants() -> Array[StandardMaterial3D]:
	var out: Array[StandardMaterial3D] = []
	for alpha in [false, true]:
		for glow in [false, true]:
			for unshaded in [false, true]:
				for two_sided in [false, true]:
					var m := StandardMaterial3D.new()
					m.albedo_color = Color(1, 1, 1, 0.5 if alpha else 1.0)
					if alpha:
						m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					if glow:
						m.emission_enabled = true
						m.emission = Color.WHITE
					if unshaded:
						m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					if two_sided:
						m.cull_mode = BaseMaterial3D.CULL_DISABLED
					out.append(m)
	return out


func _build() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		await get_tree().process_frame
		cam = get_viewport().get_camera_3d()
		if cam == null:
			queue_free()
			return
	_t0 = Time.get_ticks_msec()
	var holder := Node3D.new()
	holder.name = "ShaderWarmupProps"
	cam.add_child(holder)
	holder.position = Vector3(0, 0, -0.6)
	_nodes.append(holder)
	var meshes: Array[Mesh] = [BoxMesh.new(), SphereMesh.new(), CylinderMesh.new()]
	var i := 0
	var mats := _variants()
	_keep.append_array(mats)
	for mat in mats:
		for mesh in meshes:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = mat
			mi.scale = Vector3.ONE * 0.004
			mi.position = Vector3((i % 8 - 4) * 0.01, (i / 8 - 2) * 0.01, 0.0)
			holder.add_child(mi)
			i += 1
	# The billboard sprites the games float over props (glow_sprite()).
	for shaded in [false, true]:
		var s := Sprite3D.new()
		s.texture = PlaceholderTexture2D.new()
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.transparent = true
		s.shaded = shaded
		s.pixel_size = 0.0001
		holder.add_child(s)
		i += 1
	# The glowing ground rings (ground_cue.gd decals): the first decal texture on screen
	# rebuilds the decal atlas, so one ring is projected just ahead of the player's feet.
	var ring: Decal = GroundCueScript.make(Color(1.0, 0.85, 0.3), 0.3, 1.4)
	get_parent().add_child(ring)
	ring.global_position = cam.global_position - cam.global_basis.z * 2.0
	ring.size = Vector3(0.05, 4.0, 0.05)
	_nodes.append(ring)
	for kind in [&"heart", &"star"]:
		var g := Sprite3D.new()
		g.texture = GroundCueScript.picture(kind)
		g.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		g.shaded = false
		g.transparent = true
		g.pixel_size = 0.00001
		holder.add_child(g)
		i += 2
	print("SHADER_WARMUP %d variants" % i)


func _process(_delta: float) -> void:
	if _nodes.is_empty():
		return
	_frames += 1
	if _frames < FRAMES:
		return
	# The sprites stay, hidden, in a holder the ranch frees with itself (each holds its
	# generated material: see _keep); everything else is freed.
	var hold := Node3D.new()
	hold.name = "ShaderWarmupKeep"
	hold.visible = false
	get_parent().add_child(hold)
	for n in _nodes:
		if not is_instance_valid(n):
			continue
		for c in n.get_children():
			if c is Sprite3D:
				c.reparent(hold, false)
		n.queue_free()
	_nodes.clear()
	print("SHADER_WARMUP done %d ms" % (Time.get_ticks_msec() - _t0))
	queue_free()
