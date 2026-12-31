extends "res://world/valley_place.gd"
## RAMBLING ROCK RIDGE ("A Dog and Pony Show", S1E19; mlp.fandom.com, looked at 2026-12-30): gray slabs that end in points, bare
## earth full of holes, Spike's red wagon. A gem looks out of the ground. Somedog under there wants it more. Dig where the earth
## stops moving, three times; then do what Rarity did.
## The wagon has had shafts put on it since. They are looking for somepony to go between them.

const MIDDLE := Vector2(-106.5, -107.0)
const HOLES: Array[Vector2] = [Vector2(-109.6, -110.4), Vector2(-103.6, -110.8), Vector2(-102.4, -105.8), Vector2(-106.2, -102.8), Vector2(-110.6, -105.0)]
const ROCKS: Array = [["a", -115.6, -112.6, 0.5, 1.0], ["b", -101.0, -115.6, -0.4, 1.1], ["b", -114.8, -101.6, 1.2, 1.0], ["a", -108.6, -118.4, 0.1, 1.15], ["b", -97.4, -109.0, -1.3, 0.9]]
const WAGON := Vector2(-99.4, -103.2)
const PAY := 25
const CATCHES := 3
## How long he sits still under the hole he has come to, the first time and the last; and how fast he goes.
const STAYS: Array[float] = [4.6, 3.8, 3.0]
const PACE := 5.4
const LONG_ARM := 1.55
const HUFFS: Array[String] = ["Mine!", "No! Precious gem!", "Pony digs too good!"]

enum { WAITS, RUNS, SITS, HOLDS, DONE }

var state := WAITS
var caught := 0
var _gem: Node3D
var _paw: Node3D
var _hump: Node3D
var _hole := 0
var _t := 0.0
var _from := Vector2.ZERO
var _way: Array[Vector2] = []
var _tween: Tween
var _rumble := 0.0


func mid() -> Vector2:
	return MIDDLE


func pieces() -> Array[Callable]:
	var out: Array[Callable] = []
	for r: Array in ROCKS:
		out.append(_rock.bind(r))
	out.append_array([_holes, _wagon, _board, _dog, _way_there, _bare])
	return out


func _rock(r: Array) -> void:
	put(StringName("vp_ridge_" + String(r[0])), g(r[1], r[2]), r[3], true, r[4])


func _holes() -> void:
	for i in HOLES.size():
		put(&"vp_hole", g(HOLES[i].x, HOLES[i].y) - Vector3(0, 0.02, 0), i * 1.3, false)


## The grass has given up round here.
func _bare() -> void:
	for q: Array in [[-106.2, -107.4, 2.1], [-104.2, -104.6, 1.5], [-109.0, -107.6, 1.4], [-105.0, -112.2, 1.2]]:
		var pts := PackedVector3Array()
		var ix := PackedInt32Array()
		pts.append(g(q[0], q[1]) + Vector3(0, 0.03, 0))
		for i in 18:
			var a := TAU * i / 18
			var r: float = q[2] * (1.0 + 0.16 * sin(a * 3.0 + q[0]) + 0.09 * sin(a * 7.0))
			pts.append(g(q[0] + cos(a) * r * 1.25, q[1] + sin(a) * r) + Vector3(0, 0.025, 0))
			ix.append_array([0, 1 + i, 1 + (i + 1) % 18])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pts
		var ns := PackedVector3Array()
		ns.resize(pts.size())
		ns.fill(Vector3.UP)
		arr[Mesh.ARRAY_NORMAL] = ns
		arr[Mesh.ARRAY_INDEX] = ix
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = paint(Color(0.62, 0.50, 0.34), "valley_bare_earth")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


func _wagon() -> void:
	small(put(&"vp_wagon", g(WAGON.x, WAGON.y), 2.5), 90.0)


func _board() -> void:
	var b := put(&"vp_notice", g(WAGON.x + 1.9, WAGON.y + 2.6), 0.35, true, 1.1)
	small(b)
	letters(b, "PONY WANTED\nto pull. Quiet one.\nLast one was loud.", Vector3(0, 0.93, 0.052), 0.10, Color(0.24, 0.13, 0.10), 0.05, 0.0, 0.78)


func _way_there() -> void:
	stones([Vector2(-103.8, -80.0), Vector2(-104.4, -87.0), Vector2(-104.0, -94.0), Vector2(-104.6, -99.6)], 2.1)


func _dog() -> void:
	_gem = GameProps.make(&"gem_long")
	add_child(_gem)
	_paw = put(&"vp_paw", g(MIDDLE.x, MIDDLE.y), 0.0, false)
	_hump = put(&"vp_molehill", g(MIDDLE.x, MIDDLE.y), 0.0, false)
	_paw.hide()
	_hump.hide()
	_as_it_is()


## The gem looks out of the ground till it is yours for the day.
func _as_it_is() -> void:
	if _gem == null:
		return
	state = DONE if int(story("dogs_day", -1)) == day else WAITS
	caught = 0
	_paw.scale = Vector3.ONE
	_paw.hide()
	_hump.hide()
	_gem.visible = state == WAITS
	_gem.position = g(MIDDLE.x, MIDDLE.y) + Vector3(0, 0.12, 0)
	_gem.rotation = Vector3(0.3, 0.4, 0.35)


func new_day() -> void:
	stop()


func stop() -> void:
	busy = false
	if _tween != null:
		_tween.kill()
	top_line("")
	_as_it_is()


func offer(p: Vector3) -> String:
	match state:
		WAITS:
			return "dig" if Vector2(p.x - MIDDLE.x, p.z - MIDDLE.y).length() < 2.4 else ""
		SITS:
			return "dig" if Vector2(p.x - HOLES[_hole].x, p.z - HOLES[_hole].y).length() < 2.7 else ""
		HOLDS:
			return "whine" if Vector2(p.x - HOLES[_hole].x, p.z - HOLES[_hole].y).length() < 5.0 else ""
	return ""


func use() -> bool:
	match state:
		WAITS:
			_dirt(MIDDLE)
			_reach_out(MIDDLE)
			_goes(MIDDLE)
		SITS:
			caught += 1
			_dirt(HOLES[_hole])
			_reach_out(HOLES[_hole])
			say(_hump, HUFFS[mini(caught, HUFFS.size()) - 1], 1.7, 0.2)
			if caught >= CATCHES:
				_holds()
			else:
				_goes(HOLES[_hole])
		HOLDS:
			_whine()
		_:
			return false
	return true


func _dirt(at: Vector2) -> void:
	if player.has_method("play_once"):
		var way := at - Vector2(player.global_position.x, player.global_position.z)
		player.call("face", atan2(-way.x, -way.y))
		player.call("play_once", &"dig")
	snd("beach/dig_1", g(at.x, at.y), 2.0, 0.9)
	burst(&"puff", g(at.x, at.y) + Vector3(0, 0.25, 0), Color(0.48, 0.32, 0.20), 12, 1.3, 1.2, 0.7, 0.4)


## Up, closed on the gem, and down again with it. (Over her head, and slow enough to laugh at: it was over in half a second down
## at the hole, behind your own pony, 2026-12-31.)
func _reach_out(at: Vector2) -> void:
	if _tween != null:
		_tween.kill()
	# (To the right of you, at the hole's edge: straight ahead your own head was in the way.)
	var ahead := Vector2(at.x - player.global_position.x, at.y - player.global_position.z).normalized()
	var beside := at + Vector2(-ahead.y, ahead.x) * 1.0
	var y := g(beside.x, beside.y)
	var hand := _paw.find_child("Hand", true, false) as Node3D
	_paw.position = y
	_paw.rotation.y = atan2(player.global_position.x - at.x, player.global_position.z - at.y)
	_paw.show()
	hand.rotation = Vector3.ZERO
	_paw.scale = Vector3.ONE * LONG_ARM
	_paw.position.y = y.y - 1.3 * LONG_ARM
	_gem.position = y + Vector3(0, 0.45, 0)
	_gem.show()
	_tween = create_tween()
	_tween.tween_property(_gem, "position:y", y.y + 1.35 * LONG_ARM, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_gem, "rotation:y", _gem.rotation.y + TAU, 0.5)
	_tween.tween_property(_paw, "position:y", y.y, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(hand, "rotation:x", 0.9, 0.12)
	_tween.tween_callback(func() -> void: snd("strays/pop", y, -2.0, 0.7))
	_tween.tween_interval(0.32)
	_tween.tween_property(_paw, "position:y", y.y - 1.4 * LONG_ARM, 0.2)
	_tween.parallel().tween_property(_gem, "position:y", y.y - 1.0, 0.2)
	_tween.tween_callback(func() -> void:
		_paw.scale = Vector3.ONE
		_paw.hide()
		_gem.hide())


## Under the ground, by way of the middle or straight, to another hole.
func _goes(at: Vector2) -> void:
	state = RUNS
	_t = -1.0
	var next := (_hole + 2 + (caught + day) % 2) % HOLES.size() if at != MIDDLE else day % HOLES.size()
	if at != MIDDLE and next == _hole:
		next = (next + 1) % HOLES.size()
	var a := HOLES[next]
	# A bend in it, and once he turns on his heel.
	var bend := (at + a) * 0.5 + (a - at).orthogonal().normalized() * (1.5 if caught % 2 else -1.5)
	_way = [at, bend]
	if caught == CATCHES - 1:
		_way.append(HOLES[(next + 2) % HOLES.size()].lerp(MIDDLE, 0.4))
	_way.append(a)
	_hole = next
	top_line("%d / %d" % [caught, CATCHES])


func long() -> float:
	var m := 0.0
	for i in _way.size() - 1:
		m += _way[i].distance_to(_way[i + 1])
	return m


func _along(m: float) -> Vector2:
	for i in _way.size() - 1:
		var d := _way[i].distance_to(_way[i + 1])
		if m <= d:
			return _way[i].lerp(_way[i + 1], m / maxf(d, 0.01))
		m -= d
	return _way[-1]


func _holds() -> void:
	state = HOLDS
	_t = 0.0
	top_line("")
	if _tween != null:
		_tween.kill()
	var at := HOLES[_hole]
	var y := g(at.x, at.y)
	_paw.scale = Vector3.ONE
	_paw.show()
	_paw.position = y + Vector3(0, -0.15, 0)
	(_paw.find_child("Hand", true, false) as Node3D).rotation = Vector3(0.5, 0, 0)
	_gem.show()
	_hump.hide()


func _whine() -> void:
	state = DONE
	var at := HOLES[_hole]
	var y := g(at.x, at.y)
	say(player, "But it's MIIINE!", 2.0, 1.5)
	snd("ursa/sniff", player.global_position, 2.0, 1.4)
	show_it(y + Vector3(0, 0.9, 0), 3.4, 4.6, 1.7)
	var hand := _paw.find_child("Hand", true, false) as Node3D
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	# He shakes with it. Then it comes out of the hole a good deal faster than it went in.
	for i in 9:
		_tween.tween_property(hand, "rotation:z", 0.35 * (1.0 if i % 2 else -1.0), 0.07)
	_tween.tween_callback(func() -> void: say(_paw, "Make it STOP!", 1.9, 1.7))
	_tween.tween_interval(0.8)
	_tween.tween_callback(func() -> void: snd("strays/pop", y, 3.0))
	_tween.tween_property(_gem, "position", y + Vector3(0, 3.4, 0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_paw, "position:y", y.y - 1.4, 0.3)
	_tween.tween_callback(_yours)


func _yours() -> void:
	keep("dogs_day", day)
	burst(&"star", _gem.global_position, Color(0.75, 0.95, 1.0), 14, 1.6, 0.8, 0.9, 0.7)
	snd("gala/shine", _gem.global_position, 0.0)
	_gem.hide()
	_paw.hide()
	ranch.call("_pay_winnings", PAY)
	ranch.call("_toast", "+%d bits" % PAY)


func _process(delta: float) -> void:
	_t += delta
	match state:
		WAITS:
			if int((_t - delta) * 0.7) != int(_t * 0.7) and _gem != null:
				burst(&"star", _gem.global_position + Vector3(0, 0.3, 0), Color(0.85, 0.97, 1), 1, 0.3, 0.4, 0.8, 0.6)
		RUNS:
			if _t < 0.0:
				return
			var m := _t * PACE
			var p := _along(m)
			var on := _along(m + 0.4)
			_hump.show()
			_hump.position = g(p.x, p.y) + Vector3(0, -0.04 + 0.05 * sin(_t * 19.0), 0)
			if on.distance_to(p) > 0.05:
				_hump.rotation.y = atan2(on.x - p.x, on.y - p.y)
			_rumble -= delta
			if _rumble <= 0.0:
				_rumble = 0.16
				burst(&"puff", _hump.global_position + Vector3(0, 0.2, 0), Color(0.55, 0.40, 0.26), 2, 0.5, 0.5, 0.5, 0.3)
			if m >= long():
				state = SITS
				_t = 0.0
				snd("beach/dig_1", _hump.global_position, -4.0, 1.3)
		SITS:
			_hump.position = g(HOLES[_hole].x, HOLES[_hole].y) + Vector3(0, 0.02 + 0.06 * absf(sin(_t * 9.0)), 0)
			if _t > STAYS[mini(caught, STAYS.size() - 1)]:
				# (Too slow: he goes on, and it counts for nothing.)
				_goes(HOLES[_hole])
				_t = 0.0
		HOLDS:
			var y := g(HOLES[_hole].x, HOLES[_hole].y)
			var d := player.global_position - y
			_paw.rotation.y = lerp_angle(_paw.rotation.y, atan2(d.x, d.z), minf(1.0, delta * 5.0))
			_paw.position.y = y.y - 0.12 + 0.05 * sin(_t * 3.0)
			_gem.position = _paw.position + Vector3(0, 1.2, 0) + _paw.basis.z * 0.22
			_gem.rotation.y = _t
