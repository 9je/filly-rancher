extends SceneTree
## Headwear fit (plan 2026-12-08 C2 follow-up): each worn piece on several manes, a head
## close-up from the front and the side, on a plain sky so the fit is all you see.
##   -s res://scenes/test/hat_fit_shot.gd -- --out=<dir> [--ids=top_hat,dealer_visor]
##      [--donors=pokeypierce,flitter,shiningarmor]
const PonyVisualsScript := preload("res://actors/pony/pony_visuals.gd")
const PonyPaintScript := preload("res://systems/pony_paint.gd")
const PonyLookScript := preload("res://systems/pony_look.gd")
const StockPaletteScript := preload("res://systems/stock_palette.gd")
const AccessoriesScript := preload("res://systems/accessories.gd")
const DonorTableScript := preload("res://systems/donor_table.gd")
var out := ""
var ids: PackedStringArray = ["top_hat", "dealer_visor"]
var donors: PackedStringArray = ["pokeypierce", "flitter", "shiningarmor", "vinylscratch"]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--ids="):
			ids = a.substr(6).split(",")
		elif a.begins_with("--donors="):
			donors = a.substr(9).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	root.get_window().size = Vector2i(700, 700)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.78, 0.86, 0.95)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 0.55
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 50, 0)
	root.add_child(sun)
	var reg := preload("res://systems/pony_registry.gd").new()
	reg.load_all("res://data/ponies")
	var table := DonorTableScript.load_table()
	var cam := Camera3D.new()
	cam.fov = 30.0
	root.add_child(cam)
	# Her face is toward -Z; the head sits near (0, 1.9, -0.6).
	var views := [["front", Vector3(0.9, 2.3, -3.6), Vector3(0, 1.95, -0.6)],
		["side", Vector3(3.4, 2.2, -0.7), Vector3(0, 1.95, -0.55)],
		["back", Vector3(-1.6, 2.7, 2.4), Vector3(0, 1.95, -0.5)]]
	for donor in donors:
		var body: Node3D = PonyVisualsScript.build(reg.by_id(StockPaletteScript.IDS[0]),
			DonorTableScript.model_path(StringName(donor)))
		root.add_child(body)
		var look := PonyLookScript.new()
		look.donor = StringName(donor)
		look.race = StringName(table.find(StringName(donor)).get("race", "earth"))
		look.coat = Color(0.55, 0.45, 0.85)
		look.mane = Color(0.75, 0.25, 0.55)
		look.mane2 = look.mane
		look.tail = look.mane
		var anim := body.get_node_or_null(PonyVisualsScript.ANIMATION_PLAYER_PATH) as AnimationPlayer
		if anim != null and anim.has_animation(&"idle"):
			anim.play(&"idle")
		print("FIT ", donor, " legacy_mane_top=", AccessoriesScript._mane_top(body, Vector3(0, 2.02, -0.45)), " ", _measure(body))
		for id in ids:
			look.accessory = AccessoriesScript.index_of(StringName(id))
			PonyPaintScript.apply(body, look)
			for view in views:
				cam.global_position = view[1]
				cam.look_at(view[2])
				cam.make_current()
				for k in 8:
					await process_frame
				root.get_texture().get_image().save_png(out.path_join("%s_%s_%s.png" % [id, donor, view[0]]))
		root.remove_child(body)
		body.free()
		await process_frame
	print("HAT_FIT_OK")
	quit(0)




## Her head and mane skinned to the rest pose (the space Accessories' `at` is in), body space:
## the top of each over the middle of her head, and where the head's top is.
func _measure(body: Node3D) -> String:
	var sk: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	var sk_xf: Transform3D = AccessoriesScript._relative(body, sk)
	var head := sk.find_bone("Head")
	var res := {}
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.mesh == null or mi.skin == null or not mi.visible:
			continue
		var n := String(mi.name)
		var kind := "mane" if n.containsn("mane") else ("skull" if n.containsn("head") or n.containsn("ears") else "")
		if kind == "":
			continue
		var bind_xf := {}
		for b in mi.skin.get_bind_count():
			var bone := mi.skin.get_bind_bone(b)
			if bone < 0:
				bone = sk.find_bone(mi.skin.get_bind_name(b))
			bind_xf[b] = sk_xf * sk.get_bone_global_rest(bone) * mi.skin.get_bind_pose(b)
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / maxi(1, verts.size())
			for i in verts.size():
				var p := Vector3.ZERO
				for k in per:
					var w := weights[i * per + k]
					if w > 0.0:
						p += (bind_xf[bones[i * per + k]] as Transform3D) * verts[i] * w
				var key := kind + ("_ear" if n.containsn("ears") else "")
				var cur: Vector3 = res.get(key, Vector3(0, -INF, 0))
				if p.y > cur.y and (absf(p.x) < 0.15 or key == "skull_ear"):
					res[key] = p
				if key == "skull":
					for h in [1.6, 1.7, 1.8, 1.9]:
						if absf(p.y - h) < 0.025:
							var r: Rect2 = res.get("cut%.1f" % h, Rect2(p.x, p.z, 0, 0))
							res["cut%.1f" % h] = r.expand(Vector2(p.x, p.z))
	var head_at := (sk_xf * sk.get_bone_global_rest(head)).origin
	return "head_bone=%s %s" % [head_at, res]
