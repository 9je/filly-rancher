extends Node
## SHADER WARM-UP (playtest 2026-12-21 N4/N5: "first frames laggy", a 600 ms freeze ~20 s in).
## The pony games draw things nothing else in the world does: their modelled props
## (world/game_props.gd: one shared toon palette, and glass), plain StandardMaterial3D variants
## (see-through, flat-lit, two-sided, glowing) and billboard sprites. Each variant's shader compiles the first
## frame it is seen, and the first game you walk near froze the game for 150-700 ms while they
## did (perf_hitch: Berry Punch's setup took 15 ms, the next frame 625 ms).
##
## So at load, behind the fade, one tiny copy of every variant is drawn just in front of the
## camera, with shadows, for a few frames, and then freed: the compiles happen while the
## player cannot see or play. Prints SHADER_WARMUP <n> variants <ms>.

const GroundCueScript := preload("res://world/ground_cue.gd")
const GamePropsScript := preload("res://world/game_props.gd")
const CrittersScript := preload("res://encounters/critters.gd")
const TimberWolfScript := preload("res://world/timber_wolf.gd")
const GuideTrailScript := preload("res://world/guide_trail.gd")
const StdLooks := preload("res://systems/std_looks.gd")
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


## Looks that one thing or two in the stories have, and nothing else (2026-12-23: the inside of the
## tunnel, the letters, and so on). The dawn that stood the first of them up waited 20 to 50 ms for it.
func _odd_ones() -> Array[StandardMaterial3D]:
	const FLAT := BaseMaterial3D.SHADING_MODE_UNSHADED
	const SEE := BaseMaterial3D.TRANSPARENCY_ALPHA
	const ADD := BaseMaterial3D.BLEND_MODE_ADD
	const DULL := BaseMaterial3D.SPECULAR_DISABLED
	const TOON := BaseMaterial3D.DIFFUSE_TOON
	var out: Array[StandardMaterial3D] = []
	for looks: Dictionary in [
		{"shading_mode": FLAT, "cull_mode": BaseMaterial3D.CULL_FRONT, "disable_fog": true},
		{"shading_mode": FLAT, "cull_mode": BaseMaterial3D.CULL_FRONT},
		{"shading_mode": FLAT, "texture_filter": BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC},
		{"shading_mode": FLAT, "vertex_color_use_as_albedo": true},
		{"shading_mode": FLAT, "vertex_color_use_as_albedo": true, "transparency": SEE},
		{"shading_mode": FLAT, "vertex_color_use_as_albedo": true, "vertex_color_is_srgb": true},
		{"shading_mode": FLAT, "vertex_color_use_as_albedo": true, "no_depth_test": true},
		{"shading_mode": FLAT, "vertex_color_use_as_albedo": true, "transparency": SEE, "blend_mode": ADD, "disable_fog": true},
		{"shading_mode": FLAT, "transparency": SEE, "blend_mode": ADD},
		{"shading_mode": FLAT, "transparency": SEE, "disable_fog": true},
		{"shading_mode": FLAT, "transparency": SEE, "no_depth_test": true},
		{"shading_mode": FLAT, "disable_fog": true},
		{"shading_mode": FLAT, "specular_mode": DULL},
		{"specular_mode": DULL},
		{"specular_mode": DULL, "vertex_color_use_as_albedo": true, "vertex_color_is_srgb": true},
		{"specular_mode": DULL, "diffuse_mode": TOON},
		{"specular_mode": DULL, "diffuse_mode": TOON, "vertex_color_use_as_albedo": true},
		{"diffuse_mode": BaseMaterial3D.DIFFUSE_LAMBERT_WRAP, "vertex_color_use_as_albedo": true, "vertex_color_is_srgb": true},
	]:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1, 1, 1, 0.5 if looks.has("transparency") else 1.0)
		for k: String in looks:
			m.set(k, looks[k])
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
	var mats := _variants() + _odd_ones()
	var had := mats.map(StdLooks.of)
	for m in StdLooks.all():
		if not had.has(StdLooks.of(m)):
			mats.append(m)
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
	for pm in StdLooks.puffs():
		_keep.append(pm)
		var puff := GPUParticles3D.new()
		puff.amount = 1
		puff.process_material = pm
		puff.draw_pass_1 = QuadMesh.new()
		puff.scale = Vector3.ONE * 0.004
		holder.add_child(puff)
	# The games' modelled props: one with solid parts, one with glass (materials are shared).
	for id: StringName in [&"apple", &"juice_jug"]:
		var prop := GamePropsScript.make(id)
		prop.scale = Vector3.ONE * 0.01
		holder.add_child(prop)
		i += 1
	# Shining Armor's shield.
	var dome := MeshInstance3D.new()
	dome.mesh = SphereMesh.new()
	var dome_mat := ShaderMaterial.new()
	dome_mat.shader = preload("res://shaders/shield_dome.gdshader")
	_keep.append(dome_mat)
	dome.material_override = dome_mat
	dome.scale = Vector3.ONE * 0.004
	holder.add_child(dome)
	i += 1
	# The crystal caves (world/crystal_caves.gd), the beach (world/tide_beach.gd) and the pump (world/pump.gd).
	for id: String in ["cave_rock", "cave_gem", "cave_beam", "cave_glass", "beach_sand", "beach_sea", "beach_color", "beach_sky", "paper_screen", "pump_fill", "color_run", "ursa", "silhouette", "gossamer", "air_cone", "dive_air", "hurricane_spout", "hurricane_spray", "parasprite", "parasprite_wing", "parasprites", "parasprites_wing", "drying_paint", "magic_aura", "magic_wrap", "camp_canvas", "camp_flame",
			"cave_niche", "cloud", "frosted_glass", "gild", "halo", "hill_gray", "rainbow", "rainbow_run", "region_veil", "spike_eye", "stonework", "twister", "underlay", "outline"]:
		var c := MeshInstance3D.new()
		c.mesh = BoxMesh.new()
		var cm := ShaderMaterial.new()
		cm.shader = load("res://shaders/%s.gdshader" % id)
		_keep.append(cm)
		c.material_override = cm
		c.scale = Vector3.ONE * 0.004
		holder.add_child(c)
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
	# The little pictures and sparkles that face you (people.gd's cue, the puffs, the stars), and
	# the guide trail's own two looks, and a timberwolf's eyes.
	var faces: Array[Material] = [GuideTrailScript._mote_material(), GuideTrailScript._beacon_material(),
		TimberWolfScript._eye_glow(), TimberWolfScript._halo_quad().material]
	for mode in [BaseMaterial3D.BILLBOARD_ENABLED, BaseMaterial3D.BILLBOARD_PARTICLES]:
		for alpha in [false, true]:
			for kind in 3:
				var m := StandardMaterial3D.new()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.billboard_mode = mode
				if alpha:
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				if kind > 0:
					m.albedo_texture = GroundCueScript.picture(&"star")
				m.vertex_color_use_as_albedo = kind == 2
				faces.append(m)
	for m in faces:
		_keep.append(m)
		var q := MeshInstance3D.new()
		q.mesh = QuadMesh.new()
		q.material_override = m
		q.scale = Vector3.ONE * 0.004
		holder.add_child(q)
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
	# The painted signs' lettering (world/place_sign.gd, lobby_sign.gd, bark.gd): the first
	# sign you turned to cost 0.5 s.
	for two_sided in [false, true]:
		for board in [false, true]:
			var l := Label3D.new()
			l.text = "Aa"
			l.outline_size = 10
			l.shaded = false
			l.double_sided = two_sided
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED if board else BaseMaterial3D.BILLBOARD_DISABLED
			l.pixel_size = 0.0001
			holder.add_child(l)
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
			if c is Sprite3D or c is Label3D:
				c.reparent(hold, false)
		n.queue_free()
	_nodes.clear()
	print("SHADER_WARMUP done %d ms" % (Time.get_ticks_msec() - _t0))
	queue_free()


## THE TOUR (lag 1A, 2026-12-21). Godot builds a pipeline the first time a thing is drawn in a
## way it did not foresee (a multimesh, a shadow pass, a decal). On a PC that has never run the
## game each of those stops play: 5 s walking into the north meadow, 0.5 s on the ranch's own
## lawn (scenes/test/perf_cold.gd). So while the loading screen is still up, a camera looks
## round from a grid of spots over the whole valley, with the sun's shadows on (a new game
## opens at dawn with them off), and everything is built where nobody is playing. `beat` is
## called with 0..1 between spots. Caches warm: well under a second. --no-shader-tour skips it.
const TOUR_GRID := 3


static func tour(ranch: Node3D, bounds: Rect2, home: Vector3, height_at: Callable, beat: Callable) -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().has("--no-shader-tour"):
		return
	var tree := ranch.get_tree()
	var vp := ranch.get_viewport()
	var was_cam := vp.get_camera_3d()
	var was_off := vp.disable_3d
	var was_paused := tree.paused
	var t0 := Time.get_ticks_msec()
	var before := _built()
	var cam := Camera3D.new()
	cam.fov = 80.0
	cam.far = was_cam.far if was_cam != null else 400.0
	cam.near = was_cam.near if was_cam != null else 0.05
	if was_cam != null:
		cam.cull_mask = was_cam.cull_mask
	ranch.add_child(cam)
	var suns: Array[DirectionalLight3D] = []
	for l in ranch.find_children("*", "DirectionalLight3D", true, false):
		var sun := l as DirectionalLight3D
		if sun.is_visible_in_tree() and not sun.shadow_enabled:
			sun.shadow_enabled = true
			suns.append(sun)
	tree.paused = true
	vp.disable_3d = false
	cam.make_current()
	var spots: Array[Vector3] = [home]
	for i in TOUR_GRID:
		for j in TOUR_GRID:
			var x := bounds.position.x + bounds.size.x * (i + 0.5) / TOUR_GRID
			var z := bounds.position.y + bounds.size.y * (j + 0.5) / TOUR_GRID
			spots.append(Vector3(x, float(height_at.call(x, z)), z))
	# The games' props, all laid out on the lawn at once: the first pony to set her game up cost
	# a second (1.1 s cold). And one lamp that throws shadows (the buildings' own, off until you
	# are near): the first of those makes Godot build a set of pipelines for every surface.
	var lamp := OmniLight3D.new()
	lamp.shadow_enabled = true
	lamp.omni_range = 14.0
	ranch.add_child(lamp)
	lamp.global_position = home + Vector3(0, 3.0, 0)
	var stall := Node3D.new()
	ranch.add_child(stall)
	stall.global_position = home
	var ids := GamePropsScript.all_ids()
	for i in ids.size():
		GamePropsScript.keep(ids[i])
		var prop := GamePropsScript.make(ids[i])
		stall.add_child(prop)
		prop.position = Vector3((i % 12 - 5.5) * 0.9, 0.4, -4.0 - (i / 12) * 0.9)
		if i % 12 == 11:
			await RenderingServer.frame_post_draw
	(load("res://world/rainbow_factory.gd") as GDScript).call("warm", stall)
	(load("res://world/crystal_caves.gd") as GDScript).call("warm", stall)
	(load("res://world/cloudsdale.gd") as GDScript).call("warm", stall)
	(load("res://world/tide_beach.gd") as GDScript).call("warm", stall)
	(load("res://world/sand_writing.gd") as GDScript).call("warm", stall)
	(load("res://systems/horn_glow.gd") as GDScript).call("warm", stall, ranch.get("player"))
	if ranch.has_method("our_town") and ranch.call("our_town") != null:
		(ranch.call("our_town") as Node3D).call("warm", stall)
	# The little animals too: their models have vertex formats of their own (Braeburn's hens cost
	# 1.1 s on a cold PC the moment he set his game up).
	var pets: Array[Node3D] = [CrittersScript.chicken(), CrittersScript.bunny(), CrittersScript.bird(Color.SKY_BLUE),
		CrittersScript.butterfly(Color.ORANGE), CrittersScript.coop()]
	for k in pets.size():
		stall.add_child(pets[k])
		pets[k].position = Vector3(-3.0 + k * 1.2, 0.0, -2.6)
	for shaded in 3:
		cam.global_position = home + Vector3(0, 4.0 - shaded, 1.5)
		cam.look_at(home + Vector3(0, 0.3, -7.0))
		await RenderingServer.frame_post_draw
	# (What was made goes with the last thing that uses its shader: the sea's was made here, let go with the stall, and
	# made again in the mouth of the tunnel.)
	for g: GeometryInstance3D in stall.find_children("*", "GeometryInstance3D", true, false):
		var mats: Array = [g.material_override]
		if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
			for i in (g as MeshInstance3D).mesh.get_surface_count():
				mats.append((g as MeshInstance3D).get_active_material(i))
		for m: Material in mats:
			while m != null:
				var what: Resource = (m as ShaderMaterial).shader if m is ShaderMaterial else m
				if what != null and not _keep.has(what) and not (m is BaseMaterial3D and (m as BaseMaterial3D).albedo_texture != null):
					_keep.append(what)
				m = m.next_pass
	stall.queue_free()
	lamp.queue_free()
	# Up close too: small parts are only drawn within a few metres (render_budget.gd), so the
	# grid never met the pens' own (0.5 s the first time you turned to one).
	for path: NodePath in [^"Plots", ^"PenPlots", ^"Buildings", ^"Attendants", ^"Strip"]:
		var group := ranch.get_node_or_null(path)
		for n: Node in (group.get_children() if group != null else []):
			if not n is Node3D:
				continue
			var at := (n as Node3D).global_position
			for side in 2:
				cam.global_position = at + Vector3(5.0 if side == 0 else -5.0, 2.2, 4.0 if side == 0 else -4.0)
				cam.look_at(at + Vector3(0, 0.8, 0))
				await RenderingServer.frame_post_draw
	for k in spots.size():
		for yaw in 4:
			cam.global_position = spots[k] + Vector3(0, 3.0, 0)
			cam.rotation = Vector3(-0.12, yaw * PI / 2.0 + 0.4, 0.0)
			await RenderingServer.frame_post_draw
		if beat.is_valid():
			beat.call(float(k + 1) / spots.size())
	for sun in suns:
		if is_instance_valid(sun):
			sun.shadow_enabled = false
	if was_cam != null and is_instance_valid(was_cam):
		was_cam.make_current()
	cam.queue_free()
	vp.disable_3d = was_off
	tree.paused = was_paused
	print("SHADER_TOUR %d ms, %d pipelines built" % [Time.get_ticks_msec() - t0, _built() - before])


static func _built() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))
