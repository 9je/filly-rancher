extends SceneTree
## FLUTTERBAT'S OWN THINGS (world/flutterbat.gd), made once and kept in assets/models/finds: her wings (open, and as a blend shape
## shut round her), the stripes inside her ears (cut out of her own ear's skin), her irises.  tools/bin/godot-4.7.2 --headless
## --path game -s res://scenes/test/bake_flutterbat.gd   BAKE_DONE
const Bat := preload("res://world/flutterbat.gd")
const ROOT := Bat.ROOT
## Open: where each finger begins and ends, from the one along her side to the leading one.
const FROM: Array[Vector3] = [Vector3(0.1, 1.06, 0.05), Vector3(0.34, 1.24, -0.12), Vector3(0.6, 1.42, -0.26), Vector3(0.62, 1.44, -0.28), Vector3(0.64, 1.45, -0.3)]
const TO: Array[Vector3] = [Vector3(0.16, 1.02, 0.5), Vector3(0.62, 1.1, 0.78), Vector3(1.08, 1.22, 0.7), Vector3(1.42, 1.38, 0.34), Vector3(1.55, 1.62, -0.22)]
const STEPS := 6
const LONG := 9



func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var her := StageActor.spawn(root, &"fluttershy", Vector3.ZERO)
	await process_frame
	var body := her.body.find_child("Base_Body", true, false) as MeshInstance3D
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		print("BAKE wing ", ResourceSaver.save(wing(s), "%swing_%s.res" % [Bat.DIR, side], ResourceSaver.FLAG_COMPRESS))
		print("BAKE ear ", ResourceSaver.save(_lay_stripes(body, s), "%sear_%s.res" % [Bat.DIR, side], ResourceSaver.FLAG_COMPRESS))
	var iris := her.body.find_child("Base_Iris_L", true, false) as MeshInstance3D
	var m := iris.get_active_material(0)
	print("BAKE iris ", ResourceSaver.save(_red(m.get(Bat.iris_slot(m)) as Texture2D), Bat.DIR + "iris.res", ResourceSaver.FLAG_COMPRESS))
	print("BAKE_DONE")
	quit(0)


## A place on the wing: `u` 0 at her back to 1 at the leading finger, `v` 0 at the arm to 1 at the edge, which is drawn in between the fingers.
func _open(u: float, v: float) -> Vector3:
	var f := u * 4.0
	var i := mini(int(f), 3)
	var t := f - i
	var a := FROM[i].lerp(FROM[i + 1], t)
	var b := TO[i].lerp(TO[i + 1], t)
	var p := a.lerp(b, v * _reach(t, 0.24))
	# (Filled by the air.)
	return p + Vector3(0, 0.09 * sin(PI * v) * sin(PI * t), 0) + Vector3(0, 0.1 * sin(PI * v * 0.8), 0)


func _reach(t: float, deep: float) -> float:
	return 1.0 - deep * pow(sin(PI * t), 0.75)


## The same place when they are round her: from her back (0) to the middle of her chest (1), from her neck to past her hind legs.
func _shut(u: float, v: float, s: float) -> Vector3:
	var f := u * 4.0
	var t := f - minf(floorf(f), 3.0)
	var down := v * _reach(t, 0.13)
	# (The leading fingers are the long ones: two points at the top, once she hangs.)
	var z := lerpf(-0.35 - 0.03 * u, 0.5 + 0.2 * smoothstep(0.45, 1.0, u), down)
	var k := inverse_lerp(-0.38, 0.62, z)
	var wide := _shape([0.3, 0.385, 0.395, 0.36, 0.3, 0.22, 0.17], k)
	var deep := _shape([0.31, 0.43, 0.46, 0.43, 0.36, 0.27, 0.2], k)
	var mid := _shape([0.9, 0.82, 0.79, 0.8, 0.83, 0.87, 0.9], k)
	var a := lerpf(deg_to_rad(6.0), deg_to_rad(184.0 if s > 0.0 else 179.0), u)
	# (Taut from rib to rib, and one side over the other in front.)
	var r := 1.0 - 0.05 * sin(PI * t) + (0.045 * smoothstep(0.8, 1.0, u) if s > 0.0 else 0.0)
	return Vector3(sin(a) * wide * r, mid + cos(a) * deep * r, z)


func _shape(at: Array, k: float) -> float:
	var f := clampf(k, 0.0, 1.0) * (at.size() - 1)
	var i := mini(int(f), at.size() - 2)
	return lerpf(at[i], at[i + 1], smoothstep(0.0, 1.0, f - i) * 0.5 + (f - i) * 0.5)


func wing(s: float) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_blend_shape("round_her")
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var pair := []
	for shut: bool in [false, true]:
		var at := func(u: float, v: float) -> Vector3:
			var p := _shut(u, v, s) if shut else _open(u, v)
			return (p - ROOT) * Vector3(s, 1, 1)
		var skin := [PackedVector3Array(), PackedVector3Array(), PackedInt32Array()]
		var wide := STEPS * 4
		# (Two sides, 1.6 cm apart.)
		for side: float in [1.0, -1.0]:
			var base: int = skin[0].size()
			for i in wide + 1:
				for j in LONG + 1:
					var u := float(i) / wide
					var v := lerpf(0.015, 1.0, float(j) / LONG)
					var p: Vector3 = at.call(u, v)
					var du: Vector3 = at.call(minf(u + 0.01, 1.0), v) - at.call(maxf(u - 0.01, 0.0), v)
					var dv: Vector3 = at.call(u, minf(v + 0.02, 1.0)) - at.call(u, v - 0.012)
					var out := du.cross(dv).normalized() * -s * side
					skin[0].append(p + out * 0.008)
					skin[1].append(out)
			for i in wide:
				for j in LONG:
					var q := base + i * (LONG + 1) + j
					var r := q + LONG + 1
					var turn := (s > 0.0) != (side > 0.0)
					skin[2].append_array([q, r, r + 1, q, r + 1, q + 1] if not turn else [q, r + 1, r, q, q + 1, r + 1])
		# Its edges, closed.
		var n := (wide + 1) * (LONG + 1)
		for i in wide:
			var a := i * (LONG + 1) + LONG
			var b := a + LONG + 1
			skin[2].append_array([a, b, b + n, a, b + n, a + n, a, b + n, b, a, a + n, b + n])
		var ribs := [PackedVector3Array(), PackedVector3Array(), PackedInt32Array()]
		for f in 5:
			_tube(ribs, range(LONG + 1).map(func(j: int) -> Vector3: return at.call(f / 4.0, lerpf(0.0, 1.0, float(j) / LONG))), 0.021 if f != 0 else 0.013, 0.008)
		_tube(ribs, range(9).map(func(j: int) -> Vector3: return at.call(j / 8.0 * 0.5 if not shut else j / 8.0, 0.0)), 0.026, 0.021)
		_ball(ribs, at.call(0.5, 0.0), 0.032)
		pair.append([skin, ribs])
	for part in 2:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pair[0][part][0]
		arrays[Mesh.ARRAY_NORMAL] = pair[0][part][1]
		arrays[Mesh.ARRAY_INDEX] = pair[0][part][2]
		var to := []
		to.resize(3)
		to[0] = pair[1][part][0]
		to[1] = pair[1][part][1]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [to])
	return mesh


func _tube(into: Array, along: Array, thick: float, thin: float) -> void:
	const SIDES := 6
	var base: int = into[0].size()
	for i in along.size():
		var way: Vector3 = (along[mini(i + 1, along.size() - 1)] - along[maxi(i - 1, 0)]).normalized()
		var x := way.cross(Vector3(0.3, 0.2, 1.0).normalized()).normalized() if absf(way.z) < 0.9 else way.cross(Vector3.UP).normalized()
		var y := x.cross(way)
		var r := lerpf(thick, thin, float(i) / (along.size() - 1))
		for k in SIDES:
			var out := x * cos(TAU * k / SIDES) + y * sin(TAU * k / SIDES)
			into[0].append(along[i] + out * r)
			into[1].append(out)
	for i in along.size() - 1:
		for k in SIDES:
			var a := base + i * SIDES + k
			var b := base + i * SIDES + (k + 1) % SIDES
			into[2].append_array([a, b, b + SIDES, a, b + SIDES, a + SIDES])


## (Where the fingers come together.)
func _ball(into: Array, at: Vector3, r: float) -> void:
	const N := 8
	var base: int = into[0].size()
	for j in N + 1:
		for k in N:
			var out := Vector3(sin(PI * j / N) * cos(TAU * k / N), cos(PI * j / N), sin(PI * j / N) * sin(TAU * k / N))
			into[0].append(at + out * r)
			into[1].append(out)
	for j in N:
		for k in N:
			var a := base + j * N + k
			var b := base + j * N + (k + 1) % N
			into[2].append_array([a, b + N, b, a, a + N, b + N])


## Bars across the cup of her ear: the height of each, and how far in and out it goes.
const BARS: Array[Vector3] = [Vector3(1.695, 0.3, 0.37), Vector3(1.745, 0.294, 0.388), Vector3(1.795, 0.291, 0.394), Vector3(1.845, 0.291, 0.394),
	Vector3(1.895, 0.294, 0.386), Vector3(1.94, 0.3, 0.37)]
const BAR := 0.013


## Cut out of the skin of her own ear, 4 mm before it, as she stands at rest.
func _lay_stripes(body: MeshInstance3D, s: float) -> ArrayMesh:
	var a := body.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, index.size(), 3):
		var p := v[index[t]]
		if p.x * s < 0.25 or p.y < 1.64 or p.y > 2.0 or p.z < -0.26 or n[index[t]].z > -0.15:
			continue
		for bar: Vector3 in BARS:
			var cut := []
			for k in 3:
				cut.append([v[index[t + k]], n[index[t + k]]])
			for side: Array in [[Vector3.UP, bar.x - BAR], [Vector3.DOWN, -bar.x - BAR], [Vector3(s, 0, 0), bar.y], [Vector3(-s, 0, 0), -bar.z]]:
				cut = _cut(cut, side[0], side[1])
			for k in range(1, cut.size() - 1):
				for e: Array in [cut[0], cut[k], cut[k + 1]]:
					st.set_normal(e[1])
					st.add_vertex(e[0] + (e[1] as Vector3) * 0.004)
	return st.commit()


## What of a flat piece is past `least` along `way`.
func _cut(from: Array, way: Vector3, least: float) -> Array:
	var out := []
	for i in from.size():
		var a: Array = from[i]
		var b: Array = from[(i + 1) % from.size()]
		var da := way.dot(a[0]) - least
		var db := way.dot(b[0]) - least
		if da >= 0.0:
			out.append(a)
		if (da >= 0.0) != (db >= 0.0):
			var t := da / (da - db)
			out.append([(a[0] as Vector3).lerp(b[0], t), (a[1] as Vector3).lerp(b[1], t).normalized()])
	return out


## Red at the top to pink at the bottom; what is dark in it (the pupil, the rim) and what is white stays.
func _red(tex: Texture2D) -> ImageTexture:
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	while img.get_width() > 512:
		img.shrink_x2()
	img.clear_mipmaps()
	var h := img.get_height()
	for y in h:
		var tone := Color("c8243c").lerp(Color("f6a3ae"), smoothstep(0.3, 0.75, float(y) / h))
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.s > 0.15:
				img.set_pixel(x, y, Color(tone.r * minf(c.v * 1.15, 1.0), tone.g * c.v, tone.b * c.v, c.a))
	# (The small copies too, or they are blue again from three steps off.)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
