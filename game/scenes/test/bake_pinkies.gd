extends SceneTree
## THE COPIES (world/pinkie_crowd.gd): Pinkie Pie's own model, set in a pose, with a face on, and made light enough for two
## dozen of her (46,000 triangles come down to about 7,500). Nothing is modeled here; her materials are put on in the game.
##   godot --headless --path game -s res://scenes/test/bake_pinkies.gd   ->  assets/models/pinkies/*.res   PINKIES_BAKED
const OUT := "res://assets/models/pinkies/"
## pose: [clip, how far through it, face, her head turned (degrees, to her left), tipped up]
const POSES := {
	&"up": ["hop", 0.42, &"grin", 0.0, 0.0],
	&"down": ["hop", 0.88, &"happy", 0.0, 0.0],
	&"run_a": ["gallop", 0.15, &"grin", 0.0, 0.0],
	&"run_b": ["gallop", 0.6, &"grin", 0.0, 0.0],
	&"fly": ["struggle", 0.3, &"laugh", 0.0, 0.0],
	&"stand": ["idle", 0.2, &"happy", 0.0, 0.0],
	&"what": ["idle", 0.2, &"gasp", 0.0, 0.0],
	&"sit": ["sit", 0.3, &"deadpan_warm", 0.0, 0.0],
	&"sit_tense": ["sit", 0.3, &"worried", 0.0, 4.0],
	&"sit_left": ["sit", 0.3, &"happy", 78.0, 6.0],
	&"sit_right": ["sit", 0.3, &"happy", -78.0, 6.0],
	&"sit_up": ["sit", 0.3, &"gasp", 0.0, 42.0],
	&"sit_giggle": ["sit", 0.3, &"laugh", 0.0, 12.0],
	# All air: the middle of her blown up to a ball, her legs down to stubs (round_up).
	&"round": ["idle", 0.2, &"grin", 0.0, 10.0],
	&"round_shut": ["idle", 0.2, &"laugh", 0.0, 10.0],
}
## The ball: its middle and how big.
const BALL := Vector3(0, 1.0, 0.12)
const BALL_R := 0.86
## Triangles kept, by what the piece is.
const KEEP := {"body": 1500, "ears": 260, "eyebrow": 160, "head:body": 1900, "head:eyeball_r": 100, "head:eyeball_l": 100, "head:teeth": 420,
	"head:eyelashes": 520, "hooves": 260, "tongue": 120, "mane": 1700, "tail": 700}
const NODES := {"bodies": "body", "ears": "ears", "eyebrows": "eyebrow", "heads": "head", "hooves": "hooves", "tongues": "tongue", "manes": "mane", "tails": "tail"}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for pose: StringName in POSES:
		var p: Array = POSES[pose]
		var a := StageActor.spawn(root, &"pinkiepie", Vector3.ZERO)
		await process_frame
		a.life.set(&"active", false)
		for m in a.body.find_children("*", "SkeletonModifier3D", true, false):
			(m as SkeletonModifier3D).active = false
		a.clip(p[0], 0.0)
		a.anim.speed_scale = 0.0
		a.anim.seek(float(p[1]) * a.anim.get_animation(p[0]).length, true)
		a.acting.set_process(false)
		a.acting.set("_now", (PonyActing.FACES[p[2]] as Dictionary).duplicate())
		a.acting.call("_write")
		var sk := a.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		_turn(sk, float(p[3]), float(p[4]))
		_round = String(pose).begins_with("round")
		var out := ArrayMesh.new()
		var tris := 0
		for mi: MeshInstance3D in a.body.find_children("*", "MeshInstance3D", true, false):
			var kind := ""
			for k: String in NODES:
				if String(mi.name).contains("_" + k + "_") or String(mi.name).begins_with(k + "_"):
					kind = NODES[k]
			if kind == "" or not mi.visible:
				continue
			for i in mi.mesh.get_surface_count():
				var id := kind
				if kind == "head":
					id = "head:" + String(mi.mesh.surface_get_material(i).resource_name)
				tris += _piece(out, mi, i, sk, id)
		ResourceSaver.save(out, OUT + pose + ".res", ResourceSaver.FLAG_COMPRESS)
		var b := out.get_aabb()
		print("PINKIE %-11s %d pieces %d triangles, from %s to %s" % [pose, out.get_surface_count(), tris, b.position.snapped(Vector3.ONE * 0.01), b.end.snapped(Vector3.ONE * 0.01)])
		a.free()
	_shadow()
	print("PINKIES_BAKED")
	quit(0)


## A balloon of her: a ball where her middle was. What stuck out of it (legs) still does, a quarter as far; her head sits
## deeper in it.
func _round_up(v: PackedVector3Array, n: PackedVector3Array, id: String) -> void:
	for k in v.size():
		if id in ["body", "hooves"]:
			var d := v[k] - BALL
			var r := d.length()
			var u := d / maxf(r, 0.001)
			var under := smoothstep(0.45, 0.95, r) * (0.0 if u.y > -0.2 else 1.0)
			v[k] = BALL + u * (BALL_R + under * 0.26)
			n[k] = n[k].lerp(u, 0.85 * (1.0 - under)).normalized()
		elif id == "tail":
			v[k] += Vector3(0, 0.1, 0.28)
		else:
			v[k] += Vector3(0, -0.12, -0.12)
			# Her curls lie on the ball, and not in it.
			var e := v[k] - BALL
			if "mane" in id and e.length() < BALL_R + 0.05:
				v[k] = BALL + e.normalized() * (BALL_R + 0.05 + 0.25 * e.length() / BALL_R * 0.4)


var _round := false


## What throws the shadow of any of them: one plain piece.
func _shadow() -> void:
	var from := load(OUT + "stand.res") as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in from.get_surface_count():
		if from.surface_get_name(i).get_slice("|", 0) in ["body", "head:body", "mane", "tail"]:
			st.append_from(from, i, Transform3D.IDENTITY)
	var arr := st.commit_to_arrays()
	for k in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV]:
		arr[k] = null
	var im := ArrayMesh.new()
	im.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	ResourceSaver.save(im, OUT + "shade.res", ResourceSaver.FLAG_COMPRESS)


func _turn(sk: Skeleton3D, yaw: float, up: float) -> void:
	if yaw == 0.0 and up == 0.0:
		return
	for e: Array in [["Neck", 0.4], ["Head", 0.6]]:
		for i in sk.get_bone_count():
			if sk.get_bone_name(i) in [e[0], "DEF_" + e[0], "DEF-" + e[0]]:
				var gp := sk.get_bone_global_pose(i)
				var inv := sk.global_basis.inverse()
				gp.basis = Basis((inv * Vector3.UP).normalized(), deg_to_rad(yaw * float(e[1]))) * Basis((inv * Vector3.RIGHT).normalized(), deg_to_rad(up * float(e[1]))) * gp.basis
				sk.set_bone_global_pose(i, gp)
				break


## One surface of her, blended, skinned, thinned out and put into `out`. Triangles kept.
func _piece(out: ArrayMesh, mi: MeshInstance3D, s: int, sk: Skeleton3D, id: String) -> int:
	var arr := mi.mesh.surface_get_arrays(s)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var am := mi.mesh as ArrayMesh
	if am.get_blend_shape_count() > 0:
		var shapes := am.surface_get_blend_shape_arrays(s)
		var v0 := v.duplicate()
		var n0 := n.duplicate()
		for b in shapes.size():
			var w := mi.get_blend_shape_value(b)
			if absf(w) < 0.001:
				continue
			var bv: PackedVector3Array = shapes[b][Mesh.ARRAY_VERTEX]
			var bn: PackedVector3Array = shapes[b][Mesh.ARRAY_NORMAL]
			for k in v.size():
				v[k] += (bv[k] - v0[k]) * w
				n[k] += (bn[k] - n0[k]) * w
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
	if _round:
		_round_up(v, n, id)
	var a2 := []
	a2.resize(Mesh.ARRAY_MAX)
	a2[Mesh.ARRAY_VERTEX] = v
	a2[Mesh.ARRAY_NORMAL] = n
	a2[Mesh.ARRAY_TEX_UV] = arr[Mesh.ARRAY_TEX_UV]
	a2[Mesh.ARRAY_INDEX] = arr[Mesh.ARRAY_INDEX]
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a2)
	im.generate_lods(60.0, 25.0, [])
	var ix: PackedInt32Array = a2[Mesh.ARRAY_INDEX]
	var want: int = int(KEEP.get(id, 400)) * 3
	for l in im.get_surface_lod_count(0):
		var li := im.get_surface_lod_indices(0, l)
		if ix.size() <= want * 1.2:
			break
		if li.size() >= want * 0.55 or ix.size() > want * 3:
			ix = li
	# Only the corners still used.
	var at := {}
	var ov := PackedVector3Array()
	var on := PackedVector3Array()
	var ou := PackedVector2Array()
	var oi := PackedInt32Array()
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	for i in ix:
		if not at.has(i):
			at[i] = ov.size()
			ov.append(v[i])
			on.append(n[i])
			ou.append(uv[i])
		oi.append(at[i])
	var fin := []
	fin.resize(Mesh.ARRAY_MAX)
	fin[Mesh.ARRAY_VERTEX] = ov
	fin[Mesh.ARRAY_NORMAL] = on
	fin[Mesh.ARRAY_TEX_UV] = ou
	fin[Mesh.ARRAY_INDEX] = oi
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fin)
	out.surface_set_name(out.get_surface_count() - 1, "%s|%s#%d" % [id, mi.name, s])
	return oi.size() / 3
