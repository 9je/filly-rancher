extends Node3D
## THE CLOUDISEUM, off behind the city, and who practices over it. Nothing to do there: it is what a town of flyers looks at.
## (mlp.fandom.com, Cloudsdale's gallery, picture 21; "Sonic Rainboom": looked at 2026-12-30. tools/blender_props/props_cloud.py,
## cl_arena.)
##
## Every half minute or so three Wonderbolts come over the bowl with smoke behind them, go once round, and out. Spitfire has the
## middle, Soarin her left, Fleetfoot her right. One who is on your books is not there, and nopony has closed the gap.
## Every third time Fleetfoot goes round once more than was agreed.

const AT := Vector3(-50, 10, -98)
const YAW := 0.42
const SECS := 9.0
const EVERY := 27.0
const POINTS := 56
## id, who lends the body (cloud_shift.gd has those read already), her colors, how far to the side.
const SQUAD := [
	[&"spitfire", "cloudchaser", {"v": 2, "donor": "cloudchaser", "race": "pegasus", "coat": "f8e27a", "mane": "f58a2c"}, 0.0],
	[&"soarin", "soarin", {"v": 2, "donor": "soarin", "race": "pegasus", "coat": "cfe4f5", "mane": "2d4f8f"}, -5.0],
	[&"fleetfoot", "flitter", {"v": 2, "donor": "flitter", "race": "pegasus", "coat": "a9dcf2", "mane": "f4f8ff"}, 5.0],
]

var shift: Node3D
var city: Node3D
var _who: Array[Dictionary] = []
var _t := EVERY - 6.0
var _k := 0


func setup(shift_: Node3D) -> void:
	name = "Cloudiseum"
	shift = shift_
	city = shift.get("city")
	set_process(false)


func pieces() -> Array[Callable]:
	var out: Array[Callable] = [_stand]
	for i in SQUAD.size():
		out.append(_hire.bind(i))
	return out


func _stand() -> void:
	city.call("put", &"cl_arena", AT, YAW, 1.0, false)
	city.call("put", &"cl_bank_b", AT + Vector3(0, -9.0, 0), 0.8, 0.55, false)


func _hire(i: int) -> void:
	var r: Array = SQUAD[i]
	var a := StageActor.spawn(self, StringName(r[1]), Vector3.ZERO)
	PonyPaint.apply(a.body, PonyLook.from_stock(r[2]))
	a.name = "Bolt%d" % i
	a.visible = false
	a.flight.take_off(0.01)
	_who.append({"a": a, "id": r[0], "side": r[3], "laps": 1})


## Where one is, `u` 0 to 1: in along the front of the bowl, over it, round, and out and up.
static func way(u: float, side: float, laps: int) -> Vector3:
	var c := Vector3(side * 0.55, 36.0, side * 0.9)
	const R := 13.0
	if u < 0.3:
		return c + Vector3(lerpf(-80.0, 0.0, u / 0.3), -R + 10.0 * pow(1.0 - u / 0.3, 2.0), 0)
	if u < 0.72:
		var a := (u - 0.3) / 0.42 * TAU * laps
		return c + Vector3(sin(a) * R, -cos(a) * R, 0)
	var k := (u - 0.72) / 0.28
	return c + Vector3(80.0 * k, -R + 26.0 * k * k, side * 2.4 * k)


func show_all(on: bool) -> void:
	set_process(on and not _who.is_empty())
	if not on:
		for w in _who:
			(w.a as Node3D).visible = false


func _process(delta: float) -> void:
	var was := _t
	_t += delta
	if _t >= EVERY:
		_t = 0.0
		_k += 1
		_go()
	if _t > SECS:
		if was <= SECS:
			for w in _who:
				(w.a as Node3D).visible = false
		return
	var xf := Transform3D(Basis(Vector3.UP, YAW), city.call("at", AT))
	for w in _who:
		var a: StageActor = w.a
		if not a.visible:
			continue
		var u := _t / SECS
		var p := xf * way(u, w.side, w.laps)
		var q := xf * way(minf(u + 0.01, 1.0), w.side, w.laps)
		a.global_position = p
		if p.distance_squared_to(q) > 0.0001:
			var up := Vector3.UP
			if u > 0.3 and u < 0.72:
				up = (xf * way(0.51, w.side, 1) + Vector3(0, -13, 0) - p).normalized()
			a.global_basis = Basis.looking_at(q - p, up if absf(up.dot((q - p).normalized())) < 0.98 else Vector3.BACK)


func _go() -> void:
	var gone: Array = StageActor.gone(shift.get("ranch"))
	var xf := Transform3D(Basis(Vector3.UP, YAW), city.call("at", AT))
	for w in _who:
		var there: bool = not (w.id in gone or String(w.id) in gone)
		(w.a as Node3D).visible = there
		w.laps = 2 if _k % 3 == 0 and w.id == &"fleetfoot" else 1
		if not there:
			continue
		var pts: Array[Vector3] = []
		for i in POINTS:
			pts.append(xf * way(float(i) / (POINTS - 1), w.side, w.laps))
		var smoke: Array[Color] = [Color("ffffff"), Color("dbeeff")]
		shift.call("_ribbon", pts, 1.5, smoke, SECS, SECS + 6.0, 1.0)
