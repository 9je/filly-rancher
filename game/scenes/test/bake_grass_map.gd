extends SceneTree
## WHERE GRASS GROWS, HOW HIGH THE GROUND IS THERE AND WHAT COLOR (world/meadow_grass.gd): the valley photographed from
## straight above, a cell every 25 cm, four times. Run on the GPU after the map, the ground's paint or a solid thing moved.
##   -- [--pic=/abs/check.png]       writes res://data/grass_map.bytes and grass_height.bytes.   GRASS_MAP_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Grass := preload("res://world/meadow_grass.gd")
const HIGH := """shader_type spatial; render_mode unshaded, cull_disabled; varying vec3 w; varying vec3 n;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { vec3 g = cross(dFdx(w), dFdy(w)); ALBEDO = vec3(floor(w.y + 64.0), fract(w.y + 64.0), abs(normalize(g).y)); }"""
const NEAR := """shader_type spatial; render_mode unshaded, cull_disabled; varying vec3 w;
uniform sampler2D high : filter_nearest; uniform vec4 bounds;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { float y = texture(high, (w.xz - bounds.xy) / bounds.zw).r; if (w.y > y + 0.7) { discard; } ALBEDO = vec3(0.0); }"""
const WHITE := "shader_type spatial; render_mode unshaded, cull_disabled; void fragment() { ALBEDO = vec3(1.0); }"
var vp: SubViewport


func _initialize() -> void:
	create_timer(420.0).timeout.connect(func() -> void: print("GRASS_MAP_TIMEOUT"); quit(3))
	_run.call_deferred()


func _mat(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m


func _take() -> Image:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	return vp.get_texture().get_image()


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	for i in 90:
		await process_frame
	paused = true
	var b: Rect2 = RnlLayout.BOUNDS
	var size := Vector2i((b.size / Grass.CELL).round())
	vp = SubViewport.new()
	vp.size = size
	vp.use_hdr_2d = true
	vp.world_3d = root.world_3d
	vp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = b.size.y
	cam.near = 0.5
	cam.far = 500.0
	cam.environment = Environment.new()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.background_color = Color.BLACK
	vp.add_child(cam)
	cam.global_transform = Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(b.get_center().x, 300, b.get_center().y))
	cam.make_current()
	var rnl: Node = ranch.get("rnl_world")
	var ground := rnl.get_node(^"Ground")
	var mine: Array[GeometryInstance3D] = []
	var rest: Array[GeometryInstance3D] = []
	for g: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if ground.is_ancestor_of(g):
			mine.append(g)
		elif g.is_visible_in_tree():
			var passing := g is GPUParticles3D or g is CPUParticles3D or g is Label3D or g is Sprite3D
			var n: Node = g
			while n != null and not passing:
				passing = n is CharacterBody3D or n is StageActor or n is Pony or n.is_in_group(&"meadow_grass")
				n = n.get_parent()
			g.visibility_range_end = 0.0
			g.visibility_range_begin = 0.0
			if passing:
				g.visible = false
			else:
				rest.append(g)
	for g in rest:
		g.visible = false
	for g in mine:
		g.visibility_range_end = 0.0
		g.material_override = _mat(HIGH) if g == mine[0] else mine[0].material_override
	var h := await _take()
	print("GRASS_MAP ground pieces %d, the rest %d, %s format %d" % [mine.size(), rest.size(), size, h.get_format()])
	var flat := Image.create(1, 1, false, Image.FORMAT_RGB8)
	flat.fill(Color(0.53, 0.0, 0.0))
	var even := ImageTexture.create_from_image(flat)
	for g in mine:
		g.material_override = null
	var mats: Array = rnl.get("grass_mats")
	for m: ShaderMaterial in mats:
		m.set_shader_parameter(&"grass_sheet", even)
	var paint := await _take()
	for m: ShaderMaterial in mats:
		m.set_shader_parameter(&"ground_var", 0.0)
	var bare := await _take()
	var highs := Image.create(size.x, size.y, false, Image.FORMAT_RF)
	for y in size.y:
		for x in size.x:
			var c := h.get_pixel(x, y)
			highs.set_pixel(x, y, Color(c.r + c.g - 64.0, 0, 0))
	var near := _mat(NEAR)
	near.set_shader_parameter(&"high", ImageTexture.create_from_image(highs))
	near.set_shader_parameter(&"bounds", Vector4(b.position.x, b.position.y, b.size.x, b.size.y))
	var white := _mat(WHITE)
	for g in mine:
		g.material_override = white
	for g in rest:
		g.visible = true
		g.material_override = near
		g.material_overlay = null
	var free := await _take()
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var grown := 0
	for y in size.y:
		for x in size.x:
			var at := b.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * Grass.CELL
			var r := bare.get_pixel(x, y)
			var green := smoothstep(0.015, 0.08, r.g - maxf(r.r, r.b) * 0.97)
			var ok := green > 0.5 and h.get_pixel(x, y).b > 0.8 and free.get_pixel(x, y).r > 0.5 and not Wade.wet_at(at.x, at.y)
			var p := paint.get_pixel(x, y).linear_to_srgb()
			out.set_pixel(x, y, Color(p.r, p.g, p.b, 1.0 if ok else 0.0))
			grown += int(ok)
	highs.convert(Image.FORMAT_RH)
	var f := FileAccess.open(Grass.HEIGHT, FileAccess.WRITE)
	f.store_buffer(highs.get_data())
	f.close()
	f = FileAccess.open(Grass.MAP, FileAccess.WRITE)
	f.store_buffer(out.save_webp_to_buffer(false))
	f.close()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pic="):
			out.save_png(a.substr(6))
	print("GRASS_MAP_DONE %.1f %% of it grass" % (100.0 * grown / (size.x * size.y)))
	quit(0)
