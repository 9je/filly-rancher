extends "res://char_games/char_game.gd"
## LIMESTONE PIE: guards her rock rows. A field of her gray rocks in tight rows lies between
## you and her, with one winding clear lane through it and a wall of rocks down each side.
## She shows it: stomps out along the lane to the far edge and back. Then you: a glowing
## ring at the field's edge is the start; from there, cross the field to her without touching
## a rock. Touch one and it wobbles, she stomps (soft fail): back to the start ring. Reach
## her clean = win.

const ROW := 1.2
const COL := 1.6
const ROWS := 7
## The clear column in each row, from her side (row 0) to the start side (row 6).
const LANE := [0, -2, -2, 1, 2, 2, 0]
const TOUCH := 0.72

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var start := Vector3.ZERO
var rocks: Array[Node3D] = []
var path: Array[Vector3] = []
var start_ring: Node3D
var her_ring: Node3D
var armed := false
var demo_i := 0
var demo_back := false
var bot_i := 0
var touch := TOUCH


func begin() -> void:
	timeout = 32.0
	show_seconds = 7.5


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)


func _cell(r: int, c: int) -> Vector3:
	return on_ground(home + dir * (2.0 + r * ROW) + right * (c * COL))


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	# The field (about 13 x 9 m) on open ground: centre it on arena(), her at its far edge.
	var to_p0 := player.global_position - pony.global_position
	to_p0.y = 0.0
	var d0 := to_p0.normalized() if to_p0.length() > 0.5 else Vector3(0, 0, 1)
	var fc := arena(8.0)
	home = on_ground(fc - d0 * 5.5)
	if flat(home, pony.global_position) > 0.5:
		pony_to(home, 6.0)
	var to_p := player.global_position - fc
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	pony_face(home + dir)
	# Which cells are clear: the lane cell in each row, plus the stretch of the row that
	# joins it to the next row's lane cell.
	var clear := {}
	for r in ROWS:
		clear[Vector2i(r, LANE[r])] = true
		if r + 1 < ROWS:
			var a: int = LANE[r]
			var b: int = LANE[r + 1]
			for c in range(mini(a, b), maxi(a, b) + 1):
				clear[Vector2i(r, c)] = true
	for r in ROWS:
		for c in range(-4, 5):
			if clear.has(Vector2i(r, c)):
				continue
			# Real field stones: three shapes, turned and sized by their cell, standing slabs along
			# the edges to close the field in.
			var wall := absi(c) == 4
			var n := absi(r * 7 + c * 3)
			var kind: StringName = &"rock_tall" if wall else [&"rock_a", &"rock_b", &"rock_c"][n % 3]
			var rk := model(kind, _cell(r, c), 1.0 + 0.12 * float(n % 4) + (0.1 if wall else 0.0))
			rk.rotation.y = float(n) * 1.7
			rocks.append(rk)
	# The lane, as walking points from the start side to her.
	start = _cell(ROWS, LANE[ROWS - 1]) + dir * 0.6
	path.append(start)
	for r in range(ROWS - 1, -1, -1):
		var from_c: int = LANE[r + 1] if r + 1 < ROWS else LANE[r]
		path.append(_cell(r, from_c))
		if from_c != LANE[r]:
			path.append(_cell(r, LANE[r]))
	path.append(home + dir * 0.9)


func demo(_delta: float, _s: float) -> void:
	# Out along the lane (reversed), then back.
	var pts := path.duplicate()
	pts.reverse()
	if demo_back:
		pts = path
	if demo_i >= pts.size():
		if not demo_back:
			demo_back = true
			demo_i = 1
			pony_act(&"rear")
		return
	var p: Vector3 = pts[demo_i]
	if flat(pony.global_position, p) < 0.75 or demo_i == 0:
		demo_i += 1
		if demo_i < pts.size():
			pony_to(pts[demo_i] + (pts[demo_i] - p).normalized() * 0.55, 6.0)


func start_play() -> void:
	pony.global_position = home
	pony_to(home, 4.0)
	pony_face(home + dir)
	start_ring = marker(start)
	her_ring = marker(home + dir * 0.9, Color(0.6, 0.9, 0.6))
	her_ring.visible = false


func step(_delta: float, _dist: float) -> void:
	var pp := player.global_position
	if not armed:
		if flat(pp, start) < 1.0:
			armed = true
			start_ring.visible = false
			her_ring.visible = true
		return
	for rk in rocks:
		if flat(pp, rk.global_position) < touch:
			var tw := rk.create_tween()
			tw.tween_property(rk, "rotation:z", 0.4, 0.1)
			tw.tween_property(rk, "rotation:z", -0.3, 0.12)
			tw.tween_property(rk, "rotation:z", 0.0, 0.1)
			sound(&"delivery_thud", rk.global_position)
			fail()
			return
	if flat(pp, home) < 1.8:
		win()


func reset_round() -> void:
	armed = false
	bot_i = 0
	start_ring.visible = true
	her_ring.visible = false
	pony_act(&"rear")


func make_easier() -> void:
	touch = 0.6


func bot(want_win: bool) -> Dictionary:
	if path.is_empty():
		return {}
	if not armed:
		bot_i = 0
		return {"to": start}
	if not want_win:
		return {"to": home}
	while bot_i < path.size() - 1 and flat(player.global_position, path[bot_i]) < 0.3:
		bot_i += 1
	return {"to": path[bot_i]}
