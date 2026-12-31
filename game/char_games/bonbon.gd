extends "res://char_games/char_game.gd"
## BON BON: the secret agent, on her way to her dead drop, and you are a bush. Follow her. She stops, up go her
## ears, and round she turns: STAND STILL. A bush that stands still is a bush. Move, and she has seen you (soft
## fail: she stares a moment, shakes her head and walks on). She waits if you fall far behind.
## Every time she turns and finds only bushes, there is ONE MORE BUSH beside you: that is how far you are. At three she
## counts them. (Owner 2026-12-26: "Bonbon game still werid". It was over only at a mailbox, and only if she had looked
## round three times by then; short of that she said "Not yet..." and went all the way back, and nothing told you why. The
## wiki, "Slice of Life": she is Special Agent Sweetie Drops, and the one she kept it from is Lyra, whom she lives with.)
## SHOW: another bush is after her already. It does not stand still. There was a bird in it.
## (Rewritten 2026-12-24, owner: "still not working not clear". You had to keep out of a wedge of light that
## folded up in front of her and opened behind her.)

const LookHere := preload("res://world/look_here.gd")
const R := 6.0
const Critters := preload("res://encounters/critters.gd")
const HALF := deg_to_rad(30.0)
const WALK := 2.2
## Moving faster than this while she looks, for longer than a slip of the hoof.
const MOVES := 0.7
const SLIP := 0.18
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
## The bush on you, and the one the bird is in.
var bush: Node3D
var other_bush: Node3D
var _bush_y := 0.5
var _moved := 0.0
var _said_bush := false
## walk, wind (folding the forward wedge), turn (opening behind), hold, back, wait, wary
var st: StringName = &"walk"
var st_t := 0.0
var next_look := 3.0
var hold_len := 1.6
var red_t := 0.0
var looks := 0


func begin() -> void:
	# (Her count looks straight at you: you are what there is to see.)
	shot_fades = false
	timeout = 35.0
	show_seconds = 5.0


func arena_size() -> float:
	return 6.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)


func her_place() -> Vector3:
	return route[0] if _built else Vector3.INF


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	var o := arena(arena_size())
	var to_p := player.global_position - o
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	route = _route(o)
	# Her view wedge.
	cone = ground_cue(o, SEES, R, 1.6)
	cone.texture_albedo = GroundCueScript.beam(HALF)
	cone.texture_emission = GroundCueScript.beam(HALF, true)
	# The bird she will catch in the show, in its bush.
	# (A modelled songbird, encounters/critters.gd, not a ball: playtest 2026-12-20 G11.)
	decoy = Critters.bird(Color(0.98, 0.78, 0.2))
	add_child(decoy)
	decoy.global_position = on_ground(o + dir * 4.5 + right * 1.2)
	decoy.scale = Vector3.ONE * 2.2
	decoy.look_at(decoy.global_position - dir, Vector3.UP)
	other_bush = model(&"wild_bush", decoy.global_position, 0.75)
	cone_yaw = _yaw_of(-dir)
	heading = -dir
	cone_k = 0.0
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


func demo(delta: float, s: float) -> void:
	red_t = maxf(red_t - delta, 0.0)
	# On she walks, and a bush after her.
	if looks == 0:
		looks = 1
		pony_to(route[0].lerp(route[1], 0.35), WALK * 0.7)
	if s < 1.7:
		cone_yaw = _yaw_of((route[1] - route[0]).normalized())
	elif looks == 1:
		looks = 2
		pony_to(pony.global_position, WALK)
		pony_act(&"look")
		sound(&"card_flip")
	elif s >= 2.1:
		# Round she comes, and it is still coming.
		var to := (decoy.global_position - pony.global_position) * Vector3(1, 0, 1)
		if looks == 2:
			looks = 3
			pony_face(decoy.global_position)
		if not decoy_gone:
			cone_yaw = _yaw_of(to.normalized())
			cone_k = clampf((s - 2.1) / 0.4, 0.0, 1.0)
	if not decoy_gone:
		var on := decoy.global_position + (pony.global_position - decoy.global_position).normalized() * delta * 1.5
		decoy.global_position = on_ground(on) if flat(on, pony.global_position) > 2.2 else decoy.global_position
		other_bush.global_position = decoy.global_position + Vector3(0, 0.12 + 0.14 * absf(sin(s * 9.0)), 0)
		if s >= 3.0:
			decoy_gone = true
			red_t = 0.9
			say("That bush MOVED!")
			sound(&"ui_denied")
			burst(decoy.global_position + Vector3(0, 0.6, 0), Color(0.45, 0.75, 0.3), 12, 0.09)
			var up := decoy.global_position + Vector3(0, 6, 0) + right * 4.0
			decoy.look_at(up, Vector3.UP)
			Critters.flap(decoy, 1.4, 6.0, 1.2)
			var tw := decoy.create_tween()
			tw.tween_property(decoy, "global_position", up, 1.1)
			tw.tween_callback(decoy.hide)
	else:
		# The bush is free. It is yours now.
		var k := clampf((s - 3.7) / 0.9, 0.0, 1.0)
		if k > 0.0:
			var from := on_ground(decoy_at())
			other_bush.global_position = from.lerp(player.global_position, k) + Vector3(0, 0.5 * k + 3.0 * sin(k * PI), 0)
			other_bush.scale = Vector3.ONE * lerpf(0.75, WORN, k)
		cone_k = maxf(cone_k - delta * 2.0, 0.0) if s > 3.8 else cone_k
	_place_cone()


var _decoy_from := Vector3.INF
const WORN := 0.95


## Where the bush was left when its bird flew.
func decoy_at() -> Vector3:
	if _decoy_from == Vector3.INF:
		_decoy_from = other_bush.global_position
	return _decoy_from


func start_play() -> void:
	looks = 0
	if is_instance_valid(decoy):
		decoy.hide()
	bush = other_bush
	bush.scale = Vector3.ONE * WORN
	sound(&"scoop_pop", player.global_position)
	burst(player.global_position + Vector3(0, 0.8, 0), Color(0.45, 0.75, 0.3), 10, 0.08)
	trail = marker(pony.global_position + dir * 4.0)
	heading = (route[1] - route[0]).normalized()
	cone_yaw = _yaw_of(heading)
	cone_k = 0.0
	red_t = 0.0
	st = &"back"
	st_t = 0.0
	say("Bushes stand still.")
	LookHere.at(self, pony.global_position)


## Up on your back while you walk, legs and all; down over you to the grass when you stand.
func _wear(delta: float) -> void:
	if bush == null or not is_instance_valid(bush):
		return
	var v: Vector3 = player.get(&"velocity")
	var speed := Vector2(v.x, v.z).length()
	_moved = _moved + delta if speed > MOVES else 0.0
	_bush_y = lerpf(_bush_y, 0.45 if speed > 0.3 else 0.0, 1.0 - exp(-delta * 12.0))
	var bob := 0.07 * absf(sin(t * 11.0)) if speed > 0.3 else 0.0
	bush.global_position = player.global_position + Vector3(0, _bush_y + bob, 0)
	bush.rotation.z = 0.06 * sin(t * 11.0) if speed > 0.3 else 0.0


func _go() -> void:
	pony_to(route[wp], WALK)


## How often she has looked round at a bush, and how often it takes before she trusts the place.
var fooled := 0
const ENOUGH := 3


## At the end of her round: back along it.
func _there() -> void:
	route.reverse()
	wp = 1


func _enough() -> int:
	return ENOUGH - 1 if eased else ENOUGH


## The ones that have come along: {"m" the bush, "side" where beside you, "hop"}.
var others: Array[Dictionary] = []
const BESIDE: Array[Vector2] = [Vector2(1.7, 0.1), Vector2(-1.7, 0.2), Vector2(3.3, 0.5)]


func _one_more() -> void:
	var k := others.size()
	if k >= BESIDE.size():
		return
	var m := model(&"wild_bush", _beside(k), 0.1)
	m.rotation.y = 1.9 * (k + 1)
	others.append({"m": m, "hop": 0.0})
	m.create_tween().tween_property(m, "scale", Vector3.ONE * (0.8 - 0.07 * k), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sound(&"scoop_pop", m.global_position)
	burst(m.global_position + Vector3(0, 0.6, 0), Color(0.45, 0.75, 0.3), 8, 0.08)


## In a row across her way with you, so that she sees them all and none is before your eyes.
func _beside(k: int) -> Vector3:
	var to := (pony.global_position - player.global_position) * Vector3(1, 0, 1)
	to = to.normalized() if to.length() > 0.3 else heading
	var side := Vector3(-to.z, 0, to.x)
	return on_ground(player.global_position + side * BESIDE[k].x - to * BESIDE[k].y)


## Her count is seen as she sees it: over her shoulder, all of them in a row.
func play_shot() -> Array:
	if st != &"count":
		# (She was off the edge of the picture, and you had your back to her: 2026-12-31.)
		return LookHere.opening(self, pony.global_position)
	var to := ((player.global_position - pony.global_position) * Vector3(1, 0, 1)).normalized()
	var side := Vector3(-to.z, 0, to.x)
	for s: float in [1.0, -1.0]:
		var at := pony.global_position - to * 2.6 + side * 1.3 * s + Vector3(0, 2.1, 0)
		if open_line(at, player.global_position):
			return [at, player.global_position + Vector3(0, 0.7, 0)]
	return []


## They go when you go, each on its own hooves, and stand when you stand.
func _come_along(delta: float) -> void:
	for k in others.size():
		var o := others[k]
		var m: Node3D = o["m"]
		if not is_instance_valid(m):
			continue
		var here := on_ground(m.global_position)
		var to := _beside(k)
		var going := flat(here, to) > (0.25 if float(o["hop"]) > 0.0 else 0.8) and not st in [&"turn", &"hold", &"count"]
		o["hop"] = float(o["hop"]) + delta if going else 0.0
		if going:
			here = on_ground(here.move_toward(to, delta * 6.5))
		m.global_position = here + Vector3(0, 0.25 * absf(sin(float(o["hop"]) * 10.0 + k)), 0)


var _stuck_t := 0.0
var _hidden_t := 0.0
var _held_up := 0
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
	_wear(delta)
	_come_along(delta)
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
					_there()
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
					_held_up = 0
					_there()
				_held_up += 1
				_go()
			elif far:
				_to_state(&"wait")
				pony_to(pp, WALK)
			elif st_t >= next_look:
				_to_state(&"wind")
				pony_to(pp, WALK)
				pony_act(&"look")
				sound(&"card_flip")
				glint(pp + Vector3(0, 2.1, 0), SEES)
				if looks == 0:
					say("...Hello?")
		&"wait":
			if not far:
				_to_state(&"walk")
				_go()
		&"wary":
			# A long look at a bush. No. It is a bush.
			cone_k = maxf(cone_k - delta * 3.0, 0.0) if red_t <= 0.4 else cone_k
			if st_t >= 1.6:
				cone_yaw = _yaw_of(heading)
				pony_face(pp + heading)
				_to_state(&"back")
		&"wind":
			cone_k = 1.0 - clampf(st_t / 0.5, 0.0, 1.0)
			if st_t >= 0.6:
				# At you, wherever you are.
				var to_you := (player.global_position - pp) * Vector3(1, 0, 1)
				cone_yaw = _yaw_of(to_you.normalized() if to_you.length() > 0.3 else -heading)
				pony_face(pp + _cone_dir())
				_to_state(&"turn")
		&"turn":
			cone_k = clampf(st_t / 0.6, 0.0, 1.0)
			if st_t >= 0.6:
				_to_state(&"hold")
		&"hold":
			if st_t >= hold_len:
				fooled += 1
				_one_more()
				if fooled >= _enough():
					_to_state(&"count")
				else:
					say(["Hm. Just a bush.", "Hm. Two bushes."][mini(fooled - 1, 1)])
					_to_state(&"fold")
		&"count":
			# Round the whole row, slowly, and back to the middle.
			cone_yaw = _yaw_of(((player.global_position - pp) * Vector3(1, 0, 1)).normalized()) + 0.45 * sin(st_t * 2.6)
			if not _said_bush and st_t > 1.5:
				_said_bush = true
				say("One of you is Lyra.")
			if st_t >= 3.6:
				win()
				return
		&"fold":
			cone_k = 1.0 - clampf(st_t / 0.3, 0.0, 1.0)
			if st_t >= 0.3:
				cone_yaw = _yaw_of(heading)
				_to_state(&"back")
		&"back":
			cone_k = 0.0
			if st_t >= 0.3:
				looks += 1
				next_look = maxf([2.6, 3.4, 2.2, 3.0][looks % 4] - 0.3 * minf(misses, 3), 1.6)
				_to_state(&"walk")
				_go()
	_place_cone()
	if trail != null:
		trail.global_position = on_ground(pp - heading * 4.0) + Vector3(0, 0.05, 0)
		# Gone while she looks back: nowhere to walk to now.
		trail.visible = st in [&"walk", &"wait", &"back"]
	if st == &"hold" and _moved > SLIP:
		if misses < 2:
			say("That bush MOVED!")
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
	jolt(0.2)
	cone_k = 1.0
	_to_state(&"wary")


func make_easier() -> void:
	hold_len = 1.1


func count() -> String:
	return "%d/%d" % [mini(fooled, _enough()), _enough()]


func task() -> String:
	return "Stand still!" if phase == &"play" and st in [&"wind", &"turn", &"hold", &"wary", &"count"] else "Tail Bon Bon, freeze each look"


func bot(want_win: bool) -> Dictionary:
	if route.is_empty():
		return {}
	var pp := pony.global_position
	if st in [&"wind", &"turn", &"hold", &"wary"]:
		# (Half a second to see it.)
		if want_win and (st != &"wind" or st_t > 0.5):
			return {"to": Vector3.INF, "still": true}
	if st == &"count":
		return {"to": Vector3.INF, "still": true}
	return {"to": pp - heading * 3.5} if flat(player.global_position, pp - heading * 3.5) > 0.4 or want_win \
		else {"to": pp - heading * 6.0}


## Put away unwon: nothing is left on you.
func _exit_tree() -> void:
	super()
	for o in others:
		if is_instance_valid(o["m"]):
			(o["m"] as Node).queue_free()
	if bush != null and is_instance_valid(bush):
		bush.queue_free()
