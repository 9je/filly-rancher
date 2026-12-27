extends SceneTree
## WHERE A CORD LIES ON HER (world/worn_tag.gd): cuts every pony model's coat with a plane, high behind her neck and low
## on her chest, pulls a cord tight round the cut, and keeps which bones move each bit of it. Runs headless.
##   -- [--dry]   FIT lines, TAGFIT_DONE
const FitScript := preload("res://world/worn_tag_fit.gd")
const DIR := "res://assets/converted/ponies/"
const ROUND := 40
## The cord's own half thickness, and air under it, in her body's space.
const LIES := 0.012
## Spike faces the other way, has no neck to speak of, and is small in his own file.
const SPIKE := "res://assets/models/spike_he/spike.glb"
## The plane, by the neck bone: how far down it goes a metre forward, and where it passes the bone.
const SLOPE := 0.75
const PAST := Vector3(0, 0.03, 0.0)
const SPIKE_PAST := Vector3(0, -0.02, 0.0)
const SPIKE_SLOPE := 0.3
## How far below the cord the card may reach, and half its width.
const REACH := 0.36
const HALF := 0.12


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var all: Resource = FitScript.new()
	var seen := {}
	var paths: Array[String] = []
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".glb.import"):
			paths.append(DIR + f.trim_suffix(".import"))
	paths.append(SPIKE)
	for path in paths:
		var called := path.get_file().get_basename()
		var body := (load(path) as PackedScene).instantiate() as Node3D
		var fit := _fit(body, path == SPIKE)
		body.free()
		if fit.is_empty():
			print("FIT_FAIL ", called)
			continue
		var key: String = var_to_str(fit).md5_text()
		if not seen.has(key):
			seen[key] = all.fits.size()
			all.fits.append(fit)
			print("FIT %d %s knot=%s out=%s down=%s bones=%s" % [seen[key], called, fit.said_knot, fit.said_out, fit.said_down, fit.bones])
			print("  ring ", fit.said)
		all.of[called] = seen[key]
		await process_frame
	print("FIT of ", all.of)
	if not OS.get_cmdline_user_args().has("--dry"):
		for fit: Dictionary in all.fits:
			for k: String in fit.keys():
				if k.begins_with("said"):
					fit.erase(k)
		ResourceSaver.save(all, FitScript.PATH, ResourceSaver.FLAG_COMPRESS)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			DirAccess.make_dir_recursive_absolute(a.substr(9))
			Image.create_empty(16, 9, false, Image.FORMAT_RGB8).save_jpg(a.substr(9) + "/f_0000.jpg")
	print("TAGFIT_DONE")
	quit()


func _to(body: Node3D, n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != body:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _fit(body: Node3D, spike := false) -> Dictionary:
	var sk := body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var on := _to(body, sk)
	var tris: Array = []  # [p0, p1, p2, w0, w1, w2], each w {bone name: weight}
	var binds := {}
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name).to_lower()
		if not ("_bodies_" in nm or "_heads_" in nm or nm == "base_body" or "cape" in nm or "jacket" in nm or "clothes" in nm):
			if nm != "spike_body":
				continue
		var names: Array[String] = []
		var poses: Array[Transform3D] = []
		for b in mi.skin.get_bind_count():
			var bone := mi.skin.get_bind_bone(b)
			if bone < 0:
				bone = sk.find_bone(mi.skin.get_bind_name(b))
			names.append(sk.get_bone_name(bone))
			poses.append(on * sk.get_bone_global_rest(bone) * mi.skin.get_bind_pose(b))
			binds[sk.get_bone_name(bone)] = mi.skin.get_bind_pose(b)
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
				if spike or c.y > 0.3 and c.z < 0.3:
					tris.append([at[ix[t]], at[ix[t + 1]], at[ix[t + 2]], ws[ix[t]], ws[ix[t + 1]], ws[ix[t + 2]]])
	var neck := maxi(sk.find_bone("Neck"), sk.find_bone("DEF_Neck1"))
	var mid := on * sk.get_bone_global_rest(sk.find_bone("Head") if spike else neck).origin + (SPIKE_PAST if spike else PAST)
	var k_ := 0.45 if spike else 1.0
	var face := Vector3.BACK if spike else Vector3.FORWARD
	var fore := (face + Vector3.DOWN * (SPIKE_SLOPE if spike else SLOPE)).normalized()
	var up := Vector3.RIGHT.cross(fore).normalized()
	if up.y < 0.0:
		up = -up
	var segs: Array = []
	for t: Array in tris:
		var d: Array[float] = [(t[0] - mid).dot(up), (t[1] - mid).dot(up), (t[2] - mid).dot(up)]
		var cut: Array = []
		for k in 3:
			var n := (k + 1) % 3
			if (d[k] > 0.0) != (d[n] > 0.0):
				var f := d[k] / (d[k] - d[n])
				cut.append((t[k] as Vector3).lerp(t[n], f))
		if cut.size() == 2:
			segs.append([Vector2((cut[0] - mid).x, (cut[0] - mid).dot(fore)), Vector2((cut[1] - mid).x, (cut[1] - mid).dot(fore))])
	# What hangs together, by shared ends; hers is the piece that goes round the bone.
	var root := {}
	var find := func(k: Vector2i) -> Vector2i:
		while root.get(k, k) != k:
			k = root[k]
		return k
	var key := func(p: Vector2) -> Vector2i: return Vector2i((p * 2000.0).round())
	for s: Array in segs:
		var a: Vector2i = find.call(key.call(s[0]))
		var b: Vector2i = find.call(key.call(s[1]))
		root[a] = b
		if not root.has(b):
			root[b] = b
	var piece := {}
	for s: Array in segs:
		var k: Vector2i = find.call(key.call(s[0]))
		if not piece.has(k):
			piece[k] = PackedVector2Array()
		piece[k].append(s[0])
		piece[k].append(s[1])
	var pts := PackedVector2Array()
	for k: Vector2i in piece:
		var hull := Geometry2D.convex_hull(piece[k])
		var reach := 0.0
		for p in hull:
			reach = maxf(reach, p.length())
		if Geometry2D.is_point_in_polygon(Vector2.ZERO, hull) and reach < 0.6 * k_:
			pts.append_array(piece[k])
	if pts.is_empty():
		for k: Vector2i in piece:
			print("  piece ", Geometry2D.convex_hull(piece[k]))
		return {}
	var hull := Geometry2D.convex_hull(pts)
	var wide := Geometry2D.offset_polygon(hull, LIES * k_, Geometry2D.JOIN_ROUND)[0]
	# Even steps round it, the first at the front.
	var ring := PackedVector2Array()
	var length := 0.0
	for i in wide.size():
		length += wide[i].distance_to(wide[(i + 1) % wide.size()])
	var front := 0.0
	var best := -INF
	var run := 0.0
	for i in wide.size():
		var a := wide[i]
		var b := wide[(i + 1) % wide.size()]
		if (a.x > 0.0) != (b.x > 0.0):
			var f := a.x / (a.x - b.x)
			var y := lerpf(a.y, b.y, f)
			if y > best:
				best = y
				front = run + a.distance_to(b) * f
		run += a.distance_to(b)
	for i in ROUND:
		ring.append(_along(wide, fposmod(front + length * i / ROUND, length)))
	var knot := mid + fore * ring[0].y
	# How her chest falls away under it: the steepest the card can hang and not be in her.
	var lie := -INF
	for t: Array in tris:
		for k in 3:
			var p: Vector3 = t[k]
			if absf(p.x) < HALF * k_ and p.y < knot.y - 0.02 * k_ and p.y > knot.y - REACH * k_ and (p - mid).dot(face) > 0.0:
				lie = maxf(lie, atan2((p - knot).dot(face), knot.y - p.y))
	var bones: Array[String] = []
	var out := {"bones": bones, "poses": [], "at": PackedVector3Array(), "way": PackedVector3Array(), "bone": PackedInt32Array(), "weight": PackedFloat32Array()}
	var said: Array[String] = []
	for p in ring:
		var w3 := mid + Vector3.RIGHT * p.x + fore * p.y
		var w := _weights(tris, w3)
		# Back into the model's own space, as the coat is.
		var m := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
		var n := 0
		for b: String in w:
			if not b in bones:
				bones.append(b)
				out.poses.append(binds[b])
			var x: float = w[b]
			var q: Transform3D = on * sk.get_bone_global_rest(sk.find_bone(b)) * binds[b]
			m = Transform3D(Basis(m.basis.x + q.basis.x * x, m.basis.y + q.basis.y * x, m.basis.z + q.basis.z * x), m.origin + q.origin * x)
			out.bone.append(bones.find(b))
			out.weight.append(x)
			n += 1
		while n < 4:
			out.bone.append(0)
			out.weight.append(0.0)
			n += 1
		out.at.append(m.affine_inverse() * w3)
		out.way.append(m.basis.inverse() * up * k_)
		said.append("(%.3f,%.3f,%.3f)" % [w3.x, w3.y, w3.z])
		if out.at.size() == 1:
			# The knot's own axes: out of her chest, and down along it.
			out["frame"] = m.basis.inverse() * Basis(face.cross(Vector3.UP), Vector3.UP, -face)
			out["to_body"] = m
	out["lie"] = lie
	out["size"] = k_
	out.erase("to_body")
	out["said"] = " ".join(said)
	out["said_knot"] = str(knot)
	out["said_out"] = "round %.3f" % length
	out["said_down"] = "lie %.1f deg" % rad_to_deg(lie)
	return out


func _along(poly: PackedVector2Array, d: float) -> Vector2:
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var l := a.distance_to(b)
		if d <= l:
			return a.lerp(b, d / maxf(l, 1e-6))
		d -= l
	return poly[0]


## The four bones that pull most at the coat nearest `p`.
func _weights(tris: Array, p: Vector3) -> Dictionary:
	var near := INF
	var got := {}
	for t: Array in tris:
		var a: Vector3 = t[0]
		if a.distance_squared_to(p) > 0.09:
			continue
		var c := _closest(p, a, t[1], t[2])
		var d := (a * c.x + (t[1] as Vector3) * c.y + (t[2] as Vector3) * c.z).distance_squared_to(p)
		if d < near:
			near = d
			got = {}
			for k in 3:
				for b: String in t[3 + k]:
					got[b] = got.get(b, 0.0) + t[3 + k][b] * c[k]
	var order := got.keys()
	order.sort_custom(func(x: String, y: String) -> bool: return got[x] > got[y])
	var out := {}
	var sum := 0.0
	for b: String in order.slice(0, 4):
		if got[b] > 0.01:
			out[b] = got[b]
			sum += got[b]
	for b: String in out:
		out[b] /= sum
	return out


## Barycentric place of the closest point of a triangle.
func _closest(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var n := (b - a).cross(c - a)
	var area := n.length_squared()
	if area < 1e-14:
		return Vector3(1, 0, 0)
	var u := n.dot((c - b).cross(p - b)) / area
	var v := n.dot((a - c).cross(p - c)) / area
	var w := 1.0 - u - v
	if u >= 0.0 and v >= 0.0 and w >= 0.0:
		return Vector3(u, v, w)
	var best := Vector3(1, 0, 0)
	var near := INF
	for e: Array in [[a, b, 0, 1], [b, c, 1, 2], [c, a, 2, 0]]:
		var q := Geometry3D.get_closest_point_to_segment(p, e[0], e[1])
		var d := q.distance_squared_to(p)
		if d < near:
			near = d
			var k: float = q.distance_to(e[0]) / maxf((e[1] as Vector3).distance_to(e[0]), 1e-9)
			best = Vector3.ZERO
			best[e[2]] = 1.0 - k
			best[e[3]] = k
	return best
