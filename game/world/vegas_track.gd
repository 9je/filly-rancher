extends RefCounted
## ONE STRETCH OF RAIL (world/las_pegasus.gd, vegas_coaster.gd): a line through points, each with which way is up there.
## at(s) is where a car stands s meters along it, facing down the line (-z), its wheels on the rails.

const STEP := 0.5
const GAUGE := 0.62
const RAIL := 0.13

var length := 0.0
var closed := false
var _p := PackedVector3Array()
var _u := PackedVector3Array()


## rows: [position, up]. Evenly laid: a point every half meter.
func _init(rows: Array, closed_ := false) -> void:
	closed = closed_
	var n := rows.size()
	var p := PackedVector3Array()
	var u := PackedVector3Array()
	for i in (n if closed else n - 1):
		var g := func(k: int) -> Array: return rows[posmod(k, n)] if closed else rows[clampi(k, 0, n - 1)]
		var a: Array = g.call(i - 1)
		var b: Array = g.call(i)
		var c: Array = g.call(i + 1)
		var d: Array = g.call(i + 2)
		var many := maxi(4, ceili((b[0] as Vector3).distance_to(c[0]) * 4.0))
		for k in many:
			var t := float(k) / many
			p.append(_through(a[0], b[0], c[0], d[0], t))
			u.append((b[1] as Vector3).normalized().slerp((c[1] as Vector3).normalized(), smoothstep(0.0, 1.0, t)))
	p.append(rows[0][0] if closed else rows[-1][0])
	u.append((rows[0][1] if closed else rows[-1][1]).normalized())
	var gone := 0.0
	var next := 0.0
	for i in p.size() - 1:
		var l := p[i].distance_to(p[i + 1])
		while next <= gone + l and l > 0.0:
			var t := (next - gone) / l
			_p.append(p[i].lerp(p[i + 1], t))
			_u.append(u[i].slerp(u[i + 1], t) if u[i].dot(u[i + 1]) < 0.9999 else u[i])
			next += STEP
		gone += l
	length = (_p.size() - 1) * STEP


## Centripetal, or a short piece beside a long one throws a kink.
static func _through(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: float) -> Vector3:
	var t0 := 0.0
	var t1 := t0 + maxf(sqrt(a.distance_to(b)), 0.01)
	var t2 := t1 + maxf(sqrt(b.distance_to(c)), 0.01)
	var t3 := t2 + maxf(sqrt(c.distance_to(d)), 0.01)
	var q := lerpf(t1, t2, t)
	if a.is_equal_approx(b):
		a = b - (c - b)
		t0 = t1 - (t2 - t1)
	if c.is_equal_approx(d):
		d = c + (c - b)
		t3 = t2 + (t2 - t1)
	var a1 := a.lerp(b, (q - t0) / (t1 - t0))
	var a2 := b.lerp(c, (q - t1) / (t2 - t1))
	var a3 := c.lerp(d, (q - t2) / (t3 - t2))
	var b1 := a1.lerp(a2, (q - t0) / (t2 - t0))
	var b2 := a2.lerp(a3, (q - t1) / (t3 - t1))
	return b1.lerp(b2, (q - t1) / (t2 - t1))


func at(s: float) -> Transform3D:
	s = fposmod(s, length) if closed else clampf(s, 0.0, length)
	var f := s / STEP
	var i := mini(floori(f), _p.size() - 2)
	var p := _p[i].lerp(_p[i + 1], f - i)
	# (Which way it runs: over two meters, or the nose shakes at every joint.)
	var way := (_at(i + 2) - _at(i - 2)).lerp(_at(i + 3) - _at(i - 1), f - i).normalized()
	var up := _u[i].lerp(_u[i + 1], f - i)
	var x := way.cross(up).normalized()
	return Transform3D(Basis(x, x.cross(way).normalized(), -way), p)


func _at(i: int) -> Vector3:
	return _p[posmod(i, _p.size() - 1)] if closed else _p[clampi(i, 0, _p.size() - 1)]


## How steep it is there: -1 straight down, 1 straight up.
func slope(s: float) -> float:
	return -at(s).basis.z.y


func nearest(p: Vector3) -> float:
	var best := 0
	for i in _p.size():
		if _p[i].distance_squared_to(p) < _p[best].distance_squared_to(p):
			best = i
	return best * STEP


static func swatch(i: int) -> Vector2:
	return Vector2((i % 16 + 0.5) / 16.0, (i / 16 + 0.5) / 8.0)


## The rails from a to b, striped in two blues every two meters. dark and light: places in the palette (props_vegas.py VPAL).
func rails(a: float, b: float, dark := 31, light := 30) -> ArrayMesh:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var t := PackedInt32Array()
	const SIDES := 6
	var n := ceili((b - a) / 1.0)
	for side: float in [-GAUGE, GAUGE]:
		for i in n:
			var c := swatch(dark if (i / 2) % 2 else light)
			var from := v.size()
			for e in 2:
				var x := at(a + (b - a) * (i + e) / n)
				for k in SIDES + 1:
					var w := TAU * k / SIDES
					var d := x.basis.x * cos(w) + x.basis.y * sin(w)
					v.append(x * Vector3(side, 0, 0) + d * RAIL)
					nn.append(d)
					uv.append(c)
			for k in SIDES:
				t.append_array([from + k, from + k + 1, from + SIDES + 1 + k, from + k + 1, from + SIDES + 2 + k, from + SIDES + 1 + k])
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = v
	all[Mesh.ARRAY_NORMAL] = nn
	all[Mesh.ARRAY_TEX_UV] = uv
	all[Mesh.ARRAY_INDEX] = t
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return m


## Where its cross-bars go.
func ties(every := 1.5) -> Array:
	var out := []
	var s := 0.0
	while s < length:
		out.append(at(s))
		s += every
	return out
