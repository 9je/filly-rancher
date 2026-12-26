extends SceneTree
## NIGHTMARE MOON'S STATUE (world/show_finds.gd; "Luna Eclipsed"): Luna as the gala has her (world/gala_folk.gd), reared up with her
## wings out, one piece, in stone. Nothing is modeled here.
##   godot --headless --path game -s res://scenes/test/bake_nightmare.gd   ->  assets/models/finds/nightmare.res   NIGHTMARE_BAKED
const OUT := "res://assets/models/finds/"
const GalaFolk := preload("res://world/gala_folk.gd")
## What is left out, and how many triangles any one piece may keep.
const MOST := 1300
## A tone by what it is: coat, hair, line, armor.
const TONES := {"hair": 0.62, "line": 0.3, "armor": 1.35, "eye": 1.7, "coat": 1.0}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var a := GalaFolk.actor(root, "luna", Vector3.ZERO)
	await process_frame
	a.life.set(&"active", false)
	a.scale = Vector3.ONE
	PonyWings.set_spread(a.body, true)
	for m in a.body.find_children("*", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = false
	a.clip(&"rear", 0.0)
	a.anim.speed_scale = 0.0
	a.anim.seek(0.45 * a.anim.get_animation(&"rear").length, true)
	a.acting.set_process(false)
	a.acting.set("_now", {&"MouthGrin": 0.5, &"JawOpen": 0.12, &"Angry": 1.0, &"AngryBrows": 1.0, &"LidLowerer": 0.3})
	a.acting.call("_write")
	await process_frame
	var st := {}
	var tris := 0
	for mi: MeshInstance3D in a.body.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var part := String(mi.name).to_lower() + " " + String(mi.get_parent().name).to_lower()
		for i in mi.mesh.get_surface_count():
			var was := mi.mesh.surface_get_material(i)
			var what := part + " " + (String(was.resource_name).to_lower() if was != null else "")
			if what.contains("transparent") or what.contains("shade") or what.contains("tongue"):
				continue
			var tone := "coat"
			if what.contains("eyeball") or what.contains("iris") or what.contains("pupil"):
				tone = "eye"
			elif what.contains("lash") or what.contains("brow") or what.contains("line") or what.contains("mouth"):
				tone = "line"
			elif what.contains("crown") or what.contains("collar"):
				tone = "armor"
			elif what.contains("mane") or what.contains("tail") or what.contains("hair"):
				tone = "hair"
			var arr := _posed(mi, i)
			var n: int = (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			tris += n
			print("  %s -> %s %d" % [what, tone, n])
			var one := ArrayMesh.new()
			one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			if not st.has(tone):
				st[tone] = SurfaceTool.new()
				(st[tone] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
			(st[tone] as SurfaceTool).append_from(one, 0, Transform3D.IDENTITY)
	var out := ArrayMesh.new()
	for tone: String in st:
		(st[tone] as SurfaceTool).commit(out)
		out.surface_set_name(out.get_surface_count() - 1, tone)
	ResourceSaver.save(out, OUT + "nightmare.res", ResourceSaver.FLAG_COMPRESS)
	print("NIGHTMARE_BAKED %d triangles %s" % [tris, out.get_aabb()])
	quit(0)


func _posed(mi: MeshInstance3D, s: int) -> Array:
	var arr := mi.mesh.surface_get_arrays(s)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var am := mi.mesh as ArrayMesh
	if am != null and am.get_blend_shape_count() > 0:
		var shapes := am.surface_get_blend_shape_arrays(s)
		var v0 := v.duplicate()
		for b in shapes.size():
			var w := mi.get_blend_shape_value(b)
			if absf(w) > 0.001:
				var bv: PackedVector3Array = shapes[b][Mesh.ARRAY_VERTEX]
				for k in v.size():
					v[k] += (bv[k] - v0[k]) * w
	if mi.skin != null and arr[Mesh.ARRAY_BONES] != null:
		var sk := mi.get_node(mi.skeleton) as Skeleton3D
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var wts: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / v.size()
		var xf: Array[Transform3D] = []
		for i in mi.skin.get_bind_count():
			var bone := mi.skin.get_bind_bone(i)
			if bone < 0:
				bone = sk.find_bone(mi.skin.get_bind_name(i))
			xf.append(sk.global_transform * sk.get_bone_global_pose(bone) * mi.skin.get_bind_pose(i))
		for k in v.size():
			var p := Vector3.ZERO
			var q := Vector3.ZERO
			var sum := 0.0
			for j in per:
				var w := wts[k * per + j]
				if w > 0.0:
					p += xf[bones[k * per + j]] * v[k] * w
					q += xf[bones[k * per + j]].basis * n[k] * w
					sum += w
			v[k] = p / maxf(sum, 0.0001)
			n[k] = q.normalized()
	else:
		for k in v.size():
			v[k] = mi.global_transform * v[k]
			n[k] = (mi.global_basis * n[k]).normalized()
	var a2 := []
	a2.resize(Mesh.ARRAY_MAX)
	a2[Mesh.ARRAY_VERTEX] = v
	a2[Mesh.ARRAY_NORMAL] = n
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	a2[Mesh.ARRAY_INDEX] = ix
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a2)
	im.generate_lods(60.0, 25.0, [])
	for l in im.get_surface_lod_count(0):
		if ix.size() <= MOST * 3:
			break
		ix = im.get_surface_lod_indices(0, l)
	a2[Mesh.ARRAY_INDEX] = ix
	return a2
