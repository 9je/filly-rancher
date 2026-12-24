extends MeshInstance3D
## WRITING IN THE SAND, lying on the sand as it is: every corner of every letter at the ground's own height (owner
## 2026-12-24, "Moondancer's name in sand is glitched": it was one flat card, and the bumps came up through it).

const MenuStyleScript := preload("res://ui/menu_style.gd")
const LIFT := 0.035
const COLOR := Color(0.36, 0.20, 0.13, 0.9)

## As Label3D's, so that it fades as one does.
var modulate := COLOR:
	set(c):
		modulate = c
		if _mat != null:
			_mat.albedo_color = c
			visible = c.a > 0.01
var _mat: StandardMaterial3D


## `text` with letters `h` metres high, its middle at `at` (x, z), read by somepony who looks out to sea.
## `ground`: func(x, z) -> height; this node stands at the parent's origin.
func write(text: String, h: float, at: Vector2, ground: Callable) -> void:
	var v := letters(text)
	for i in v.size():
		v[i] *= h / 60.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, v.size(), 3):
		_lay(st, v[i], v[i + 1], v[i + 2], at, ground, 0)
	mesh = st.commit()
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.albedo_color = modulate
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A long triangle bridges a dip: halved till no side is over 0.2 m.
func _lay(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, at: Vector2, ground: Callable, deep: int) -> void:
	var ab := a.distance_to(b)
	var bc := b.distance_to(c)
	var ca := c.distance_to(a)
	var most := maxf(ab, maxf(bc, ca))
	if most > 0.2 and deep < 8:
		if ab == most:
			_lay(st, a, (a + b) * 0.5, c, at, ground, deep + 1)
			_lay(st, (a + b) * 0.5, b, c, at, ground, deep + 1)
		elif bc == most:
			_lay(st, a, b, (b + c) * 0.5, at, ground, deep + 1)
			_lay(st, a, (b + c) * 0.5, c, at, ground, deep + 1)
		else:
			_lay(st, a, b, (c + a) * 0.5, at, ground, deep + 1)
			_lay(st, (c + a) * 0.5, b, c, at, ground, deep + 1)
		return
	for p: Vector3 in [a, b, c]:
		var x := at.x - p.x
		var z := at.y + p.y
		st.add_vertex(Vector3(x, float(ground.call(x, z)) + LIFT, z))


const SIZE := 96
## Each letter once: its triangles, in the font's own pixels.
static var _cut := {}


## The letters of `text` as triangles, its middle at 0. Not a TextMesh: that leaves out every letter whose outline
## crosses itself, and in this font "a", "d", "n" and "q" do ("Moondancer" lay there as "Moo   cer").
static func letters(text: String) -> PackedVector3Array:
	var font := MenuStyleScript.title_font()
	var out := PackedVector3Array()
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	for i in text.length():
		var x := font.get_string_size(text.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x - wide * 0.5
		for p in _letter(font, text.unicode_at(i)):
			out.append(Vector3(p.x + x, p.y - SIZE * 0.35, 0.0))
	return out


static func _letter(font: Font, c: int) -> PackedVector2Array:
	if _cut.has(c):
		return _cut[c]
	var tris := PackedVector2Array()
	var ts := TextServerManager.get_primary_interface()
	var rid: RID = font.get_rids()[0]
	var g := ts.font_get_glyph_contours(rid, SIZE, ts.font_get_glyph_index(rid, SIZE, c, 0))
	var solid: Array[PackedVector2Array] = []
	var holes: Array[PackedVector2Array] = []
	var lines: Array[PackedVector2Array] = []
	var from := 0
	for end: int in g.get("contours", PackedInt32Array()):
		var line := _round(g["points"], from, end)
		from = end + 1
		if line.size() > 2:
			lines.append(line)
	# A hole is drawn the other way round from the biggest outline.
	lines.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool: return _big(a) > _big(b))
	for l in lines:
		(solid if Geometry2D.is_polygon_clockwise(l) == Geometry2D.is_polygon_clockwise(lines[0]) else holes).append(l)
	# Upright strips, cut through the middle of every hole: no piece has a hole in it then.
	var cuts: Array[float] = [-4000.0, 4000.0]
	for q in holes:
		cuts.append(_middle(q))
	cuts.sort()
	for k in cuts.size() - 1:
		var strip := PackedVector2Array([Vector2(cuts[k], -4000), Vector2(cuts[k + 1], -4000), Vector2(cuts[k + 1], 4000), Vector2(cuts[k], 4000)])
		var all: Array[PackedVector2Array] = []
		for s in solid:
			var bits := Geometry2D.intersect_polygons(s, strip)
			for q in holes:
				if Geometry2D.is_point_in_polygon(q[0], s):
					var left: Array[PackedVector2Array] = []
					for b in bits:
						left.append_array(Geometry2D.clip_polygons(b, q))
					bits = left
			# (Where two strokes lie over each other it would be twice as dark.)
			for b in bits:
				var one := b
				var i := 0
				while i < all.size():
					var both := Geometry2D.merge_polygons(all[i], one)
					if both.size() == 1:
						one = both[0]
						all.remove_at(i)
						i = 0
					else:
						i += 1
				all.append(one)
		for b in all:
			for n in Geometry2D.triangulate_polygon(b):
				tris.append(b[n])
	_cut[c] = tris
	return tris


static func _big(q: PackedVector2Array) -> float:
	var a := 0.0
	for i in q.size():
		a += q[i].cross(q[(i + 1) % q.size()])
	return absf(a)


static func _middle(q: PackedVector2Array) -> float:
	var lo := INF
	var hi := -INF
	for p in q:
		lo = minf(lo, p.x)
		hi = maxf(hi, p.x)
	return (lo + hi) * 0.5


## One outline, its curves walked in short steps. (z: 1 on it, 0 the handle of a conic, 2 of a cubic.)
static func _round(pts: PackedVector3Array, from: int, end: int) -> PackedVector2Array:
	var n := end - from + 1
	var out := PackedVector2Array()
	if n < 3:
		return out
	var at := func(i: int) -> Vector2: return Vector2(pts[from + posmod(i, n)].x, -pts[from + posmod(i, n)].y)
	var kind := func(i: int) -> int: return int(pts[from + posmod(i, n)].z)
	var first := 0
	while first < n and kind.call(first) != 1:
		first += 1
	if first == n:
		return out
	var i := first
	while i < first + n:
		var a: Vector2 = at.call(i) if kind.call(i) == 1 else (at.call(i - 1) + at.call(i)) * 0.5
		if kind.call(i) == 1:
			out.append(a)
			if kind.call(i + 1) == 1:
				i += 1
				continue
			if kind.call(i + 1) == 2:
				for k in range(1, 6):
					out.append(a.bezier_interpolate(at.call(i + 1), at.call(i + 2), at.call(i + 3), k / 6.0))
				i += 3
				continue
			i += 1
		# A conic: its handle is i; it ends on the next point, or half way to the next handle.
		var from_p: Vector2 = out[out.size() - 1]
		var hand: Vector2 = at.call(i)
		var on: bool = kind.call(i + 1) == 1
		var to: Vector2 = at.call(i + 1) if on else (hand + at.call(i + 1)) * 0.5
		for k in range(1, 5 if on else 6):
			var u := k / 5.0
			out.append(from_p.lerp(hand, u).lerp(hand.lerp(to, u), u))
		i += 1
	return out
