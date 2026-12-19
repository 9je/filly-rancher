extends "res://char_games/char_game.gd"
## MINUETTE: lost again on her way home to Canterlot. Far off, a lamppost glows over a bit of
## white stone road. She shows it: turns about, lost, until a warm lantern-light drifts up;
## she trails after it, then it floats over to you and becomes YOUR lantern, a warm pool of
## light on the ground around you. Then you: lead her to the lamppost. She follows while she
## stands in your light; walk too fast and she drops out of it, sits down lost (soft fail)
## and waits for the light to come back to her. Bring her onto the road = win.

const LIGHT := 4.5
const HER_SPEED := 2.4

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var goal := Vector3.ZERO
var lantern: MeshInstance3D
var pool: MeshInstance3D
var pool_mat: StandardMaterial3D
var ring: MeshInstance3D
var lost := true
## She has stood in your light once (before that she just waits; nothing to fail yet).
var met := false
var follow_t := 0.0
var light := LIGHT
var her_speed := HER_SPEED


func begin() -> void:
	timeout = 34.0
	show_seconds = 4.5


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(6.0)
	if flat(home, pony.global_position) > 0.5:
		pony_to(home, 4.0)
	var to_p := player.global_position - home
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	goal = _goal_spot()
	# The bit of Canterlot road: white stones, a lamppost with a warm lamp.
	var road := (goal - home).normalized()
	var rside := Vector3(-road.z, 0, road.x)
	for k in 5:
		var st := prop(&"box", Vector3(1.6, 0.05, 0.9), Color(0.92, 0.9, 0.85), goal + road * (k * 1.0) + Vector3(0, 0.03, 0))
		st.look_at(st.global_position + road, Vector3.UP)
	var post := goal + rside * 1.4
	prop(&"cylinder", Vector3(0.12, 3.0, 0.12), Color(0.2, 0.2, 0.25), post + Vector3(0, 1.5, 0))
	prop(&"sphere", Vector3(0.5, 0.5, 0.5), Color(1.0, 0.85, 0.45), post + Vector3(0, 3.1, 0), 3.0)
	prop(&"box", Vector3(0.6, 0.08, 0.6), Color(0.2, 0.2, 0.25), post + Vector3(0, 3.4, 0))
	# The lantern and its pool of light.
	lantern = prop(&"sphere", Vector3(0.3, 0.36, 0.3), Color(1.0, 0.8, 0.4), home + right * 3.0 + Vector3(0, 1.6, 0), 3.0)
	pool = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.02
	pool.mesh = cm
	pool_mat = StandardMaterial3D.new()
	pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pool_mat.albedo_color = Color(1.0, 0.85, 0.4, 0.28)
	pool.material_override = pool_mat
	add_child(pool)
	pool.visible = false


## The road ~16 m away, on open ground with a clear walk to it (another bearing if not).
func _goal_spot() -> Vector3:
	for a in [0.0, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0, PI]:
		var d := right.rotated(Vector3.UP, a)
		var g := open_spot(home + d * 16.0, 1.5, 4.0)
		if open_line(home, g):
			return g
	return open_spot(home + right * 16.0, 1.5)


func _place_pool(at: Vector3) -> void:
	pool.visible = true
	pool.global_position = on_ground(at) + Vector3(0, 0.04, 0)
	pool.scale = Vector3(light, 1, light)


func demo(_delta: float, s: float) -> void:
	# Lost: she turns this way and that; the light drifts up; she trails after it; it goes to you.
	if s < 1.2:
		pony_face(pony.global_position + right.rotated(Vector3.UP, s * 4.0))
		lantern.global_position = home + right * 3.0 + Vector3(0, 1.6 + sin(s * 3.0) * 0.2, 0)
	elif s < 2.6:
		var k := (s - 1.2) / 1.4
		lantern.global_position = home + right * lerpf(3.0, 4.5, k) + Vector3(0, 1.6, 0)
		_place_pool(lantern.global_position)
		pony_to(home + right * 2.0, 1.6)
	else:
		var k := clampf((s - 2.6) / 1.6, 0.0, 1.0)
		var from := home + right * 4.5 + Vector3(0, 1.6, 0)
		lantern.global_position = from.lerp(player.global_position + Vector3(0, 2.2, 0), k)
		_place_pool(lantern.global_position)


func start_play() -> void:
	ring = marker(goal, Color(1.0, 0.85, 0.45))
	say("Which way is Canterlot?")


func step(delta: float, _dist: float) -> void:
	lantern.global_position = player.global_position + Vector3(0, 2.2 + sin(t * 3.0) * 0.06, 0)
	_place_pool(player.global_position)
	var d := flat(player.global_position, pony.global_position)
	if flat(pony.global_position, goal) < 1.8:
		win()
		return
	if d > light + 0.3:
		if not lost:
			lost = true
			pony_to(pony.global_position, 1.0)
			pony_act(&"sit")
			if met:
				fail()
		pool_mat.albedo_color.a = 0.18
		return
	pool_mat.albedo_color.a = 0.28
	if lost:
		lost = false
		met = true
		pony_act(&"hop")
	follow_t -= delta
	if follow_t <= 0.0:
		follow_t = 0.25
		var back := pony.global_position - player.global_position
		back.y = 0.0
		var at := player.global_position + (back.normalized() if back.length() > 0.1 else -dir) * 1.6
		if flat(at, pony.global_position) > 0.3:
			# dash_to stops 0.6 m short: aim just past where she should stand.
			pony_to(at + (at - pony.global_position).normalized() * 0.5, her_speed)


func reset_round() -> void:
	sound(&"ui_back")


func make_easier() -> void:
	light = LIGHT + 1.5
	her_speed = HER_SPEED + 0.8


func bot(want_win: bool) -> Dictionary:
	if goal == Vector3.ZERO:
		return {}
	if phase == &"show":
		return {}
	var past := goal + (goal - home).normalized() * 2.0
	if not want_win:
		if not met:
			return {"to": pony.global_position}
		return {"to": past}
	if flat(player.global_position, pony.global_position) > 3.0:
		return {"to": pony.global_position}
	return {"to": past, "speed": 2.2}
