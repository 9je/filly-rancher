extends SceneTree
## The pictures the Rainbow Factory hangs up (world/rainbow_factory.gd), baked once from the game's own
## ponies: photos.png, six family portraits (3 by 2), each in front of the same painted house; and
## shadows.png, four ponies walking, side on, black on white, for the frosted window.
##   -- --out=<abs>   FPH_DONE
const FAMILIES := [["berrypunch", "caramel"], ["lyra", "bonbon"], ["milkyway", "pokeypierce"],
	["carrottop", "minuette"], ["cocopommel", "braeburn"], ["cloudchaser", "flitter"]]
const WALKERS := ["caramel", "flitter", "minuette", "berrypunch"]
const GameProps := preload("res://world/game_props.gd")
const Studio := preload("res://scenes/test/counter_portraits.gd")


func _initialize() -> void:
	_run.call_deferred()


func _pony(id: String, clip: StringName, at: float) -> Node3D:
	var p := PonyVisuals.build(load("res://data/ponies/%s.tres" % id))
	p.set_meta(&"clip", [clip, at])
	return p


func _pose(p: Node3D) -> void:
	var c: Array = p.get_meta(&"clip")
	var anim := p.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if anim != null and anim.has_animation(c[0]):
		anim.play(c[0])
		anim.seek(c[1], true)
		anim.pause()
	for f in p.find_children("*", "", true, false):
		if f is PonyFace:
			f.set("blink_interval", Vector2(999.0, 999.0))
			f.set("_blink_phase", -1.0)
			f.set("_blink_next", 999.0)


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var dest := ProjectSettings.globalize_path("res://assets/textures/factory")
	var s: Array = Studio._studio_in(root)
	var vp: SubViewport = s[0]
	var stage: Node3D = s[1]
	var cam: Camera3D = s[2]
	vp.size = Vector2i(512, 384)
	vp.transparent_bg = false
	var env := (vp.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.83, 0.97)
	var sheet := Image.create(1536, 768, false, Image.FORMAT_RGB8)
	for i in FAMILIES.size():
		for c in stage.get_children():
			c.free()
		var house := GameProps.make(&"home_front")
		stage.add_child(house)
		house.rotation.y = PI
		house.position = Vector3(0, 0, 1.6)
		GameProps.tint(house, Color(1.0, 0.95, 0.82))
		var lawn := MeshInstance3D.new()
		lawn.mesh = PlaneMesh.new()
		(lawn.mesh as PlaneMesh).size = Vector2(40, 40)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.45, 0.75, 0.35)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lawn.material_override = m
		stage.add_child(lawn)
		for k in 2:
			var p := _pony(FAMILIES[i][k], &"idle", 0.4 + k * 0.3)
			stage.add_child(p)
			p.position = Vector3(-0.62 + 1.24 * k, 0, -0.2)
			p.rotation.y = 0.5 - 1.0 * k
			_pose(p)
		cam.fov = 30
		cam.look_at_from_position(Vector3(0, 1.75, -6.6), Vector3(0, 1.45, 0))
		for f in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img, Rect2i(0, 0, 512, 384), Vector2i((i % 3) * 512, (i / 3) * 384))
		print("FPH photo ", i)
	sheet.save_png(dest.path_join("photos.png"))
	sheet.save_png(out.path_join("photos.png"))
	vp.size = Vector2i(320, 256)
	env.background_color = Color.WHITE
	env.ambient_light_color = Color.WHITE
	var row := Image.create(1280, 256, false, Image.FORMAT_L8)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color.BLACK
	for i in WALKERS.size():
		for c in stage.get_children():
			c.free()
		var p := _pony(WALKERS[i], &"walk", 0.1 + 0.22 * i)
		stage.add_child(p)
		_pose(p)
		for f in 3:
			await process_frame
		for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
			for k in mi.mesh.get_surface_count():
				mi.set_surface_override_material(k, black)
			mi.material_override = black
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 2.4
		cam.look_at_from_position(Vector3(-6, 1.15, 0), Vector3(0, 1.15, 0))
		for f in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_L8)
		row.blit_rect(img, Rect2i(0, 0, 320, 256), Vector2i(i * 320, 0))
	row.save_png(dest.path_join("shadows.png"))
	row.save_png(out.path_join("shadows.png"))
	print("FPH_DONE")
	quit()
