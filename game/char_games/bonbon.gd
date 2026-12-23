extends "res://char_games/char_game.gd"
## BON BON: the secret agent. Tail her to her dead drop without being seen. Her view is a
## searchlight's wedge painted on the ground in front of her. She shows it first: she scans the
## meadow and the wedge catches a little bird, which flees. Then she sets off; a glowing ring
## trails behind her (where a good tail walks). Every few steps she stops, her wedge folds
## away and opens again BEHIND her: step out of it. Inside the wedge = spotted: the wedge
## flashes red, she rears, folds it away and will not move on until you have slipped round
## behind her again; from then on she looks back sooner (soft fail). She waits for you if you
## fall far behind. She reaches the mailbox unseen = win.

const R := 7.0
const Critters := preload("res://encounters/critters.gd")
const POSTBOX := preload("res://assets/models/postbox.glb")
const HALF := deg_to_rad(30.0)
const WALK := 2.2
const WARY_MOST := 8.0
const SEES := Color(0.5, 0.3, 1.0)
const SPOTTED := Color(1.0, 0.16, 0.2)

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var route: Array[Vector3] = []
var wp := 1
var cone: Decal
var cone_yaw := 0.0
var cone_k := 1.0
var heading := Vector3(0, 0, -1)
var trail: Node3D
var decoy: Node3D
var decoy_gone := false
## walk, wind (folding the forward wedge), turn (opening behind), hold, back, wait, wary
var st: StringName = &"walk"
var st_t := 0.0
var next_look := 3.0
var hold_len := 1.6
var red_t := 0.0
var looks := 0


func begin() -> void:
	timeout = 35.0
	show_seconds = 3.6


func arena_size() -> float:
	return 6.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	var o := arena(arena_size())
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
	# (The modelled ranch postbox, game/assets/models/postbox.glb: playtest 2026-12-20 G11.)
	var box := POSTBOX.instantiate() as Node3D
	add_child(box)
	box.global_position = end
	# Its door (+Z) back toward the route.
	box.look_at(end + (last - route[route.size() - 2]).normalized(), Vector3.UP)
	ToonStyler.style(box, &"prop", {})
	# Her view wedge.
	cone = ground_cue(o, SEES, R, 1.6)
	cone.texture_albedo = GroundCueScript.beam(HALF)
	cone.texture_emission = GroundCueScript.beam(HALF, true)
	# The bird her wedge will catch in the show.
	# (A modelled songbird, encounters/critters.gd, not a ball: playtest 2026-12-20 G11.)
	decoy = Critters.bird(Color(0.98, 0.78, 0.2))
	add_child(decoy)
	decoy.global_position = on_ground(o + right * 4.0)
	decoy.scale = Vector3.ONE * 2.2
	decoy.look_at(decoy.global_position - right, Vector3.UP)
	cone_yaw = _yaw_of(-dir)
	heading = -dir
	_place_cone()


## Her walk: away from you, four legs, picked one at a time so each is a line she and you can both
## walk. (One fixed zigzag turned to ten bearings found no clean way among the Lake's trees and
## houses, and she led you into them: lost at all four of her own spots, 2026-12-22.)
const LEGS := [6.5, 6.0, 6.0, 5.5]
var _tried_legs := 0


func _route(o: Vector3) -> Array[Vector3]:
	var best: Array[Vector3] = [on_ground(o)]
	for scale: float in [1.0, 0.75]:
		for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, 3.1]:
			_tried_legs = 0
			var pts: Array[Vector3] = [on_ground(o)]
			if _legs_on(pts, (-dir).rotated(Vector3.UP, a), scale, 1.0):
				return pts
			if pts.size() > best.size():
				best = pts
	# Boxed in: whatever legs there were, then on past the last one.
	while best.size() < 3:
		best.append(open_spot(best[best.size() - 1] - dir * 5.0, 1.0, 3.0))
	return best


## Add legs to `pts` until there are four. False leaves the longest walk found in `pts`.
func _legs_on(pts: Array[Vector3], fwd: Vector3, scale: float, turn: float) -> bool:
	if pts.size() > LEGS.size():
		return true
	var longest := pts.duplicate()
	var from: Vector3 = pts[pts.size() - 1]
	for bend: float in [0.45, -0.45, 0.0, 0.9, -0.9]:
		_tried_legs += 1
		if _tried_legs > 60:
			break
		var way := fwd.rotated(Vector3.UP, bend * turn)
		var to := from + way * float(LEGS[pts.size() - 1]) * scale
		if not is_open(to, 1.0) or not _walkable(from, to):
			continue
		# Never round the corner of a house: you cut the turn five metres behind her, and walked
		# into its wall while she finished alone (filmed 2026-12-22).
		if pts.size() > 1 and not open_line(pts[pts.size() - 2], to):
			continue
		# Not back over where she has been: you are there.
		var near := false
		for k in pts.size() - 1:
			near = near or flat(pts[k], to) < 5.0
		if near:
			continue
		var more: Array[Vector3] = pts.duplicate()
		more.append(on_ground(to))
		var done := _legs_on(more, way, scale, -turn)
		if done or more.size() > longest.size():
			longest = more
		if done:
			pts.assign(longest)
			return true
	pts.assign(longest)
	return false


## Open for the width of a pony, and never up a hillside (her tail lost her with his nose in the
## slope, filmed 2026-12-22).
func _walkable(a: Vector3, b: Vector3) -> bool:
	var d := (b - a)
	d.y = 0.0
	var side := Vector3(-d.z, 0, d.x).normalized() * 0.6
	return open_line(a, b) and open_line(a + side, b + side) and open_line(a - side, b - side) \
		and _steepest(a, b) < 0.35


## The steepest metre between two points: rise over run.
func _steepest(a: Vector3, b: Vector3) -> float:
	var n := maxi(int(Vector2(b.x - a.x, b.z - a.z).length()), 1)
	var out := 0.0
	var prev := on_ground(a)
	for i in n:
		var p := on_ground(a.lerp(b, float(i + 1) / n))
		out = maxf(out, absf(p.y - prev.y) / maxf(Vector2(p.x - prev.x, p.z - prev.z).length(), 0.1))
		prev = p
	return out


static func _yaw_of(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


func _cone_dir() -> Vector3:
	return Vector3(-sin(cone_yaw), 0, -cos(cone_yaw))


func _place_cone() -> void:
	cone.global_position = on_ground(pony.global_position)
	cone.rotation = Vector3(0, cone_yaw, 0)
	var r := maxf(R * cone_k, 0.05)
	cone.size = Vector3(r * 2.0, 5.0, r * 2.0)
	# Red pulses, so it cannot be taken for the calm color.
	cone.modulate = SPOTTED * (0.8 + 0.4 * absf(sin(red_t * 14.0))) if red_t > 0.0 else SEES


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
		decoy.look_at(decoy.global_position + Vector3(0, 4, 0) + right * 3.0, Vector3.UP)
		Critters.flap(decoy, 1.1, 5.5, 0.9)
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


var _stuck_t := 0.0
var _hidden_t := 0.0
var _held_up := 0
## Seconds in which she looks past you, once she has let it go by herself.
var _grace := 0.0
var _last_at := Vector3.INF


## Walking and getting nowhere for a second.
func _stuck(delta: float) -> bool:
	var at := pony.global_position
	if _last_at != Vector3.INF and flat(at, _last_at) < WALK * delta * 0.25:
		_stuck_t += delta
	else:
		_stuck_t = maxf(0.0, _stuck_t - delta)
	_last_at = at
	return _stuck_t > 1.0


func step(delta: float, _dist: float) -> void:
	red_t = maxf(red_t - delta, 0.0)
	st_t += delta
	var pp := pony.global_position
	# Lost: too far behind, or a wall between you for most of a second. She waits; a tail is followed.
	_hidden_t = 0.0 if open_line(player.global_position, pp) else _hidden_t + delta
	# Hard on her heels you are not lost, whatever little bank or trunk is between: she waited there for
	# you for ever, and you stood where a good tail stands (filmed at (40, -42), 2026-12-22).
	var gap := flat(player.global_position, pp)
	var far := gap > 13.0 or gap > 6.5 and _hidden_t > 0.8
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
			elif not pony.call("is_dashing") or _stuck(delta):
				# Her walk gave out short of the corner (a trunk, a rise, twelve seconds): on she
				# goes; held up for good, she cuts to the next corner (N32: she stood there for ever).
				_stuck_t = 0.0
				if _held_up >= 2 and wp < route.size() - 1:
					wp += 1
					_held_up = 0
				# Held up on the very last leg: near enough. (She stood there for ever, 2026-12-21.)
				elif _held_up >= 3:
					win()
					return
				_held_up += 1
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
		&"wary":
			cone_k = maxf(cone_k - delta * 3.0, 0.0) if red_t <= 0.6 else cone_k
			# Behind her, and not on her tail: she lets it go and walks on.
			var off := player.global_position - pp
			off.y = 0.0
			# With no way round her (a wall, a bank) she lets it go by herself after a while.
			if st_t >= WARY_MOST or st_t >= 1.4 and off.length() > 2.0 and heading.dot(off.normalized()) < 0.2:
				if st_t >= WARY_MOST:
					_grace = 3.0
				cone_yaw = _yaw_of(heading)
				pony_face(pp + heading)
				_to_state(&"back")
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
				next_look = maxf([2.6, 3.4, 2.2, 3.0][looks % 4] - 0.3 * minf(misses, 3), 1.6)
				_to_state(&"walk")
				_go()
	_place_cone()
	if trail != null:
		trail.global_position = on_ground(pp - heading * 5.0) + Vector3(0, 0.05, 0)
		# Gone while she looks back: the good place to walk is not a good place to stand.
		trail.visible = st in [&"walk", &"wait", &"back", &"wary"]
	_grace = maxf(_grace - delta, 0.0)
	if red_t <= 0.0 and _grace <= 0.0 and st != &"wary" and _in_cone(player.global_position):
		fail()


func _to_state(s: StringName) -> void:
	st = s
	st_t = 0.0


## SHE CARRIES ON FROM WHERE SHE IS (playtest 2026-12-21 N32, "bonbon was broken and impossible
## to catch"). She used to jump back to the start of her walk, facing along it: you, some way
## down it behind where she had been, now stood in front of her and were seen again at once.
func reset_round() -> void:
	red_t = 1.2
	pony_to(pony.global_position, WALK)
	pony_face(player.global_position)
	pony_act(&"rear")
	looks += 1
	_to_state(&"wary")


func make_easier() -> void:
	hold_len = 1.1


func bot(want_win: bool) -> Dictionary:
	if route.is_empty():
		return {}
	var pp := pony.global_position
	if not want_win:
		return {"to": pp + _cone_dir() * 3.0}
	if st == &"walk" or st == &"wait" or st == &"back" or st == &"wary":
		return {"to": pp - heading * 5.0}
	var side := Vector3(-heading.z, 0, heading.x)
	return {"to": pp - heading * 4.0 + side * 6.0}
