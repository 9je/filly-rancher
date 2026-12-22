extends "res://char_games/char_game.gd"
## COCO POMMEL: her scarf, Rarity's gift. White wind streaks blow steadily one way across the
## meadow. She shows it: a gust snatches the scarf from her neck and it tumbles off downwind;
## she reaches after it. Then you: chase it. It rests on the grass a moment (a soft ring
## under it), then the next gust lifts it and it flutters on downwind; get near and it may
## skip away. Press E when it is right by you (on the grass or in the air) to catch it.
## A grab from too far away (or at it sailing high overhead) swipes at air (soft fail). Caught = win; she gets it back.

const GRAB := 1.6
const SWIPE := 4.2
const SCARF := Color(0.35, 0.8, 0.85)

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var wind := Vector3(1, 0, 0)
var scarf: Node3D
var segs: Array[Node3D] = []
var worn: Node3D
var _sk: Skeleton3D
var rest_ring: Node3D
var streaks: Array[Node3D] = []
## worn, rest, warn, fly, caught
var st: StringName = &"worn"
var st_t := 0.0
var fly_from := Vector3.ZERO
var fly_to := Vector3.ZERO
var fly_len := 0.9
var rest_len := 1.8
var teases := 3
var rng := RandomNumberGenerator.new()


func begin() -> void:
	timeout = 30.0
	show_seconds = 3.6


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)
	if worn.visible:
		_wrap_neck()


func _build() -> void:
	rng.seed = 1077
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(8.0)
	if flat(home, pony.global_position) > 0.5:
		pony_to(home, 4.0)
	var to_p := player.global_position - home
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	wind = _wind_dir()
	scarf = Node3D.new()
	add_child(scarf)
	worn = model(&"scarf_worn", pony.global_position)
	tint(worn, SCARF, 0.12)
	for k in 5:
		var c := SCARF if k % 4 != 0 else Color(1.0, 0.55, 0.7)
		var sg := part(&"scarf_seg", scarf, Vector3(0, 0, 0.46 * k))
		tint(sg, c, 0.12)
		if k % 4 == 0:
			# Tassels at both ends.
			var fr := part(&"scarf_fringe", sg, Vector3(0, 0, -0.25 if k == 0 else 0.25))
			fr.rotation.y = PI if k == 0 else 0.0
			tint(fr, c, 0.12)
		segs.append(sg)
	for k in 14:
		var s := model(&"wind_curl", Vector3.ZERO)
		tint(s, Color(0.95, 0.99, 1.0), 0.35)
		s.look_at(s.global_position + wind, Vector3.UP) if s.is_inside_tree() else null
		streaks.append(s)
		_reset_streak(s, rng.randf() * 20.0)
	rest_ring = marker(home, Color(0.6, 0.95, 1.0))
	rest_ring.scale = Vector3(1.2, 1, 1.2)
	rest_ring.visible = false
	_wear()


## Downwind is open: the bearing with the longest clear run from her.
func _wind_dir() -> Vector3:
	for a in [0.0, PI, 0.7, -0.7, PI - 0.7, PI + 0.7]:
		var d := right.rotated(Vector3.UP, a)
		if open_line(home, home + d * 14.0) and is_open(home + d * 14.0, 1.0):
			return d
	return right


func _reset_streak(s: Node3D, along: float) -> void:
	var side := Vector3(-wind.z, 0, wind.x)
	var p := home - wind * 10.0 + wind * along + side * rng.randf_range(-9.0, 9.0)
	s.global_position = on_ground(p) + Vector3(0, rng.randf_range(0.4, 2.4), 0)
	s.look_at(s.global_position + wind, Vector3.UP)


func _wear() -> void:
	st = &"worn"
	scarf.global_position = pony.global_position + Vector3(0, 1.05, 0)


func _lift(dist_m: float, shy := Vector3.ZERO) -> void:
	st = &"fly"
	st_t = 0.0
	rest_ring.visible = false
	fly_from = scarf.global_position
	var side := Vector3(-wind.z, 0, wind.x) * rng.randf_range(-1.5, 1.5)
	var tgt := fly_from + (wind + shy).normalized() * dist_m + side
	# Too far from her: the wind swings round and blows it back (it never leaves the meadow).
	if flat(tgt, home) > 16.0:
		wind = -wind
		tgt = fly_from + wind * dist_m + side
	fly_to = open_spot(tgt, 0.8, 4.0)
	sound(&"ui_move", fly_from)


func _joint(k: int, flap: float) -> Vector3:
	return Vector3(0, sin(t * 12.0 + k * 1.2) * 0.1 * flap * k, 0.46 * k - 0.23)


## The wound scarf on her neck, following it as she nods and hops.
func _wrap_neck() -> void:
	var at := pony.global_position + way_of(pony) * 0.3 + Vector3(0, 1.15, 0)
	var up := Vector3.UP
	if _sk == null:
		var found := pony.find_children("*", "Skeleton3D", true, false)
		_sk = found[0] as Skeleton3D if not found.is_empty() else null
	if _sk != null:
		var lo := _sk.find_bone("DEF_Neck")
		var hi := _sk.find_bone("DEF_Head")
		if lo >= 0 and hi >= 0:
			var a := _sk.global_transform * _sk.get_bone_global_pose(lo).origin
			var b := _sk.global_transform * _sk.get_bone_global_pose(hi).origin
			at = a.lerp(b, 0.4)
			up = (b - a).normalized()
	var x := up.cross(way_of(pony)).normalized()
	worn.global_transform = Transform3D(Basis(x, up, x.cross(up)), at)


func _scarf(delta: float) -> void:
	st_t += delta
	# Round her neck it is the wound scarf; loose, one strip of knit bending through its joints.
	var on_her := st == &"worn" or st == &"caught"
	worn.visible = on_her
	scarf.visible = not on_her
	var flap := 1.0 if st == &"fly" or st == &"warn" else 0.08
	for k in segs.size():
		var a := _joint(k, flap)
		var b := _joint(k + 1, flap)
		segs[k].position = (a + b) * 0.5
		segs[k].rotation.x = -atan2(b.y - a.y, b.z - a.z)
	scarf.look_at(scarf.global_position + wind, Vector3.UP)
	match st:
		&"worn":
			scarf.global_position = pony.global_position + Vector3(0, 1.05, 0)
		&"fly":
			var k := clampf(st_t / fly_len, 0.0, 1.0)
			var p := fly_from.lerp(on_ground(fly_to) + Vector3(0, 0.1, 0), k)
			p.y += sin(k * PI) * 1.6
			p += Vector3(-wind.z, 0, wind.x) * sin(k * TAU) * 0.6
			scarf.global_position = p
			if k >= 1.0:
				st = &"rest"
				st_t = 0.0
				rest_ring.visible = true
				rest_ring.global_position = on_ground(scarf.global_position) + Vector3(0, 0.05, 0) + scarf.global_basis.z * 0.9
		&"rest":
			pass
		&"warn":
			scarf.global_position.y = ground(scarf.global_position.x, scarf.global_position.z) + 0.1 + absf(sin(st_t * 20.0)) * 0.15
	# The steady wind: streaks run downwind and wrap.
	for s in streaks:
		var spd := 9.0 if st == &"warn" or st == &"fly" else 5.0
		s.global_position += wind * spd * delta
		if (s.global_position - home).dot(wind) > 12.0:
			_reset_streak(s, 0.0)


func demo(delta: float, s: float) -> void:
	if st == &"worn" and s > 0.8:
		_lift(7.0)
		pony_act(&"startle")
	if s > 2.2 and s < 2.3:
		pony_face(scarf.global_position)
		pony_to(home + wind * 1.5, 2.0)
	_scarf(delta)


func start_play() -> void:
	say("My scarf!")


func step(delta: float, _dist: float) -> void:
	_scarf(delta)
	var d := flat(player.global_position, scarf.global_position)
	if st == &"rest" or st == &"warn":
		# Get close and it skips away from you on a puff (three times); otherwise the next
		# gust (a flutter first) takes it after a rest.
		if teases > 0 and d < 2.8:
			teases -= 1
			var away := scarf.global_position - player.global_position
			away.y = 0.0
			_lift(rng.randf_range(4.5, 6.0), away.normalized() * 0.8)
		elif st == &"rest" and st_t >= rest_len:
			st = &"warn"
			st_t = 0.0
		elif st == &"warn" and st_t >= 0.45:
			_lift(rng.randf_range(4.0, 5.5))


func can_act() -> bool:
	return st != &"caught" and st != &"worn" and flat(player.global_position, scarf.global_position) < SWIPE


## Within reach: close, and low enough to grab (high in a gust it sails over you); not out of the
## air until it has given you the slip three times (reel 2026-12-22: caught in five seconds).
func _reachable() -> bool:
	return (teases <= 0 or st != &"fly") and flat(player.global_position, scarf.global_position) <= GRAB \
		and scarf.global_position.y - ground(scarf.global_position.x, scarf.global_position.z) < 1.0


func act() -> void:
	if not _reachable():
		fail()
		return
	st = &"caught"
	rest_ring.visible = false
	_scarf(0.0)
	scarf.global_position = pony.global_position + Vector3(0, 1.05, 0)
	sound(&"sparkle", pony.global_position)
	win()


func reset_round() -> void:
	# A swipe at air: the scarf flutters on, a little gust puff.
	pony_act(&"shake")


func make_easier() -> void:
	rest_len = 3.0
	teases = 0
	fly_len = 1.5


func bot(want_win: bool) -> Dictionary:
	if scarf == null or phase == &"show":
		return {}
	var at := scarf.global_position
	if want_win:
		return {"to": at, "act": _reachable() and flat(player.global_position, at) < 1.2 and int(t * 4.0) % 2 == 0}
	# Wrong: grab from too far away, never closing in.
	var d := flat(player.global_position, at)
	return {"to": at if d > 3.4 else Vector3.INF, "act": d > 2.2 and int(t * 2.0) % 2 == 0}
