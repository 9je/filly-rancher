extends SceneTree
## WHERE A NUMBER LIES ON HER FLANK (world/flank_number.gd): a small square laid on every pony model's coat from the side, low on
## both hips, and which bones move each corner of it. Runs headless.   NUMBERS_DONE
const FitScript := preload("res://world/flank_number.gd")
const DIR := "res://assets/converted/ponies/"
## Its middle in her body's space (she faces -z), its width, and the air under it.
const UP := 0.80
## (This far back along her, from her middle to her rump: clear of the saddlebags.)
const BACK := 0.6
## (Bodies of the other kind have folded wings over that: a little further.)
const BACK_OTHER := 0.58
const WIDE := 0.20
const LIES := 0.012


func _initialize() -> void:
	var all: Resource = FitScript.new()
	var seen := {}
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with(".glb.import"):
			continue
		var called := f.trim_suffix(".glb.import")
		var body := (load(DIR + called + ".glb") as PackedScene).instantiate() as Node3D
		var fit := _fit(body)
		body.free()
		if fit.is_empty():
			print("NO_FIT ", called)
			continue
		var key: String = var_to_str(fit).md5_text()
		if not seen.has(key):
			seen[key] = all.fits.size()
			all.fits.append(fit)
			print("FIT %d %s bones %s x %s" % [seen[key], called, fit.bones, fit.at[0]])
		all.of[called] = seen[key]
	print("OF ", all.of)
	print("SAVED ", ResourceSaver.save(all, FitScript.PATH, ResourceSaver.FLAG_COMPRESS))
	print("NUMBERS_DONE")
	quit()


func _to(body: Node3D, n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != body:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _fit(body: Node3D) -> Dictionary:
	var sk := body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var on := _to(body, sk)
	var tris: Array = []
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name).to_lower()
		if not ("_bodies_" in nm or nm == "base_body") or mi.skin == null:
			continue
		var names: Array[String] = []
		var poses: Array[Transform3D] = []
		for b in mi.skin.get_bind_count():
			var bone := mi.skin.get_bind_bone(b)
			if bone < 0:
				bone = sk.find_bone(mi.skin.get_bind_name(b))
			names.append(sk.get_bone_name(bone))
			poses.append(on * sk.get_bone_global_rest(bone) * mi.skin.get_bind_pose(b))
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bn: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var wt: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var per := bn.size() / v.size()
			var at := PackedVector3Array()
			var ws: Array[Dictionary] = []
			for i in v.size():
				var p := Vector3.ZERO
				var w := {}
				for k in per:
					var x := wt[i * per + k]
					if x > 0.001:
						p += poses[bn[i * per + k]] * v[i] * x
						w[names[bn[i * per + k]]] = w.get(names[bn[i * per + k]], 0.0) + x
				at.append(p)
				ws.append(w)
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for t in range(0, ix.size(), 3):
				var c := (at[ix[t]] + at[ix[t + 1]] + at[ix[t + 2]]) / 3.0
				if c.z > 0.0 and c.y > 0.4:
					tris.append([at[ix[t]], at[ix[t + 1]], at[ix[t + 2]], ws[ix[t]], ws[ix[t + 1]], ws[ix[t + 2]]])
	var rump := 0.0
	for t: Array in tris:
		rump = maxf(rump, (t[0] as Vector3).z)
	if rump <= 0.0:
		return {}
	var gaps := 0.0
	var bones: Array[String] = []
	var out := {"at": PackedVector3Array(), "up": PackedVector3Array(), "by": PackedInt32Array(), "how": PackedFloat32Array()}
	var n: int = FitScript.N
	for side: float in [1.0, -1.0]:
		for j in n:
			for i in n:
				var y := (UP + WIDE * (0.5 - j / (n - 1.0)))
				var z := (rump * (BACK_OTHER if sk.find_bone("DEF_Hip") >= 0 else BACK) - side * WIDE * (i / (n - 1.0) - 0.5))
				var best := -INF
				var w := {}
				var up := Vector3.RIGHT * side
				for t: Array in tris:
					var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(side * 2.0, y, z), Vector3(-side, 0, 0), t[0], t[1], t[2])
					if hit != null and (hit as Vector3).x * side > maxf(best, 0.0):
						best = (hit as Vector3).x * side
						var b := Geometry3D.get_triangle_barycentric_coords(hit, t[0], t[1], t[2])
						w = {}
						for k in 3:
							for name: String in t[3 + k]:
								w[name] = w.get(name, 0.0) + float(t[3 + k][name]) * b[k]
						up = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
						up = up if up.x * side > 0.0 else -up
				if best == -INF:
					# (Past the edge of this mesh, where her leg's begins: the nearest of it.)
					var near := INF
					for t: Array in tris:
						for k in 3:
							var q: Vector3 = t[k]
							var d := Vector2(q.y - y, q.z - z).length() + (0.0 if q.x * side > 0.09 else 9.0)
							if d < near:
								near = d
								best = q.x * side
								w = t[3 + k]
					gaps = maxf(gaps, near)
				var p := Vector3(best * side, y, z) + up * LIES
				out.at.append(on.affine_inverse() * p)
				out.up.append((on.basis.inverse() * up).normalized())
				var ks := w.keys()
				ks.sort_custom(func(a: String, b: String) -> bool: return w[a] > w[b])
				ks.resize(4)
				var sum := 0.0
				for k: Variant in ks:
					sum += float(w[k]) if k != null else 0.0
				for k: Variant in ks:
					if k == null:
						out.by.append(0)
						out.how.append(0.0)
						continue
					if not bones.has(k):
						bones.append(k)
					out.by.append(bones.find(k))
					out.how.append(float(w[k]) / sum)
	out["bones"] = bones
	var xs := ""
	for k in n * n:
		xs += "%.3f " % absf((on * out.at[k]).x)
	print("  widest gap %.3f, out %s" % [gaps, xs])
	return out

