extends "res://char_games/char_game.gd"
## BON BON: the secret agent. Tail her to her dead drop without being seen. Her view is a
## translucent wedge on the ground in front of her. She shows it first: she scans the
## meadow and the wedge catches a little bird, which flees. Then she sets off; a glowing ring
## trails behind her (where a good tail walks). Every few steps she stops, her wedge folds
## away and opens again BEHIND her: step out of it. Inside the wedge = spotted: the wedge
## flashes red, she rears and starts the route over (soft fail). She waits for you if you
## fall far behind. She reaches the mailbox unseen = win.

const R := 7.0
const HALF := deg_to_rad(30.0)
const WALK := 2.2

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var route: Array[Vector3] = []
var wp := 1
var cone: MeshInstance3D
var cone_mat: StandardMaterial3D
var cone_yaw := 0.0
var cone_k := 1.0
var heading := Vector3(0, 0, -1)
var trail: MeshInstance3D
var decoy: MeshInstance3D
var decoy_gone := false
## walk, wind (folding the forward wedge), turn (opening behind), hold, back, wait
var st: StringName = &"walk"
var st_t := 0.0
var next_look := 3.0
var hold_len := 1.6
var red_t := 0.0
var looks := 0


func begin() -> void:
	timeout = 35.0
	show_seconds = 3.6


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	var o := arena(6.0)
	if flat(o, pony.global_position) > 0.5:
		pony.global_position = o
	var to_p := player.global_position - o
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	route = _route(o)
	# The dead drop: a mailbox on a post, a little purple flag.
	var last: Vector3 = route[route.size() - 1]
	var end: Vector3 = last + (last - route[route.size() - 2]).normalized() * 1.2
	prop(&"box", Vector3(0.12, 1.1, 0.12), Color(0.35, 0.25, 0.18), end + Vector3(0, 0.55, 0))
	prop(&"box", Vector3(0.45, 0.35, 0.6), Color(0.3, 0.35, 0.6), end + Vector3(0, 1.25, 0))
	prop(&"box", Vector3(0.04, 0.25, 0.16), Color(0.75, 0.3, 0.85), end + Vector3(0.26, 1.45, 0), 1.0)
	# Her view wedge.
	cone = MeshInstance3D.new()
	cone.mesh = _wedge()
	cone_mat = StandardMaterial3D.new()
	cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone_mat.albedo_color = Color(0.55, 0.55, 1.0, 0.38)
	cone.material_override = cone_mat
	add_child(cone)
	# The bird her wedge will catch in the show.
	decoy = prop(&"sphere", Vector3(0.35, 0.3, 0.35), Color(0.95, 0.75, 0.3), o + right * 4.0 + Vector3(0, 0.18, 0))
	prop(&"sphere", Vector3(0.12, 0.12, 0.12), Color(0.95, 0.5, 0.2), decoy.global_position + Vector3(0, 0.18, 0)).reparent(decoy)
	cone_yaw = _yaw_of(-dir)
	heading = -dir
	_place_cone()


## Her walk: away from you, zig-zagging; turned to another bearing if a leg would run through
## a tree or a wall (open_line), every stop on open ground (open_spot).
func _route(o: Vector3) -> Array[Vector3]:
	var shape := [Vector2(0, 0), Vector2(3.0, 6.0), Vector2(-2.0, 12.0), Vector2(1.5, 18.0), Vector2(0, 23.0)]
	var best: Array[Vector3] = []
	for a in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		var fwd := (-dir).rotated(Vector3.UP, a)
		var side := Vector3(-fwd.z, 0, fwd.x)
		var pts: Array[Vector3] = []
		for sp: Vector2 in shape:
			pts.append(open_spot(o + fwd * sp.y + side * sp.x, 1.0, 2.0) if sp.y > 0.0 else on_ground(o))
		var ok := true
		for i in pts.size() - 1:
			if not open_line(pts[i], pts[i + 1]):
				ok = false
				break
		if best.is_empty():
			best = pts
		if ok:
			return pts
	return best


func _wedge() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := 18
	for i in n:
		var a0 := -HALF + 2.0 * HALF * float(i) / n
		var a1 := -HALF + 2.0 * HALF * float(i + 1) / n
		v.append(Vector3.ZERO)
		v.append(Vector3(sin(a0), 0, -cos(a0)))
		v.append(Vector3(sin(a1), 0, -cos(a1)))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func _yaw_of(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


func _cone_dir() -> Vector3:
	return Vector3(-sin(cone_yaw), 0, -cos(cone_yaw))


func _place_cone() -> void:
	cone.global_position = on_ground(pony.global_position) + Vector3(0, 0.06, 0)
	cone.rotation = Vector3(0, cone_yaw, 0)
	var r := maxf(R * cone_k, 0.01)
	cone.scale = Vector3(r, 1, r)
	cone_mat.albedo_color = Color(1.0, 0.25, 0.25, 0.5) if red_t > 0.0 else Color(0.55, 0.55, 1.0, 0.38)


func _in_cone(p: Vector3) -> bool:
	var d := p - pony.global_position
	d.y = 0.0
	if d.length() > R * cone_k or cone_k < 0.15:
		return false
	return d.length() < 0.8 or _cone_dir().angle_to(d.normalized()) < HALF


func demo(delta: float, s: float) -> void:
	red_t = maxf(red_t - delta, 0.0)
	# She scans from away-from-you round to her right, and her wedge finds the bird.
	var k := clampf(s / 2.2, 0.0, 1.0)
	cone_yaw = lerp_angle(_yaw_of(-dir), _yaw_of(right), smoothstep(0.0, 1.0, k))
	pony_face(pony.global_position + _cone_dir())
	if not decoy_gone and _in_cone(decoy.global_position):
		decoy_gone = true
		red_t = 0.6
		pony_act(&"startle")
		sound(&"ui_denied")
		var tw := decoy.create_tween()
		tw.tween_property(decoy, "global_position", decoy.global_position + Vector3(0, 4, 0) + right * 3.0, 0.9)
		tw.tween_callback(decoy.hide)
	_place_cone()


func start_play() -> void:
	trail = marker(pony.global_position + dir * 5.0, Color(0.75, 0.55, 1.0))
	heading = (route[1] - route[0]).normalized()
	cone_yaw = _yaw_of(heading)
	cone_k = 0.0
	st = &"back"
	st_t = 0.0
	say("Nothing to see here.")


func _go() -> void:
	pony_to(route[wp], WALK)


func step(delta: float, _dist: float) -> void:
	red_t = maxf(red_t - delta, 0.0)
	st_t += delta
	var pp := pony.global_position
	var far := flat(player.global_position, pp) > 13.0
	match st:
		&"walk":
			var to: Vector3 = route[wp] - pp
			to.y = 0.0
			if to.length() > 0.3:
				heading = to.normalized()
			cone_yaw = lerp_angle(cone_yaw, _yaw_of(heading), minf(delta * 8.0, 1.0))
			if flat(pp, route[wp]) < 0.9:
				wp += 1
				if wp >= route.size():
					win()
					return
				_go()
			elif far:
				_to_state(&"wait")
				pony_to(pp, WALK)
			elif st_t >= next_look:
				_to_state(&"wind")
				pony_to(pp, WALK)
				pony_act(&"look")
		&"wait":
			if not far:
				_to_state(&"walk")
				_go()
		&"wind":
			cone_k = 1.0 - clampf(st_t / 0.5, 0.0, 1.0)
			if st_t >= 0.6:
				cone_yaw = _yaw_of(-heading)
				pony_face(pp - heading)
				_to_state(&"turn")
		&"turn":
			cone_k = clampf(st_t / 0.6, 0.0, 1.0)
			if st_t >= 0.6:
				_to_state(&"hold")
		&"hold":
			if st_t >= hold_len:
				_to_state(&"fold")
		&"fold":
			cone_k = 1.0 - clampf(st_t / 0.3, 0.0, 1.0)
			if st_t >= 0.3:
				cone_yaw = _yaw_of(heading)
				_to_state(&"back")
		&"back":
			cone_k = clampf(st_t / 0.3, 0.0, 1.0)
			if st_t >= 0.3:
				looks += 1
				next_look = [2.6, 3.4, 2.2, 3.0][looks % 4]
				_to_state(&"walk")
				_go()
	_place_cone()
	if trail != null:
		trail.global_position = on_ground(pp - heading * 5.0) + Vector3(0, 0.05, 0)
	if red_t <= 0.0 and _in_cone(player.global_position):
		fail()


func _to_state(s: StringName) -> void:
	st = s
	st_t = 0.0


func reset_round() -> void:
	red_t = 1.2
	pony_act(&"rear")
	pony.global_position = route[0]
	pony_to(route[0], WALK)
	wp = 1
	heading = (route[1] - route[0]).normalized()
	cone_yaw = _yaw_of(heading)
	cone_k = 1.0
	_to_state(&"walk")
	next_look = 2.0
	_place_cone()


func make_easier() -> void:
	hold_len = 1.1


func bot(want_win: bool) -> Dictionary:
	if route.is_empty():
		return {}
	var pp := pony.global_position
	if not want_win:
		return {"to": pp + _cone_dir() * 3.0}
	if st == &"walk" or st == &"wait" or st == &"back":
		return {"to": pp - heading * 5.0}
	var side := Vector3(-heading.z, 0, heading.x)
	return {"to": pp - heading * 4.0 + side * 6.0}
