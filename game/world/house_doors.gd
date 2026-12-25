extends RefCounted
## FRONT DOORS WHERE THE MAP HAS NONE A PONY COULD USE (owner 2026-12-22: "look through door and see
## out outside back"). The town hall's two doorways were open holes, one straight behind the other, so
## you saw the street behind it; they get shut double doors. One cottage's painted door stood only to
## her chin even at the house's new size: a door of her height stands over it. The doors are added to
## the house's own mesh, so they are drawn, batched and solid with it.
##
## Each: the face it is on (+1 looks along the model's +z, -1 along -z), middle x, floor y, wall z, width,
## height, how far the frame stands out, double or not, arched or square. In the model's own units (cm).
const DOORS := {
	"rnl_ogb_1_revamp": [[-1.0, 50.0, 18.0, -204.0, 80.0, 127.0, 9.0, false, true]],
	"rnl_ponyville_townhall_revamped_sfm": [[1.0, 3.0, 40.0, 262.0, 116.0, 162.0, 9.0, true, false],
		[-1.0, 3.0, 40.0, -346.0, 116.0, 162.0, 9.0, true, false]],
}
const WOOD := Color(0.29, 0.12, 0.06)
const LEAF := Color(0.66, 0.40, 0.52)
const LEAF_HALL := Color(0.60, 0.24, 0.22)
const GLASS := Color(0.45, 0.80, 0.95)
const BRASS := Color(0.95, 0.76, 0.30)

static var _mats := {}


## THE SNACK STAND ON A CLOUD: it came from Cloudsdale, and in a Ponyville street its cloud was a gray
## slab lying on the cobbles. The cloud is off and a timber counter stands under the awning instead.
## Its corner, size, how many boards across.
const COUNTER := {"cloudsdale_hotdogstand": [Vector3(-82, 0, -56), Vector3(164, 47, 112), 7]}
## The cloud: every triangle of the first surface wholly under this height and part of the big slab.
const CLOUD_TOP := 52.0
const BOARD := Color(0.62, 0.40, 0.24)


static func add_to(key: String, mesh: ArrayMesh) -> void:
	if COUNTER.has(key):
		_off_the_cloud(mesh, COUNTER[key])
	for d: Array in DOORS.get(key, []):
		_door(mesh, d, LEAF_HALL if key.contains("townhall") else LEAF)


static func _door(mesh: ArrayMesh, d: Array, leaf: Color) -> void:
	var w: float = d[4]
	var h: float = d[5]
	var out: float = d[6]
	var arched: bool = d[8]
	var dark := SurfaceTool.new()
	dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	_slab(dark, d, _outline(w + 14.0, h + 7.0, arched), -14.0, out)
	var lf := SurfaceTool.new()
	lf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var brass := SurfaceTool.new()
	brass.begin(Mesh.PRIMITIVE_TRIANGLES)
	_slab(lf, d, _sill(_outline(w, h, arched), 0.5), 0.0, out + 2.5)
	if bool(d[7]):
		_slab(dark, d, _sill(_box(0.0, 0.0, 2.0, h), 1.0), 0.0, out + 3.2)
		for s: float in [-1.0, 1.0]:
			_slab(dark, d, _box(s * w * 0.25, h * 0.52, w * 0.32, h * 0.38), 0.0, out + 3.2)
			_slab(glass, d, _box(s * w * 0.25, h * 0.55, w * 0.26, h * 0.32), 0.0, out + 4.0)
			_slab(dark, d, _box(s * w * 0.25, h * 0.12, w * 0.32, h * 0.28), 0.0, out + 3.2)
			_slab(lf, d, _box(s * w * 0.25, h * 0.15, w * 0.26, h * 0.22), 0.0, out + 4.0)
			_slab(brass, d, _disc(s * 6.0, h * 0.46, 3.0), 0.0, out + 8.0)
	else:
		for s: float in [-0.25, 0.25]:
			_slab(dark, d, _sill(_box(s * w, 0.0, 1.2, h * 0.86), 1.0), 0.0, out + 2.9)
		_slab(dark, d, _heart(0.0, h * 0.66, w * 0.23), 0.0, out + 3.2)
		_slab(glass, d, _heart(0.0, h * 0.67, w * 0.18), 0.0, out + 4.0)
		_slab(brass, d, _disc(w * 0.36, h * 0.44, 3.4), 0.0, out + 8.0)
	for part: Array in [[dark, WOOD], [lf, leaf], [glass, GLASS], [brass, BRASS]]:
		(part[0] as SurfaceTool).commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(part[1]))


static func _off_the_cloud(mesh: ArrayMesh, c: Array) -> void:
	var a := mesh.surface_get_arrays(0)
	var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var lead := {}
	var top := func(v: Vector3i) -> Vector3i:
		while lead[v] != v:
			v = lead[v]
		return v
	var at := func(i: int) -> Vector3i:
		return Vector3i((pts[idx[i]] * 10.0).round())
	for i in idx.size():
		lead[at.call(i)] = at.call(i)
	for t in range(0, idx.size(), 3):
		var r: Vector3i = top.call(at.call(t))
		for j in [1, 2]:
			lead[top.call(at.call(t + j))] = r
	var low := {}
	for v: Vector3i in lead:
		var r: Vector3i = top.call(v)
		low[r] = mini(int(low.get(r, 99999)), v.y)
	var kept := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if int(low[top.call(at.call(t))]) > 5:
			kept.append_array(idx.slice(t, t + 3))
	a[Mesh.ARRAY_INDEX] = kept
	var mat := mesh.surface_get_material(0)
	mesh.surface_remove(0)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	var from: Vector3 = c[0]
	var size: Vector3 = c[1]
	var dark := SurfaceTool.new()
	dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var board := SurfaceTool.new()
	board.begin(Mesh.PRIMITIVE_TRIANGLES)
	_block(dark, from + Vector3(2, 0, 2), size - Vector3(4, 3, 4))
	_block(board, from + Vector3(-3, size.y - 4.0, -3), Vector3(size.x + 6.0, 4.0, size.z + 6.0))
	var n: int = c[2]
	var w := size.x / n
	for i in n:
		_block(board, from + Vector3(i * w + 1.0, 3.0, 0.0), Vector3(w - 2.0, size.y - 9.0, size.z))
	_block(board, from + Vector3(0, 3.0, 5.0), Vector3(size.x, size.y - 9.0, size.z - 10.0))
	for part: Array in [[dark, WOOD], [board, BOARD]]:
		(part[0] as SurfaceTool).commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(part[1]))


static func _block(st: SurfaceTool, from: Vector3, size: Vector3) -> void:
	for ax in 3:
		for s: float in [0.0, 1.0]:
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			var n := Vector3.ZERO
			u[(ax + 1) % 3] = size[(ax + 1) % 3]
			v[(ax + 2) % 3] = size[(ax + 2) % 3]
			n[ax] = s * 2.0 - 1.0
			var o := from
			o[ax] += size[ax] * s
			_tri(st, o, o + u, o + u + v, n)
			_tri(st, o, o + u + v, o + v, n)


static func _mat(c: Color) -> Material:
	if not _mats.has(c):
		var src := StandardMaterial3D.new()
		src.albedo_color = c
		# (Its own name each, so its own place in line: in one plane the wood and the leaf took turns.)
		src.resource_name = "house_door_" + c.to_html(false)
		_mats[c] = ToonStyler.to_toon(src, ToonStyler.PRESETS[&"prop"])
	return _mats[c]


static func _box(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x - w * 0.5, y), Vector2(x + w * 0.5, y), Vector2(x + w * 0.5, y + h), Vector2(x - w * 0.5, y + h)])


## NOT ALL ON ONE FLOOR: frame, leaf and strips ended in the same plane underneath, and with the lens level with the step their
## places in line were less than the rounding: a brown and a pink patch took turns (motion_book.gd north_walk, 2026-12-25).
static func _sill(shape: PackedVector2Array, up: float) -> PackedVector2Array:
	for i in shape.size():
		if shape[i].y < up:
			shape[i].y = up
	return shape


static func _disc(x: float, y: float, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 10:
		p.append(Vector2(x, y) + Vector2.from_angle(i * TAU / 10.0) * r)
	return p


static func _outline(w: float, h: float, arched: bool) -> PackedVector2Array:
	if not arched:
		return _box(0.0, 0.0, w, h)
	var p := PackedVector2Array([Vector2(-w * 0.5, 0.0), Vector2(w * 0.5, 0.0)])
	var rise := w * 0.42
	for i in 13:
		var a := i * PI / 12.0
		p.append(Vector2(cos(a) * w * 0.5, h - rise + sin(a) * rise))
	return p


static func _heart(x: float, y: float, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 24:
		var a := i * TAU / 24.0
		p.append(Vector2(x, y) + Vector2(pow(sin(a), 3.0) * 16.0, 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) * r / 16.0)
	return p


## `shape` (across, up) pushed out of the wall from `from` to `to`.
static func _slab(st: SurfaceTool, d: Array, shape: PackedVector2Array, from: float, to: float) -> void:
	var side: float = d[0]
	var at := func(q: Vector2, n: float) -> Vector3:
		return Vector3(float(d[1]) + q.x * side, float(d[2]) + q.y, float(d[3]) + n * side)
	var tris := Geometry2D.triangulate_polygon(shape)
	for i in range(0, tris.size(), 3):
		_tri(st, at.call(shape[tris[i]], to), at.call(shape[tris[i + 1]], to), at.call(shape[tris[i + 2]], to), Vector3(0, 0, side))
	var mid := Vector2.ZERO
	for q in shape:
		mid += q / shape.size()
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var e := (b - a).normalized()
		var n := Vector2(e.y, -e.x)
		if n.dot((a + b) * 0.5 - mid) < 0.0:
			n = -n
		var n3 := Vector3(n.x * side, n.y, 0.0)
		_tri(st, at.call(a, from), at.call(b, from), at.call(b, to), n3)
		_tri(st, at.call(a, from), at.call(b, to), at.call(a, to), n3)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
	for v: Vector3 in [a, b, c]:
		st.set_normal(n)
		st.set_uv(Vector2.ZERO)
		st.add_vertex(v)
