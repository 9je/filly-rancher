extends SceneTree
## THE HERD IN THE RAINBOW, BAKED (shaders/rainbow_herd.gdshaderinc): every pony side on, flat.
## A row a pony (world/herd.gd ROWS), CELLS across: 8 of a gallop, standing, then turning her head
## to look out at you. Red her coat, green her mane and tail, blue the whites of her eyes; black is
## her pupils.   -- --out=<abs png>     HERD_DONE
##   then tools/herd_pupils.py and --import
const Herd := preload("res://world/herd.gd")
const W := 128
const H := 112
const SS := 3

class Turn extends SkeletonModifier3D:
	var k := 0.0
	func _process_modification() -> void:
		var sk := get_skeleton()
		for e: Array in [["Neck", 0.35], ["Head", 0.95]]:
			var b := -1
			for i in sk.get_bone_count():
				if sk.get_bone_name(i) == e[0] or sk.get_bone_name(i) == "DEF_" + e[0] or sk.get_bone_name(i) == "DEF-" + e[0]:
					b = i
					break
			if b < 0:
				continue
			var gp := sk.get_bone_global_pose(b)
			var up := (sk.global_basis.inverse() * Vector3.UP).normalized()
			gp.basis = Basis(up, -float(e[1]) * k) * gp.basis
			sk.set_bone_global_pose(b, gp)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var list := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a == "--list":
			list = true
	var vp := SubViewport.new()
	vp.size = Vector2i(W * SS, H * SS)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = Herd.TALL
	vp.add_child(cam)
	cam.position = Vector3(8, Herd.TALL * 0.5 - 0.12, 0)
	cam.rotation.y = PI * 0.5
	var flat := {}
	for c: Color in [Color.RED, Color.GREEN, Color.BLUE, Color.BLACK]:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		flat[c] = m
	var gone := StandardMaterial3D.new()
	gone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	gone.albedo_color = Color(0, 0, 0, 0)
	var img := Image.create(W * Herd.CELLS, H * Herd.ROWS.size(), false, Image.FORMAT_RGBA8)
	var names := {}
	for r in Herd.ROWS.size():
		var a := StageActor.spawn(vp, StringName(Herd.ROWS[r]), Vector3.ZERO)
		if a.flight != null:
			a.flight.land(0.01)
		for mi: MeshInstance3D in a.body.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null:
				continue
			mi.material_overlay = null
			for i in mi.mesh.get_surface_count():
				var src := mi.mesh.surface_get_material(i)
				var nm := (String(src.resource_name) if src != null else "").to_lower()
				var key := "%s/%s" % [String(mi.name).to_lower(), nm]
				pass
				var c: Variant = Color.RED
				if "transparent" in nm or nm == "material.002" or "glass" in nm or "shine" in nm or "outline" in nm or "mark" in key or "cutie" in key or "lash" in key:
					c = null
				elif "iris" in key or "pupil" in key:
					c = Color.BLACK
				elif "eye" in key:
					c = Color.BLUE
				elif "mane" in key or "tail" in key or "hair" in key or "forelock" in key or "bang" in key:
					c = Color.GREEN
				mi.set_surface_override_material(i, flat[c] if c != null else gone)
		var turn := Turn.new()
		for sk in a.body.find_children("*", "Skeleton3D", true, false):
			sk.add_child(turn)
			if r == 0 and list:
				var bs := []
				for i in (sk as Skeleton3D).get_bone_count():
					bs.append((sk as Skeleton3D).get_bone_name(i))
				print("BONES ", bs)
			break
		for i in Herd.CELLS:
			if i < Herd.RUN:
				a.anim.play(&"gallop", 0.0, 0.0)
				a.anim.seek(a.anim.get_animation(&"gallop").length * i / Herd.RUN, true)
			else:
				a.anim.play(&"idle", 0.0, 0.0)
				a.anim.seek(0.0, true)
			turn.k = [0.0, 0.3, 0.7, 1.0][i - Herd.RUN] if i >= Herd.RUN else 0.0
			for f in (12 if i == 0 else 3):
				await process_frame
			await RenderingServer.frame_post_draw
			var s := vp.get_texture().get_image()
			s.convert(Image.FORMAT_RGBA8)
			s.resize(W, H, Image.INTERPOLATE_LANCZOS)
			img.blit_rect(s, Rect2i(0, 0, W, H), Vector2i(i * W, r * H))
		a.free()
		if r % 10 == 0:
			print("HERD row ", r)
	img.save_png(out)
	print("HERD_DONE")
	quit()
