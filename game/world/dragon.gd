extends Node3D
## THE DRAGON OF "DRAGONSHY" (docs/SHOW_MOMENTS.md 17; made by tools/blender_props/build_dragon.py, which says what the show's
## pictures show). He is one long line, tail tip to skull, and everything hangs on it: tell him where his hips are, how he holds
## himself, where his head is and what it looks at, and the line is bent through that (_line()). Arms and legs reach (two bones),
## wings open and fold. He has a face: jaw, teeth, brows, lids, gaze, ears.
## All of it is in his own measure: he stands on y 0, his front is +z. (pose() names how he holds himself; act() once a frame.)

const MODEL := "res://assets/models/dragon/dragon.glb"
const Smoke := preload("res://world/dragon_smoke.gd")
const TAIL: Array[float] = [-32.0, -30.125, -28.25, -26.375, -24.5, -22.625, -20.75, -18.875]
const TORSO: Array[float] = [-17.0, -14.8, -12.6, -10.4]
const NECK: Array[float] = [-8.4, -7.2, -6.0, -4.8, -3.6, -2.4, -1.2]
## How thick he is: where along him, how far up, how far down.
const GIRTH: Array[Vector3] = [Vector3(-32.4, .03, .03), Vector3(-30, .24, .24), Vector3(-26, .55, .52), Vector3(-22, 1.0, .92), Vector3(-19, 1.75, 1.7), Vector3(-16.4, 2.35, 2.7), Vector3(-14, 2.2, 2.75),
	Vector3(-11.6, 1.85, 2.25), Vector3(-9.8, 1.5, 1.7), Vector3(-8.2, 1.2, 1.25), Vector3(-5.5, 1.02, 1.0), Vector3(-2.5, .95, .88), Vector3(-.6, 1.0, .86), Vector3(1.0, 1.2, .8), Vector3(2.4, .82, .5), Vector3(3.2, .60, .4), Vector3(4.7, .74, .4)]
const EYE := Vector3(0.74, 0.44, 1.92)
const OUTWARD := Vector3(0.66, 0.10, 0.74)

## `hips` where Back1 is, `lean` how his back rises from there (0 along the ground, 1.5 upright), `chest` the same at his shoulders;
## `head` where the back of his skull is. `sit`: his feet, from his hips. `curl`: how his tail goes round, a joint.
const POSES := {
	&"sleep": {"hips": Vector3(0, 5.0, -14.8), "lean": -0.12, "chest": -0.30, "head": Vector3(0, 2.35, 0.4), "curl": 0.42, "fold": 1.0, "hands": [Vector3(3.4, 0.9, -4.6), Vector3(-3.6, 0.9, -5.4)], "feet": 1.4},
	&"peek": {"hips": Vector3(0, 2.5, -14.8), "lean": 0.12, "chest": 0.25, "head": Vector3(0, 4.2, -0.2), "curl": 0.42, "fold": 1.0, "hands": [Vector3(3.4, 0.9, -4.6), Vector3(-3.6, 0.9, -5.4)], "feet": 1.4},
	&"up": {"hips": Vector3(0, 2.9, -11.0), "lean": 0.95, "chest": 1.25, "head": Vector3(0, 13.0, -2.8), "curl": 0.30, "fold": 1.0, "feet": 2.4},
	&"low": {"hips": Vector3(0, 3.0, -11.0), "lean": 0.42, "chest": 0.40, "head": Vector3(0, 6.2, 1.2), "curl": 0.30, "fold": 1.0, "feet": 2.0},
	&"rage": {"hips": Vector3(0, 3.0, -11.0), "lean": 1.05, "chest": 1.35, "head": Vector3(0, 14.2, -4.6), "curl": 0.22, "fold": 0.15, "feet": 2.4},
	&"shrink": {"hips": Vector3(0, 2.7, -11.6), "lean": 0.70, "chest": 0.72, "head": Vector3(0, 6.6, -2.2), "curl": 0.40, "fold": 1.0, "hands": [Vector3(0.9, 4.0, -2.6), Vector3(-0.9, 4.0, -2.6)], "feet": 2.2},
	&"fly": {"hips": Vector3(0, 0.0, -14.8), "lean": 0.05, "chest": 0.10, "head": Vector3(0, 1.4, -0.6), "curl": 0.0, "fold": 0.0, "air": true},
}

var pose := &"sleep"
## How fast he goes over into another.
var haste := 2.2
## What is added to where his head is, and to his pose's hands ([left, right], or null).
var head_off := Vector3.ZERO
var hands: Array = [null, null]
var head_turn := Vector3.ZERO
## In the world: what his face is turned to, and his eyes. INF: straight on.
var look_at_ := Vector3.INF
var eyes_at := Vector3.INF
var jaw := 0.0
var snarl := 0.0
## -1 sorry, 0, 1 furious.
var brow := 0.0
var lids := 0.0
var lows := 0.0
var ears := 0.0
var flap := 0.0
var breath := 1.0
var curl_way := 1.0
## Where his tail goes instead: points in his own measure, from his hips out.
var tail_way: Array[Vector3] = []
## The ground under him, in his own measure: Callable(x, z) -> y.
var floor_ := Callable()
var smoke: MultiMeshInstance3D

var _sk: Skeleton3D
var _bone := {}
var _rest := {}
var _d := {}
var _at: Array[Vector3] = []
var _way: Array[Vector3] = []
var _up: Array[Vector3] = []
var _z: Array[float] = []
var _now := {}
var _head := Transform3D.IDENTITY
var _yaw := 0.0
var _tip := 0.0
var _face := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _gaze := [Vector2.ZERO, Vector2.ZERO]
var _hand := [Vector3.ZERO, Vector3.ZERO]
var _t := 0.0
static var _mat: ShaderMaterial


static func make() -> Node3D:
	var d := (load("res://world/dragon.gd") as GDScript).new() as Node3D
	d.call("_build")
	return d


## The props' colors, and the ponies' line round it.
static func coat() -> ShaderMaterial:
	if _mat == null:
		var src := StandardMaterial3D.new()
		src.resource_name = "m_dragon"
		src.albedo_texture = load("res://assets/models/games/palette.png")
		_mat = ToonStyler.to_toon(src, {"outline_px": 2.8, "rim": 0.0, "shadow_fill": 0.55, "fade_end": 160.0})
	return _mat


func _build() -> void:
	name = "Dragon"
	var n := (load(MODEL) as PackedScene).instantiate() as Node3D
	add_child(n)
	_sk = n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 30.0
		if ToonStyler.shading_enabled:
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, coat())
	for i in _sk.get_bone_count():
		_bone[_sk.get_bone_name(i)] = i
		_rest[_sk.get_bone_name(i)] = _sk.get_bone_global_rest(i)
	_z.append_array(TAIL)
	_z.append_array(TORSO)
	_z.append_array(NECK)
	_z.append(0.0)
	for i in _z.size():
		_at.append(Vector3(0, 0, _z[i]))
		_way.append(Vector3(0, 0, 1))
		_up.append(Vector3.UP)
	smoke = Smoke.breath()
	add_child(smoke)
	stand(&"sleep")


static func girth(z: float) -> Vector2:
	for i in GIRTH.size() - 1:
		if z <= GIRTH[i + 1].x:
			var k := clampf((z - GIRTH[i].x) / (GIRTH[i + 1].x - GIRTH[i].x), 0.0, 1.0)
			return Vector2(lerpf(GIRTH[i].y, GIRTH[i + 1].y, k), lerpf(GIRTH[i].z, GIRTH[i + 1].z, k))
	return Vector2(0.5, 0.4)


func _goal() -> Dictionary:
	var p: Dictionary = POSES[pose]
	return {"hips": p.hips, "lean": float(p.lean), "chest": float(p.chest), "head": (p.head as Vector3) + head_off, "curl": float(p.curl) * curl_way, "fold": float(p.fold),
		"air": 1.0 if p.has("air") else 0.0, "feet": float(p.get("feet", 2.0))}


## In that pose, now: a cut.
func stand(id: StringName) -> void:
	pose = id
	_now = _goal()
	_snap = true
	act(0.0)
	_snap = false


var _snap := false
func _k(speed: float, delta: float) -> float:
	return 1.0 if _snap else 1.0 - exp(-delta * speed)


func act(delta: float) -> void:
	_t += delta
	var goal := _goal()
	var k := _k(haste, delta)
	for id: String in goal:
		_now[id] = lerp(_now[id], goal[id], k)
	var want := [jaw, maxf(snarl, clampf(jaw * 3.0, 0.0, 1.0)), brow, lids, lows, ears]
	var fast := [11.0, 12.0, 8.0, 9.0, 7.0, 6.0]
	for i in 6:
		_face[i] = lerpf(_face[i], want[i], _k(fast[i], delta))
	_line(delta)
	_bones(delta)


# --- the line ---------------------------------------------------------------------------------------------------------

func _line(delta: float) -> void:
	var br := sin(_t * 1.25) * breath
	var hips: Vector3 = _now.hips + Vector3(0, 0.10 * br, 0)
	# His back, from the hips up and down.
	var a0: float = _now.lean
	var a1: float = float(_now.chest) + 0.03 * br
	_at[9] = hips
	for i in [8, 9, 10, 11]:
		var a := lerpf(a0, a1, (i - 8) / 3.0)
		_way[i] = Vector3(0, sin(a), cos(a))
		_up[i] = Vector3(0, cos(a), -sin(a))
	_at[8] = hips - (_way[8] + _way[9]).normalized() * 2.2
	_at[10] = hips + (_way[9] + _way[10]).normalized() * 2.2
	_at[11] = _at[10] + (_way[10] + _way[11]).normalized() * 2.2
	# Where he looks.
	var skull: Vector3 = _now.head + Vector3(0, 0.12 * sin(_t * 1.25 - 0.7) * breath, 0)
	var yaw := 0.0
	var tip := 0.0
	if look_at_ != Vector3.INF:
		var d := to_local(look_at_) - skull
		yaw = clampf(atan2(d.x, d.z), -1.5, 1.5)
		tip = clampf(-atan2(d.y - 0.4, Vector2(d.x, d.z).length()), -0.9, 1.25)
	_yaw = lerp_angle(_yaw, yaw, _k(4.5, delta))
	_tip = lerpf(_tip, tip, _k(4.5, delta))
	var hb := Basis(Vector3.UP, _yaw + head_turn.y) * Basis(Vector3.RIGHT, _tip + head_turn.x) * Basis(Vector3.BACK, head_turn.z)
	_head = Transform3D(hb, skull)
	_at[19] = skull
	_way[19] = hb.z
	_up[19] = hb.y
	# His neck: out of his chest the way that points, into his skull the way that does.
	var a := _at[11]
	var long_ := maxf(8.0, a.distance_to(skull))
	var c1 := a + _way[11] * long_ * 0.46
	var c2 := skull - hb.z * long_ * 0.36
	for i in 7:
		var u := (NECK[i] + 10.4) / 10.4
		var v := 1.0 - u
		_at[12 + i] = a * v * v * v + c1 * 3.0 * v * v * u + c2 * 3.0 * v * u * u + skull * u * u * u
		var w := (c1 - a) * v * v + (c2 - c1) * 2.0 * v * u + (skull - c2) * u * u
		_way[12 + i] = w.normalized()
		var up := _up[11].lerp(hb.y, smoothstep(0.0, 1.0, u))
		_up[12 + i] = (up - _way[12 + i] * up.dot(_way[12 + i])).normalized()
	# His tail, laid on the ground (or behind him in the air).
	var from := _at[8]
	var way := -_way[8]
	var turn := atan2(way.x, way.z) if Vector2(way.x, way.z).length() > 0.1 else PI
	var way_i := 0
	for j in 8:
		var i := 7 - j
		var step := 1.875
		if not tail_way.is_empty():
			while way_i < tail_way.size() - 1 and from.distance_to(tail_way[way_i]) < step:
				way_i += 1
			var d := (tail_way[way_i] - from).normalized()
			way = way.lerp(d, 0.75).normalized()
		else:
			turn += float(_now.curl) + 0.10 * sin(_t * 1.1 - j * 0.6) * (1.0 if _now.air < 0.5 else 0.5)
			var flat := Vector3(sin(turn), 0, cos(turn))
			var y := girth(TAIL[i]).y + _floor(from.x + flat.x * step, from.z + flat.z * step)
			var down := clampf((y - from.y) / step, -0.75, 0.75) if _now.air < 0.5 else 0.14 * sin(_t * 2.2 - j * 0.7)
			way = Vector3(flat.x, 0, flat.z) * sqrt(1.0 - down * down) + Vector3(0, down, 0)
		from += way * step
		_at[i] = from
		_way[i] = -way
		var up := Vector3.UP - way * way.y
		up = up.normalized() if up.length() > 0.15 else _up[i + 1]
		_up[i] = (_up[i + 1].lerp(up, 0.6) - way * _up[i + 1].lerp(up, 0.6).dot(way)).normalized()


func _floor(x: float, z: float) -> float:
	return float(floor_.call(x, z)) if floor_.is_valid() else 0.0


## His line at z (as he was laid out: -32 the tip of his tail, 0 the back of his skull), in the world: y out of his back, z toward his head.
func on_line(z: float) -> Transform3D:
	var i := 0
	while i < _z.size() - 2 and _z[i + 1] < z:
		i += 1
	var k := clampf((z - _z[i]) / (_z[i + 1] - _z[i]), 0.0, 1.0)
	if z >= 0.0:
		return global_transform * _head * Transform3D(Basis.IDENTITY, Vector3(0, 0, z))
	var w := _way[i].lerp(_way[i + 1], k).normalized()
	var u := _up[i].lerp(_up[i + 1], k)
	u = (u - w * u.dot(w)).normalized()
	return global_transform * Transform3D(Basis(u.cross(w), u, w), _at[i].lerp(_at[i + 1], k))


## A place on his back: `side` how far to the left or right of his thorns.
func on_back(z: float, side: float) -> Transform3D:
	var t := on_line(z)
	var g := girth(z)
	var wide := maxf(g.x, 0.2) * 1.05
	var a := clampf(side / wide, -1.1, 1.1)
	var turned := t.basis * Basis(Vector3.BACK, -a)
	return Transform3D(turned, t * Vector3(sin(a) * wide, cos(a) * g.x, 0))


func head_now() -> Transform3D:
	return global_transform * _head


func nose() -> Vector3:
	return head_now() * Vector3(0, 0.2, 5.6)


func nostril(side: float) -> Vector3:
	return head_now() * Vector3(0.82 * side, 0.36, 5.0)


func mouth() -> Vector3:
	return head_now() * Vector3(0, -0.6, 4.6)


func eye(side: float) -> Vector3:
	return head_now() * Vector3(EYE.x * side, EYE.y, EYE.z)


# --- the bones ---------------------------------------------------------------------------------------------------------

static func _about(at: Vector3, b: Basis, move := Vector3.ZERO) -> Transform3D:
	return Transform3D(b, at - b * at + move)


static func _seg(a0: Vector3, b0: Vector3, a: Vector3, b: Vector3, hint: Basis) -> Transform3D:
	var was := (hint * (b0 - a0)).normalized()
	var now := (b - a).normalized()
	var r := Basis(Quaternion(was, now)) * hint if was.dot(now) > -0.999 else hint
	return Transform3D(r, a - r * a0)


func _home(b: String) -> Vector3:
	return (_rest[b] as Transform3D).origin


func _bones(delta: float) -> void:
	for i in 20:
		var id := "Tail%d" % i if i < 8 else ("Back%d" % (i - 8) if i < 12 else ("Neck%d" % (i - 12) if i < 19 else "Head"))
		var b := Basis(_up[i].cross(_way[i]), _up[i], _way[i])
		_d[id] = Transform3D(b, _at[i] - b * Vector3(0, 0, _z[i]))
	var h: Transform3D = _d.Head
	var shut := 1.0 - float(_face[1])
	_d["Jaw"] = h * _about(_home("Jaw"), Basis(Vector3.RIGHT, 0.72 * float(_face[0]) + 0.05 * float(_face[1])))
	# (Drawn into the gum. Moved whole, the lower row came out under his chin.)
	var flat := Basis.from_scale(Vector3(1.0 - 0.12 * shut, 1.0 - 0.96 * shut, 1.0 - 0.12 * shut))
	_d["TeethU"] = h * _about(_home("TeethU") + Vector3(0, 0.05, -1.0), flat)
	_d["TeethD"] = (_d.Jaw as Transform3D) * _about(_home("TeethD") + Vector3(0, -0.10, -1.0), flat)
	for n in 2:
		var s := 1.0 if n == 0 else -1.0
		var side := "L" if n == 0 else "R"
		var c := Vector3(EYE.x * s, EYE.y, EYE.z)
		var out := Vector3(OUTWARD.x * s, OUTWARD.y, OUTWARD.z).normalized()
		var across := Vector3.UP.cross(out).normalized()
		_d["Lid" + side] = h * _about(c, Basis(across, 1.62 * float(_face[3]) + 0.20 * maxf(0.0, float(_face[2]))))
		_d["Low" + side] = h * _about(c, Basis(across, -0.95 * float(_face[4])))
		var g := Vector2.ZERO
		if eyes_at != Vector3.INF:
			var d := (h.affine_inverse() * to_local(eyes_at) - c).normalized()
			g = Vector2(clampf(d.dot(across), -0.62, 0.62), clampf(d.dot(out.cross(across)), -0.45, 0.45))
		_gaze[n] = (_gaze[n] as Vector2).lerp(g, _k(14.0, delta))
		var gz: Vector2 = _gaze[n]
		_d["Eye" + side] = h * _about(c, Basis(out.cross(across), gz.x) * Basis(across, -gz.y))
		var br: float = _face[2]
		_d["Brow" + side] = h * _about(_home("Brow" + side) + Vector3(-0.35 * s, 0, 0.3), Basis(Vector3.BACK, s * (0.30 * br if br > 0.0 else 0.62 * br)), Vector3(0, -0.16 * maxf(br, 0.0) - 0.10 * maxf(-br, 0.0), 0.04 * br))
		_d["Ear" + side] = h * _about(_home("Ear" + side), Basis(Vector3.BACK, -s * (0.75 * float(_face[5]) + 0.05 * sin(_t * 2.0 + n))) * Basis(Vector3.UP, s * 0.35 * float(_face[5])))
		_arm(n, side, s, delta)
		_leg(side, s)
		_wing(side, s)
	for b: String in _d:
		_sk.set_bone_pose(_bone[b], (_d[b] as Transform3D) * (_rest[b] as Transform3D))


## Two bones to there, bent toward `pole`.
func _reach(names: Array, a: Vector3, to: Vector3, pole: Vector3, hint: Basis) -> Vector3:
	var j0 := _home(names[0])
	var j1 := _home(names[1])
	var j2 := _home(names[2])
	var l1 := j0.distance_to(j1)
	var l2 := j1.distance_to(j2)
	var line := to - a
	var far := clampf(line.length(), absf(l1 - l2) + 0.1, (l1 + l2) * 1.25)
	var dir := line.normalized()
	to = a + dir * far
	var pull := maxf(1.0, far / ((l1 + l2) * 0.985))
	l1 *= pull
	l2 *= pull
	var c := clampf((l1 * l1 + far * far - l2 * l2) / (2.0 * l1 * far), -1.0, 1.0)
	pole = (pole - dir * pole.dot(dir)).normalized()
	var e := a + dir * l1 * c + pole * l1 * sqrt(maxf(0.0, 1.0 - c * c))
	_d[names[0]] = _seg(j0, j1, a, e, hint)
	_d[names[1]] = _seg(j1, j2, e, to, hint)
	return to


func _arm(n: int, side: String, s: float, delta: float) -> void:
	var by: Transform3D = _d.Back3
	var names := ["ArmA" + side, "ArmB" + side, "Hand" + side]
	var a := by * _home(names[0])
	# (Hanging, a little out, a little forward.)
	var at := a + Vector3(1.5 * s, -4.3, 1.5 + 0.2 * sin(_t * 1.1 + n))
	if _now.air > 0.5:
		at = a + Vector3(0.5 * s, -2.0, 3.4)
	at.y = maxf(at.y, _floor(at.x, at.z) + 1.0) if _now.air < 0.5 else at.y
	var own: Array = POSES[pose].get("hands", [null, null])
	if own[n] != null:
		at = own[n]
	if hands[n] != null:
		at = hands[n]
	_hand[n] = (_hand[n] as Vector3).lerp(at, _k(haste * 3.0, delta))
	var hint := Basis(Vector3.RIGHT, 0.0).slerp(by.basis.orthonormalized(), 0.35)
	var to := _reach(names, a, _hand[n], Vector3(0.9 * s, -0.4, -1.0), hint)
	var r := (_d[names[1]] as Transform3D).basis
	# On the ground it lies flat, its fingers out before it.
	var low := 1.0 - smoothstep(0.8, 1.8, to.y - _floor(to.x, to.z)) if _now.air < 0.5 else 0.0
	r = r.orthonormalized().slerp(Basis(Vector3.RIGHT, -1.25) * Basis(Vector3.UP, 0.0), low)
	var j := _home("Hand" + side)
	_d["Hand" + side] = Transform3D(r, to - r * j)
	_d["Grip" + side] = (_d["Hand" + side] as Transform3D) * _about(_home("Grip" + side), Basis(Vector3.RIGHT, 0.35 + 0.25 * low))


func _leg(side: String, s: float) -> void:
	var by: Transform3D = _d.Back1
	var names := ["LegA" + side, "LegB" + side, "Foot" + side]
	var a := by * _home(names[0])
	var foot := Vector3(s * 3.3, 0.88, _now.hips.z + float(_now.feet))
	foot.y += _floor(foot.x, foot.z)
	var turned := Basis(Vector3.UP, 0.22 * s)
	var pole := Vector3(0.8 * s, 0.9, 1.0)
	if _now.air > 0.5:
		foot = a + Vector3(0.5 * s, -2.2, -3.6)
		turned = Basis(Vector3.RIGHT, 1.1)
		pole = Vector3(0.4 * s, -0.2, 1.0)
	var to := _reach(names, a, foot, pole, by.basis.orthonormalized().slerp(Basis.IDENTITY, 0.6))
	_d["Foot" + side] = Transform3D(turned, to - turned * _home("Foot" + side))


func _wing(side: String, s: float) -> void:
	var by: Transform3D = _d.Back3
	var f: float = _now.fold
	var beat := sin(_t * 5.2) * flap
	var late := sin(_t * 5.2 - 0.9) * flap
	var a0 := _home("WingA" + side)
	var e0 := _home("WingB" + side)
	var w0 := _home("Fin0" + side)
	var e := e0 + Vector3(0, 2.6 * beat, 0)
	var w := w0 + Vector3(-0.8 * absf(late) * s, 5.6 * late + 0.8 * beat, 0)
	e = e.lerp(a0 + Vector3(1.9 * s, 1.5, -2.9), f)
	w = w.lerp(a0 + Vector3(2.7 * s, 2.7, 1.0), f)
	var hint := by.basis
	_d["WingA" + side] = _seg(a0, e0, by * a0, by * e, hint)
	_d["WingB" + side] = _seg(e0, w0, by * e, by * w, hint)
	var rests := [Vector3(7.6 * s, -.2, -2.0), Vector3(5.4 * s, -2.0, -7.2), Vector3(.4 * s, -3.4, -9.0)]
	var shut := [Vector3(1.3 * s, -.9, -8.2), Vector3(.5 * s, -1.5, -8.6), Vector3(-.2 * s, -2.1, -8.6)]
	for k in 3:
		var r: Vector3 = rests[k]
		var open: Vector3 = r + Vector3(0, 3.4 * late - 1.8 * (1.0 if beat > late else -1.0) * absf(beat - late), 0)
		var to := open.lerp(shut[k], f)
		var q := Basis(Quaternion(r.normalized(), to.normalized()))
		var b := by.basis * q
		_d["Fin%d%s" % [k, side]] = Transform3D(b, by * w - b * w0)


# --- what he does ---------------------------------------------------------------------------------------------------------

## Out of his nose, this frame: how hard (0 to 1). A rope of small lumps each side, that grows as it goes, and rises.
func snort(hard: float, delta: float) -> void:
	_due += delta * lerpf(14.0, 74.0, hard)
	var big := global_basis.get_scale().x
	while _due >= 1.0:
		_due -= 1.0
		_flip = -_flip
		var b := head_now().basis
		var way := (b.z * 6.5 + b.x * 1.7 * _flip - b.y * 0.8) * (0.45 + 0.9 * hard)
		smoke.call("puff", nostril(_flip) + way * randf() * 0.03, way + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.7 * big, (0.42 + 0.55 * hard) * randf_range(0.7, 1.25) * big, 2.6, 2.3 * big)


## Out of his mouth, all of it, toward there.
func blow(to: Vector3, delta: float) -> void:
	_due += delta * 150.0
	var from := mouth()
	var big := global_basis.get_scale().x
	while _due >= 1.0:
		_due -= 1.0
		var way := (to - from).normalized()
		var off := Vector3(randf_range(-1, 1), randf_range(-0.6, 0.8), randf_range(-1, 1))
		smoke.call("puff", from + way * randf() * 1.2 * big, way * randf_range(17.0, 25.0) * big + off * 2.6 * big, randf_range(0.55, 1.25) * big, 1.35, 1.6 * big)


var _due := 0.0
var _flip := 1.0
