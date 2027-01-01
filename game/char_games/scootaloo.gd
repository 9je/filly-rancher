extends "res://char_games/char_game.gd"
## SCOOTALOO: scooter stunts, Cutie Mark Crusaders style (playtest 2026-12-20 G4: hopping logs
## "was just random"). In the show she buzzes her little wings to power her scooter and jumps
## ramps over anything the Crusaders can stack up. Her plank ramp and a row of crates.
## SHOW: she scoots in, wings buzzing, off the ramp, over the crates, lands, spins round: "Cool!"
## PLAY: your run. Gallop up her ramp and press E at its lip to launch over the crates. Each
## clean jump she drags another crate on (bigger every time!). Run through the crates, or off
## the lip without jumping, and she groans; back to the start.
## THEN, one of two (turn_kind, never the same one twice running):
##    THE HALF PIPE. Two ramps back to back and her own scooter, and you are on it. Push (E) at the bottom of every pass and it
##    goes higher; a hoof out (E) at the top for what hangs there. The last thing up there is her, and she is not standing on
##    anything.
##    BOWLING. Helmet on: she is the ball. Stand behind her, the way you want her to go, and buck. Three sets of pins, and they
##    do not all hold still.
##
## THE WIKI ("Scootaloo", "The Cutie Pox", "Flight to the Finish", "Sleepless in Ponyville"; looked at 2026-12-30): a purple helmet, a blue
## scooter pushed by her wings; in the bowling alley Sweetie Belle and she watch a ball that does not even move the pin; she
## hovers a hoof off the ground for as long as she can hold her breath, and Rainbow Dash tells her it does not matter if she
## never flies. (Said nowhere in this: she gets her two seconds, and a hoof to bump.)
## (2026-12-30: three jumps, and no more.)
## HARDER LATER (tier): more crates to start with, a shorter lip to hit, a faster run-up needed.

const LookHere := preload("res://world/look_here.gd")
const NEED := 2
const CrittersScript := preload("res://encounters/critters.gd")
const AMBER := Color(1.0, 0.7, 0.3)
const RAMP_LEN := 2.6
const RAMP_H := 0.7
const CRATE := 0.65
const GAP := 0.7
## Her scooter speed: quick, but well under Rainbow Dash (G10: Dash is the fastest of all).
const HER_SPEED := 6.6

var dir := Vector3.FORWARD
var side := Vector3.RIGHT
var ramp_at := Vector3.ZERO
var lip := Vector3.ZERO
var start := Vector3.ZERO
var crates: Array = []
var cleared := 0
var launched := false
## Pressed on the way up, a stride or two early: she goes at the lip (2026-12-24: at a gallop the good stretch of it
## went by in an eighth of a second).
var _early := false
const EARLY := 0.24
## Off the lip without a jump: the crates after it are the same mistake, not a second one.
var _down := false
var air_t := 0.0
var lip_len := 1.5
var min_speed := 2.5
var scooter: Node3D
var _was := -1.0
var _cue: Node3D
## THE WAY, SHOWN (owner 2026-12-26: "Scootslooo and sweetie belle game idk what's happening"): pools of light one after
## another from the start to the foot of the ramp, and a bright line across its lip, which is where E is.
var _way: Array[Decal] = []
var _edge: MeshInstance3D
var _ramp: StaticBody3D
var _hen: Node3D
var _set := false
var _demo := 0
var _bot_stage := 0
var _bot_side := 1.0


static var _last_turn := -1
var turn_kind: StringName = &"pipe"
## &"jump", then turn_kind.
var part_now: StringName = &"jump"
const PROPS: Array[StringName] = [&"odd_pin", &"star"]


func begin() -> void:
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"pipe", &"bowl"][_last_turn]


func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true
	# On her scooter, wings buzzing: quicker than her hooves, still well under Dash (G10).
	speed_boost = 1.15


func arena_size() -> float:
	return 8.0


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	if scooter != null and pony != null and part_now == &"jump":
		# Under her hooves, up in the air with her on a jump (her body rides up, not her feet).
		var body: Node3D = pony.get(&"visuals")
		var lift := body.position.y if body != null else 0.0
		scooter.global_position = pony.global_position + Vector3(0, 0.02 + lift, 0)
		scooter.global_basis = Basis.looking_at(_her_heading(), Vector3.UP)
	super(delta, dist)


func her_place() -> Vector3:
	return start if _set else Vector3.INF


func _setup() -> void:
	timeout = 30.0
	show_seconds = 4.6
	match tier:
		0:
			lip_len = 1.5
			min_speed = 2.5
		1:
			lip_len = 1.0
			min_speed = 3.5
		_:
			lip_len = 0.7
			min_speed = 4.2
	var across := player.global_position - pony.global_position
	across.y = 0.0
	across = across.normalized() if across.length_squared() > 0.01 else Vector3.BACK
	var lane := clear_lane(across.rotated(Vector3.UP, PI * 0.5), 9.5, 9.0)
	var c: Vector3 = lane[0]
	mid_lane = c
	dir = lane[1]
	side = dir.cross(Vector3.UP).normalized()
	ramp_at = on_ground(c - dir * 1.5)
	lip = on_ground(ramp_at + dir * RAMP_LEN * 0.5)
	start = on_ground(ramp_at - dir * 7.0)
	_build_ramp()
	for i in 1 + tier:
		_add_crate()
	scooter = _make_scooter()
	_cue = ground_cue(start, AMBER, 0.9)
	for i in 4:
		var w := ground_cue(start.lerp(ramp_at - dir * RAMP_LEN * 0.6, (i + 1) / 4.0), AMBER, 0.5, 1.2)
		w.visible = false
		_way.append(w)
	_edge = MeshInstance3D.new()
	var bar := BoxMesh.new()
	bar.size = Vector3(1.44, 0.07, 0.2)
	_edge.mesh = bar
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = AMBER
	_edge.material_override = m
	_edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_edge)
	_edge.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), lip + Vector3(0, RAMP_H + 0.03, 0))


func _her_heading() -> Vector3:
	var v: Vector3 = pony.get(&"velocity") if pony is CharacterBody3D else Vector3.ZERO
	v.y = 0.0
	return v.normalized() if v.length() > 0.5 else dir


# --- pieces ---------------------------------------------------------------------------

func _build_ramp() -> void:
	# A plank ramp on two trestles, its top edge (the lip) toward the crates.
	var slope := atan2(RAMP_H, RAMP_LEN)
	var deck := model(&"ramp_deck", ramp_at + Vector3(0, RAMP_H * 0.5, 0))
	deck.basis = Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.RIGHT, slope)
	# Solid: you gallop UP it (15 degrees, well inside what a pony can climb).
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 0.08, RAMP_LEN / cos(slope))
	cs.shape = box
	body.add_child(cs)
	deck.add_child(body)
	_ramp = body
	model(&"ramp_leg", on_ground(lip - dir * 0.12), 1.0, dir)


func _add_crate() -> void:
	var i := crates.size()
	var at := on_ground(lip + dir * (GAP + CRATE * 0.5 + CRATE * i))
	var cr := model(&"crate", at + Vector3(0, CRATE * 0.42, 0), CRATE * 1.02, dir)
	crates.append(cr)
	if is_inside_tree() and i > 0:
		var full := cr.scale
		cr.scale = full * 0.2
		cr.create_tween().tween_property(cr, "scale", full, 0.25).set_trans(Tween.TRANS_BACK)
		sound(&"delivery_thud", at)


## The far side of the last crate (where a clean jump comes down).
func _beyond() -> Vector3:
	return lip + dir * (GAP + CRATE * crates.size() + 0.4)


func _make_scooter() -> Node3D:
	return model(&"scooter", Vector3.ZERO)


## Her little wings buzzing: a puff of dust off the back wheel.
func _dust(at: Vector3) -> void:
	puff(at + Vector3(0, 0.15, 0), 0.75, Color(0.88, 0.82, 0.7, 0.75), 0.4, 0.55)


## Her hop off the lip: her body arcs up over the crates (the controller keeps her feet; the
## picture rides up).
func _her_air() -> void:
	var body: Node3D = pony.get(&"visuals") if pony != null else null
	if body == null:
		return
	var h := 0.9 + 0.2 * crates.size()
	var tw := body.create_tween()
	tw.tween_property(body, "position:y", h, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_property(body, "position:y", 0.0, 0.32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)


# --- show -----------------------------------------------------------------------------

func demo(_d: float, st: float) -> void:
	if _demo == 0:
		_demo = 1
		pony.global_position = start + Vector3(0, 0.1, 0)
		pony_face(lip)
		say("Watch this! Wings, go!")
		pony_act(&"rear")
	elif _demo == 1 and st >= 0.7:
		_demo = 2
		# (UP it. The way-finding took the ramp for a wall and sent her round it on the grass, with the lens on an empty
		# ramp: 2026-12-26, "idk what's happening". Straight on, then, and her body rides the planks as it does the air.)
		if _ramp != null and pony is PhysicsBody3D:
			(pony as PhysicsBody3D).add_collision_exception_with(_ramp)
		pony.call("dash_to", _beyond() + dir * 2.5, HER_SPEED)
	elif _demo == 2:
		var body: Node3D = pony.get(&"visuals")
		if body != null:
			body.position.y = RAMP_H * clampf(_along(pony.global_position) / RAMP_LEN + 1.0, 0.0, 1.0)
		if int(st * 10.0) % 2 == 0:
			_dust(pony.global_position - _her_heading() * 0.5)
		if (pony.global_position - lip).dot(dir) > -0.3:
			_demo = 3
			pony_act(&"jump")
			_her_air()
			sound(&"scoop_pop", lip)
	elif _demo == 3 and not pony.call("is_dashing"):
		_demo = 4
		pony_face(player.global_position)
		pony_act(&"hop")
		say("Cool!")


func demo_reset() -> void:
	_demo = 0
	_side_shot = Vector3.INF


func demo_focus() -> Vector3:
	# With her all the way: the run, the ramp, the crates.
	if pony == null or not _set:
		return lip + dir * 0.8 + Vector3(0, 0.8, 0)
	var a := clampf(_along(pony.global_position) + 1.2, -4.5, 3.0)
	return lip + dir * a + Vector3(0, 0.9, 0)


## From the side, where a jump looks like one: the ramp, the crates and her between them.
func show_from() -> Vector3:
	if not _set:
		return Vector3.INF
	if _side_shot == Vector3.INF:
		_side_shot = Vector3.ZERO
		for way: float in [1.0, -1.0]:
			for off: float in [6.2, 5.0]:
				var at := on_ground(lip - dir * 0.8 + side * way * off) + Vector3(0, 1.7, 0)
				if _side_shot == Vector3.ZERO and _sees(at, lip + Vector3(0, 1.2, 0)) and _sees(at, start + Vector3(0, 0.9, 0)) \
						and _sees(at, _beyond() + Vector3(0, 0.9, 0)):
					_side_shot = at
	return _side_shot if _side_shot != Vector3.ZERO else Vector3.INF


var _side_shot := Vector3.INF


## Where you come down, past the last crate.
var _down_cue: Node3D
var _down_for := -1


func start_play() -> void:
	launched = false
	_was = -1.0
	_cue.visible = false
	# (You began on the top of it, facing down: 2026-12-31. From its foot, then, with all of it before you.)
	if _along(player.global_position) > -RAMP_LEN - 1.5 or absf((player.global_position - lip).dot(side)) > 3.0:
		LookHere.stand(self, start, lip)
	_down_cue = marker(_beyond() + dir * 0.6)
	# She waits off to the side of the landing, to watch.
	pony_to(_beyond() + side * 2.4, 4.0)
	say("Your turn! Jump at the top!")
	LookHere.at(self, lip)


# --- play -----------------------------------------------------------------------------

## Along the lane: metres past the lip (negative before it).
func _along(p: Vector3) -> float:
	return (p - lip).dot(dir)


func _on_lane(p: Vector3) -> bool:
	return absf((p - lip).dot(side)) <= 1.1


func _show_way() -> void:
	for i in _way.size():
		# (They run toward the ramp.)
		_way[i].visible = not launched
		_way[i].emission_energy = 0.5 + 2.2 * pow(maxf(0.0, sin(t * 5.0 - i * 1.1)), 3.0)
	var hot := can_act()
	(_edge.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.95, 0.6) if hot else AMBER.darkened(0.15 + 0.15 * sin(t * 6.0))
	_edge.scale = _edge.scale.lerp(Vector3.ONE * (1.25 if hot else 1.0), 0.3)


## The last one has somepony on it, who was not asked. She does not get down.
func _seat_hen() -> void:
	_hen = CrittersScript.chicken(Color(0.97, 0.95, 0.9))
	add_child(_hen)
	_hen.scale = Vector3.ONE * 1.3
	_hen.global_position = (crates[crates.size() - 1] as Node3D).global_position + Vector3(0, CRATE * 0.55, 0)
	_hen.look_at(_hen.global_position - dir, Vector3.UP)
	puff(_hen.global_position + Vector3(0, 0.3, 0), 0.8, Color(1, 1, 1, 0.8))


func step(delta: float, _dist: float) -> void:
	read_ahead(PROPS)
	if is_instance_valid(_down_cue):
		_down_cue.visible = part_now == &"jump" and launched
		if _down_for != crates.size():
			_down_for = crates.size()
			_down_cue.global_position = on_ground(_beyond() + dir * 0.6)
	if part_now != &"jump":
		st_t += delta
		if part_now == &"pipe":
			_pipe(delta)
		else:
			_bowl(delta)
		return
	_show_way()
	if pony != null and not pony.call("is_dashing"):
		pony_face(player.global_position)
	var a := _along(player.global_position)
	var lane := _on_lane(player.global_position)
	_line_you_up(a, delta)
	if a < 0.0:
		_down = false
	if not lane and not launched and _was != -1.0 and _was <= 0.15 and a > 0.15 and flat(player.global_position, lip) < 4.5:
		# Past it on the grass: say so, and show it (2026-12-24: somepony new ran by it for a hundred seconds and
		# nothing told her).
		say("Not round it! UP it!")
		glint(lip + Vector3(0, 0.5, 0), Color(1.0, 0.85, 0.35))
		sound(&"hoof_wood", lip)
	var crate_from := GAP
	var crate_to := GAP + CRATE * crates.size()
	if launched:
		air_t += delta
		if a > crate_to + 0.2 and _grounded():
			_landed()
		elif a > crate_from and a < crate_to and _grounded():
			launched = false
			_crash()
		elif air_t > 2.5:
			launched = false
		_was = a
		return
	if _early:
		if not lane or a < _was - 0.02 or a > 0.15:
			_early = false
		elif a >= -minf(lip_len, 0.5):
			act()
			_was = a
			return
	if lane and _was != -1.0 and not _grounded() and _was <= 0.15 and a > 0.15:
		# Already in the air off the lip (her own jump button): that counts as a launch.
		launched = true
		air_t = 0.0
	elif lane and _was != -1.0:
		# Off the lip without jumping, or straight into the crates.
		if _was <= 0.15 and a > 0.15 and _was > -RAMP_LEN:
			_crash()
			_down = true
		elif _was <= crate_from and a > crate_from and not _down:
			_crash()
	_was = a


## The run-up: coming at the ramp with some speed and a little wide of it, you are drawn in to the foot of it. (Never to
## where you were not going: only on the way in, and only from a stride or two off.)
func _line_you_up(a: float, delta: float) -> void:
	if launched or a > 0.0 or a < -RAMP_LEN - 5.0 or not player is CharacterBody3D:
		return
	var body := player as CharacterBody3D
	var off := (body.global_position - lip).dot(side)
	var fwd := Vector2(body.velocity.x, body.velocity.z).dot(Vector2(dir.x, dir.z))
	if fwd < min_speed or absf(off) < 0.15 or absf(off) > (2.6 if a < -RAMP_LEN else 1.1):
		return
	# (What carries you off to the side is taken out of it too: eight directions of a keyboard seldom hold the one.)
	var out := maxf(0.0, body.velocity.dot(side) * signf(off))
	body.move_and_collide(side * -signf(off) * minf(absf(off), (clampf(absf(off) * 2.4, 0.6, 3.2) + out * 0.8) * delta))


func _grounded() -> bool:
	return player.is_on_floor() if player is CharacterBody3D else true


func can_act() -> bool:
	if part_now == &"pipe":
		return _pipe_e()
	if part_now == &"bowl":
		return _can_buck()
	if launched or not _set:
		return false
	var a := _along(player.global_position)
	if not _on_lane(player.global_position):
		return false
	var v: Vector3 = player.get(&"velocity") if player is CharacterBody3D else Vector3.ZERO
	var fwd := Vector2(v.x, v.z).dot(Vector2(dir.x, dir.z))
	return a >= -lip_len - fwd * EARLY and a <= 0.15 and fwd >= min_speed


func act() -> void:
	if part_now == &"pipe":
		_pipe_act()
		return
	if part_now == &"bowl":
		_buck()
		return
	if not _early and _along(player.global_position) < -lip_len:
		_early = true
		return
	_early = false
	launched = true
	air_t = 0.0
	if player is CharacterBody3D:
		var body := player as CharacterBody3D
		body.velocity.y = 4.9 + 0.35 * crates.size()
	if player.has_method("play_once"):
		player.call("play_once", &"jump")
	sound(&"scoop_pop", player.global_position)


func _landed() -> void:
	launched = false
	cleared += 1
	pony_act(&"hop")
	sound(&"sparkle", player.global_position)
	if cleared >= NEED:
		say("SO COOL! Even the hen!")
		_bigger()
		return
	_add_crate()
	if cleared == NEED - 1:
		_seat_hen()
	say("Bigger! ...That hen lives there.")
	pony_to(_beyond() + side * 2.4, 4.0)


func _crash() -> void:
	pony_act(&"sad")
	if misses < 2:
		say("Nooo! JUMP at the top!")
	fail()


func reset_round() -> void:
	if part_now != &"jump":
		return
	launched = false
	_early = false
	_was = -1.0


func make_easier() -> void:
	if part_now != &"jump":
		return  # (`eased`: more time at the top, pins closer together.)
	lip_len = maxf(lip_len, 2.0)
	min_speed = 2.0


func act_word() -> String:
	return "Kick" if part_now == &"bowl" else ("Push" if part_now == &"pipe" else "Jump")


func count() -> String:
	match part_now:
		&"jump":
			return "%d/%d" % [mini(cleared, NEED), NEED]
		&"pipe":
			return "%d/%d" % [hung_i, hung_need] if st in [&"ride", &"her"] else ""
	return "%d/%d" % [mini(rolled, FRAMES), FRAMES]


func task() -> String:
	match part_now:
		&"pipe":
			return "Press E at bottom and top" if st in [&"ride", &"her"] else "Get on her scooter"
		&"bowl":
			return "Line up behind her, press E"
	return "E at ramp top, clear crates"


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play":
		return {"to": Vector3.INF}
	if part_now == &"pipe":
		return _bot_pipe(want_win)
	if part_now == &"bowl":
		return _bot_bowl(want_win)
	var p := player.global_position
	var a := _along(p)
	if _bot_stage == 0:
		if a < 0.0 and not launched and misses == 0 and cleared == 0:
			_bot_side = 1.0 if open_line(start - side * 2.1, _beyond() - side * 2.1) else -1.0
		# Round to the run-up start (off the lane while coming back past the crates).
		var back := start - dir * 1.5
		var via := back if absf((p - lip).dot(side)) > 1.4 or a < -RAMP_LEN - 0.5 else p - side * _bot_side * 2.0
		if flat(p, back) < 0.5:
			_bot_stage = 1
		return {"to": via if flat(p, back) > 0.5 else back}
	# The run: straight up the ramp and on past the crates.
	var end := _beyond() + dir * 2.0
	if launched:
		return {"to": p + dir * 2.0}
	if flat(p, end) < 0.8 or a > crates.size() * CRATE + GAP + 1.0:
		_bot_stage = 0
		_bot_side = 1.0 if open_line(start - side * 2.1, _beyond() - side * 2.1) else -1.0
	return {"to": end, "act": want_win and can_act() and a > -0.9, "look": pony.global_position + Vector3(0, 0.8, 0)}


# --- bigger -----------------------------------------------------------------------------------------------

var st: StringName = &""
var st_t := 0.0
var mid_lane := Vector3.ZERO
var _said := 0


func _go(to: StringName) -> void:
	st = to
	st_t = 0.0


func can_ask() -> bool:
	return part_now == &"jump" and super()


func stands_back() -> float:
	return 6.5 if part_now == &"bowl" else 0.0


## The ramp and the crates away, the hen last. She does not care for it.
func _bigger() -> void:
	part_now = turn_kind
	_cue.visible = false
	_edge.visible = false
	for w in _way:
		w.visible = false
	for n in get_children():
		if n is Node3D and n.has_meta(&"prop") and n.get_meta(&"prop") in [&"ramp_deck", &"ramp_leg", &"crate"]:
			puff((n as Node3D).global_position + Vector3(0, 0.3, 0), 1.6, Color(0.9, 0.82, 0.66, 0.9), 0.4, 0.6)
			n.queue_free()
	if _hen != null:
		scene_cue(&"squawk", -8.0)
		var to := on_ground(lip + side * 3.4)
		var tw := _hen.create_tween()
		tw.tween_property(_hen, "global_position", _hen.global_position.lerp(to, 0.5) + Vector3(0, 1.0, 0), 0.25)
		tw.tween_property(_hen, "global_position", to, 0.25)
	if turn_kind == &"pipe":
		say("Now YOU ride her. HALF PIPE!")
	else:
		say("Helmet on! I'm the BALL!")
	_go(&"set")


# --- the half pipe ----------------------------------------------------------------------------------------

const FLAT_HALF := 1.7
const BEND := 2.4
const BENT := 1.35
const LIP_UP := 1.875
const FALL := 8.0
const DECKS := 4
var pipe := Vector3.ZERO
## Along the pipe from its middle, metres of plank; and how fast.
var _u := 0.0
var _v := 0.0
## Off the end of it: how high over the lip, how fast up, and which end (0: on the planks).
var _air := 0.0
var _air_v := 0.0
var _end := 0.0
var _pushed := false
var _reached := false
var hung: Node3D
var hung_i := 0
var hung_need := 4
var _from := Vector3.ZERO
var _strip: Decal
var _hers_up := 0.0


## Where `u` metres along the planks is (x along `dir`, y up) and how steep there.
static func plank(u: float) -> Vector3:
	var s := absf(u) - FLAT_HALF
	if s <= 0.0:
		return Vector3(u, 0, 0)
	var th := minf(s / BEND, BENT)
	return Vector3((FLAT_HALF + BEND * sin(th)) * signf(u), BEND * (1.0 - cos(th)), th)


func _end_u() -> float:
	return FLAT_HALF + BEND * BENT


## How high over the lip the next thing hangs, and at which end.
func _hang_h(i: int) -> float:
	return [0.45, 0.85, 1.3, 1.65, 1.9][mini(i, 4)] if i < hung_need - 1 else 2.1


func _hang_end(i: int) -> float:
	return 1.0 if i % 2 == 0 else -1.0


func _build_pipe() -> void:
	hung_need = by_tier(3, 4, 5)
	pipe = on_ground(mid_lane)
	for q: float in [-4.2, -2.0, 2.0, 4.2]:
		pipe.y = maxf(pipe.y, on_ground(mid_lane + dir * q).y)
	for e: float in [1.0, -1.0]:
		for i in DECKS:
			var u := FLAT_HALF + BEND * BENT * (i + 0.5) / DECKS
			var p := plank(u)
			var at := pipe + dir * p.x * e + Vector3(0, p.y - 0.04, 0)
			var d := model(&"ramp_deck", at)
			d.basis = (Basis.looking_at(dir * e, Vector3.UP) * Basis(Vector3.RIGHT, p.z)).scaled_local(Vector3(1.5, 1.0, BEND * BENT / DECKS / 2.7))
			d.scale *= 0.01
			var tw := d.create_tween()
			tw.tween_interval(0.12 * i)
			tw.tween_property(d, "scale", d.scale * 100.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_callback(func() -> void: sound(&"hoof_wood", at))
		var x := plank(_end_u()).x + 0.45
		for k in 2:
			for j: float in [-0.7, 0.7]:
				model(&"crate", pipe + dir * x * e + side * j + Vector3(0, 0.4 + 0.8 * k, 0), 1.0, dir)
	_strip = ground_cue(pipe, AMBER, 1.1, 2.0)
	pony_to(on_ground(pipe + dir * (plank(_end_u()).x + 2.0) + side * 1.6), 6.0)


func _hang() -> void:
	if hung != null:
		hung.queue_free()
		hung = null
	if hung_i >= hung_need - 1:
		return
	hung = model(&"star", _hang_at(), 1.7, side)
	tint(hung, Color(1.0, 0.82, 0.2), 0.6)


func _hang_at() -> Vector3:
	return pipe + dir * (plank(_end_u()).x - 0.15) * _hang_end(hung_i) + Vector3(0, LIP_UP + _hang_h(hung_i) + 0.9, 0)


func _pipe(delta: float) -> void:
	if st != &"ride" and st != &"on":
		scooter.global_position = scooter.global_position.lerp(pipe if pipe != Vector3.ZERO else scooter.global_position, 1.0 - exp(-5.0 * delta))
	match st:
		&"set":
			if pipe == Vector3.ZERO:
				_build_pipe()
				scooter.global_basis = Basis.looking_at(dir, Vector3.UP)
			if st_t > 1.0:
				_go(&"come")
		&"come":
			_strip.visible = true
			_strip.emission_energy = 1.4 + sin(t * 6.0)
			pony_face(player.global_position)
			if flat(player.global_position, pipe) < 1.4 and up_by() < 0.8:
				_from = player.global_position
				_u = 0.0
				_air = 0.0
				_air_v = 0.0
				_end = 0.0
				sound(&"gate_latch", pipe)
				_go(&"on")
		&"on":
			var k := clampf(st_t / 0.4, 0.0, 1.0)
			ride(_from.lerp(pipe + Vector3(0, 0.3, 0), k) + Vector3(0, sin(k * PI) * 0.5, 0), true)
			ride_facing(atan2(-dir.x, -dir.z), 0.0, &"idle")
			if k >= 1.0:
				if hung == null:
					_hang()
					say("Push at the bottom! Grab at top!")
				_v = 4.2 * _hang_end(hung_i)
				_pushed = true
				scene_cue(&"whoosh_by", -10.0, 1.3)
				_go(&"ride")
		&"ride":
			_rolls(delta)
		&"her":
			_hoof_bump()


## Down one side and up the other.
func _rolls(delta: float) -> void:
	var slow := 0.8 if eased and _end != 0.0 else 1.0
	if _end != 0.0:
		_air_v -= FALL * delta * slow
		_air += _air_v * delta * slow
		if _air <= 0.0:
			_air = 0.0
			_v = -_end * maxf(absf(_air_v), 2.0)
			_u = _end * (_end_u() - 0.02)
			_end = 0.0
			sound(&"hoof_wood", player.global_position)
	else:
		var was := _u
		var p := plank(_u)
		_v -= FALL * sin(p.z) * signf(_u) * delta
		_v *= exp(-0.06 * delta)
		_u += _v * delta
		if signf(was) != signf(_u) or absf(_u) > 2.6:
			if signf(was) != signf(_u):
				_pushed = false if absf(_v) > 0.5 else _pushed
		if absf(_v) < 0.4 and absf(_u) < FLAT_HALF:
			# (It never stands still down there.)
			_v = 2.4 * (signf(_v) if _v != 0.0 else 1.0)
		if absf(_u) >= _end_u():
			_end = signf(_u)
			_air = 0.0
			_air_v = absf(_v) * sin(BENT)
			_reached = false
			scene_cue(&"whoosh_by", -12.0, 1.1)
			_dust(player.global_position)
	var at := plank(_u if _end == 0.0 else _end * _end_u())
	var here := pipe + dir * at.x + Vector3(0, at.y + 0.3 + _air, 0)
	# Nose up on the way up, round at the top, nose down on the way back.
	var going := signf(_v)
	var tip := -at.z * signf(_u) * going
	if _end != 0.0:
		going = _end if _air_v > 0.0 else -_end
		tip = -BENT * clampf(_air_v / 3.0, -1.0, 1.0)
	ride(here, true)
	ride_facing(atan2(-dir.x * going, -dir.z * going), 0.0, &"idle")
	set_flip(tip)
	scooter.global_transform = Transform3D(Basis.looking_at(dir * going, Vector3.UP) * Basis(Vector3.RIGHT, -tip), here - Vector3(0, 0.28, 0))
	var low := absf(_u) < _zone() and _end == 0.0
	_strip.emission_energy = (3.2 if low and not _pushed else 0.7)
	if hung != null:
		hung.rotation.y += delta * 2.5
		hung.scale = Vector3.ONE * 1.7 * (1.0 + (0.25 if _in_reach() else 0.0))
	if hung_i >= hung_need - 1:
		_she_hovers(delta)
	if int(t * 3.0) != int((t - delta) * 3.0) and _end == 0.0:
		_dust(here)


func _zone() -> float:
	return by_tier(1.5, 1.3, 1.15) * (1.3 if eased else 1.0)


func _in_reach() -> bool:
	return _end == _hang_end(hung_i) and absf(_air - _hang_h(hung_i)) < by_tier(0.5, 0.42, 0.36) * (1.4 if eased else 1.0)


func _pipe_e() -> bool:
	if st != &"ride":
		return false
	if _end != 0.0:
		return not _reached and _end == _hang_end(hung_i) and _air > 0.25
	return not _pushed and absf(_u) < _zone()


func _pipe_act() -> void:
	if _end == 0.0:
		_pushed = true
		# As fast as takes her a little past the thing up there, and no faster.
		var most := sqrt(2.0 * FALL * (LIP_UP + _hang_h(hung_i) + 0.25)) / 0.985
		_v = signf(_v) * minf(absf(_v) + 1.25, maxf(most, absf(_v)))
		sound(&"scoop_pop", player.global_position)
		_dust(player.global_position)
		pony_act(&"hop")
		return
	_reached = true
	if not _in_reach():
		scene_cue(&"spin_swish", -8.0, 1.4)
		if misses < 2:
			say("At the TOP! The very top!")
		fail()
		return
	if hung_i >= hung_need - 1:
		_from = player.global_position
		_said = 0
		_go(&"her")
		return
	sound(StringName("dig_gem_%d" % (2 + hung_i * 2)), player.global_position)
	burst(_hang_at(), Color(1.0, 0.9, 0.5), 12, 0.06)
	hung_i += 1
	_hang()
	if hung_i == hung_need - 1:
		say("My turn! Hoof bump! Up HERE!")
		pony_to(on_ground(pipe + dir * (plank(_end_u()).x + 1.7) * _hang_end(hung_i)), 7.0)
	else:
		say(["Whoa!", "HIGHER!", "Dash has GOT to see this!"][mini(hung_i - 1, 2)])


## Off the ground, by herself, wings going like a bee's; when you come up she is there, and a second later she is not.
func _she_hovers(delta: float) -> void:
	if pony.call("is_dashing"):
		return
	pony_face(player.global_position)
	var up := _end == _hang_end(hung_i) or signf(_v) == _hang_end(hung_i) and absf(_v) > 5.0
	_hers_up = move_toward(_hers_up, LIP_UP + _hang_h(hung_i) + 0.1 if up else 0.0, delta * (6.0 if up else 5.0))
	pony_up(_hers_up + (0.06 * sin(t * 40.0) if _hers_up > 0.1 else 0.0))
	if _hers_up > 0.3 and int(t * 9.0) != int((t - delta) * 9.0):
		puff(pony.global_position + Vector3(0, _hers_up + 0.9, 0) - way_of(pony) * 0.3, 0.7, Color(1, 1, 1, 0.8), -0.3, 0.3)
		scene_cue(&"wing_flaps", -16.0, 2.0)
	show_mood(&"determined" if up else &"grin", 0.5)


## The two of you up there, and for once nopony is falling.
func _hoof_bump() -> void:
	var long := 2.0 if misses == 0 else 1.1
	var still := clampf((st_t - long) / 0.75, 0.0, 1.0)
	var down := still * still
	var top := _from
	var land := pipe + Vector3(0, 0.3, 0)
	if st_t < long + 0.75:
		ride(top.lerp(Vector3(lerpf(top.x, land.x, 0.15), land.y + 0.0, lerpf(top.z, land.z, 0.15)), down) + Vector3(0, 0.05 * sin(st_t * 9.0) * (1.0 - still), 0), true)
		ride_facing(atan2(-(pony.global_position - top).x, -(pony.global_position - top).z), 0.0, &"idle")
		set_flip(0.0)
		scooter.global_position = player.global_position - Vector3(0, 0.28, 0)
		pony_up((LIP_UP + _hang_h(hung_i) + 0.1) * (1.0 - down) + 0.05 * sin(st_t * 40.0) * (1.0 - still))
	if _said == 0:
		_said = 1
		scene_cue(&"g3_bless", -3.0, 1.3)
		burst(top.lerp(pony.global_position + Vector3(0, _hers_up, 0), 0.5) + Vector3(0, 0.9, 0), Color(1.0, 0.85, 0.35), 18, 0.12)
		show_mood(&"laugh", 2.0)
		say("I'm FLYING! LOOK! I'm..." if misses == 0 else "Got you! I'm... uh-oh.")
	elif _said == 1 and st_t > long:
		_said = 2
		show_mood(&"oh", 1.2)
		scene_cue(&"fall_whistle", -8.0, 1.5)
	elif _said == 2 and st_t >= long + 0.75:
		_said = 3
		ride_end()
		set_flip(0.0)
		pony_up(0.0)
		scene_cue(&"rump_thud", -2.0)
		jolt(0.15)
		puff(pony.global_position + Vector3(0, 0.3, 0), 1.8, Color(0.88, 0.82, 0.7, 0.85))
		pony_act(&"laugh")
	elif _said == 3 and st_t > long + 1.6:
		_said = 4
		say("Two whole seconds! TWO!" if misses == 0 else "That counts. That SO counts.")
	elif _said == 4 and st_t > long + 2.8:
		win()


func ride_lost() -> void:
	super()
	set_flip(0.0)
	if part_now == &"pipe" and st in [&"on", &"ride"]:
		_go(&"come")
	elif part_now == &"pipe" and st == &"her":
		st_t = maxf(st_t, 2.8)


func _exit_tree() -> void:
	if riding:
		set_flip(0.0)
	# (Walked off while she was rolling: she stayed on her head for the rest of the day.)
	_upright()
	super()


## From the side of it, where a half pipe is one.
func play_shot() -> Array:
	if part_now == &"jump" and cleared == 0:
		return LookHere.opening(self, lip + Vector3(0, RAMP_H, 0))
	if part_now != &"pipe" or st in [&"set", &"come"]:
		return []
	shot_fades = false
	if _pipe_side == 0.0:
		_pipe_side = 1.0
		for w: float in [1.0, -1.0]:
			if _sees(pipe + side * w * 10.0 + Vector3(0, 3.6, 0), pipe + Vector3(0, 2.0, 0)):
				_pipe_side = w
				break
	var up := 0.35 * _hang_h(hung_i)
	return [pipe + side * _pipe_side * (9.6 + up) + Vector3(0, 3.4 + up, 0), pipe + Vector3(0, 2.0 + up, 0)]


var _pipe_side := 0.0


func _bot_pipe(want_win: bool) -> Dictionary:
	if st == &"come" or st == &"set":
		return {"to": pipe if pipe != Vector3.ZERO else Vector3.INF}
	if st != &"ride":
		return {}
	if _end != 0.0:
		return {"act": _pipe_e() and (_in_reach() if want_win else true)}
	return {"act": _pipe_e() and absf(_u) < 0.7}


# --- bowling ------------------------------------------------------------------------------------------------

const PIN := 1.9
const BUCK := 1.75
const ROLL := 11.0
const FRAMES := 3
## {"n", "home", "at", "down"}
var pins: Array[Dictionary] = []
var frame_i := -1
var balls := 0
var rolled := 0
var _rolling := Vector3.ZERO
var _ball_way := Vector3.ZERO
var _aim: Array[Decal] = []
var _hit_any := false
var _foul: Decal


func _ball_home() -> Vector3:
	return on_ground(mid_lane - dir * 4.6)


func _set_pins() -> void:
	frame_i += 1
	balls = 0
	_stand_pins()


func _stand_pins() -> void:
	for q in pins:
		(q.n as Node3D).queue_free()
	pins.clear()
	var head := mid_lane + dir * 3.2
	var spots: Array[Vector2] = []
	match frame_i:
		0:
			spots = [Vector2(0, 0), Vector2(-0.5, 0.85), Vector2(0.5, 0.85), Vector2(-1.0, 1.7), Vector2(0, 1.7), Vector2(1.0, 1.7)]
		1:
			spots = [Vector2(0, 0), Vector2(-0.5, 0.85), Vector2(0.5, 0.85)]
		_:
			spots = [Vector2(-1.9, 0.4), Vector2(1.9, 1.0)]
	for v in spots:
		var at := on_ground(head + side * v.x + dir * v.y)
		var n := model(&"odd_pin", at + Vector3(0, 1.5, 0), PIN)
		n.create_tween().tween_property(n, "global_position:y", at.y, 0.25).set_ease(Tween.EASE_IN)
		pins.append({"n": n, "home": at, "at": at, "down": false, "v": v})
	sound(&"hoof_wood", head)


## The second lot go to and fro together; the last two cross over, and there is a moment when they stand in one line.
func _pins_go() -> void:
	if frame_i <= 0:
		return
	for i in pins.size():
		var q := pins[i]
		if q.down:
			continue
		q.at = on_ground((q.home as Vector3) + side * _pin_off(q, t))
		(q.n as Node3D).global_position = (q.at as Vector3) + Vector3(0, 0.12 * absf(sin(t * 9.0 + i)), 0)


func _pin_off(q: Dictionary, when: float) -> float:
	if frame_i == 1:
		return by_tier(1.2, 1.4, 1.5) * sin(when * by_tier(1.1, 1.25, 1.4))
	var x: float = (q.v as Vector2).x
	return -x + x * cos(when * by_tier(0.9, 1.05, 1.2))


func _bowl(delta: float) -> void:
	if st != &"set":
		_pins_go()
	match st:
		&"set":
			if st_t > 0.5 and _aim.is_empty():
				scooter.visible = false
				wears(&"cmc_helmet", Color(0.62, 0.35, 0.75))
				for i in 6:
					_aim.append(ground_cue(mid_lane, AMBER, 0.34, 1.8))
					_aim[-1].visible = false
				_foul = ground_cue(_ball_home() - dir * 1.2, AMBER, 1.0, 1.6)
				pony_to(_ball_home(), 7.0)
				_set_pins()
			if st_t > 1.4 and (not pony.call("is_dashing") or st_t > 3.5):
				_ready_ball()
				say("Behind me! Aim! And BUCK!")
		&"ready":
			_hold_ball(_ball_home())
			pony.call("face", dir)
			_show_aim()
			_foul.visible = not _can_buck()
			_foul.emission_energy = 1.2 + sin(t * 6.0)
		&"roll":
			_ball_rolls(delta)
		&"back":
			_comes_back()
		&"end":
			_last_frame()


func _hold_ball(at: Vector3) -> void:
	pony.global_position = at
	if "velocity" in pony:
		pony.set(&"velocity", Vector3.ZERO)


func _ready_ball() -> void:
	_rolling = _ball_home()
	_hold_ball(_rolling)
	pony_act(&"hop")
	show_mood(&"determined", 3.0)
	_hit_any = false
	_go(&"ready")


## The way you would send her: from you, through her; and a little straighter than that. (You stand a stride behind and the pins
## are six off: a hoof to the side was a yard at the other end.)
const STEADY := 0.6


func _aim_way() -> Vector3:
	return dir.rotated(Vector3.UP, dir.signed_angle_to(_from_you(), Vector3.UP) * STEADY)


func _from_you() -> Vector3:
	return ((_ball_home() - player.global_position) * Vector3(1, 0, 1)).normalized()


func _can_buck() -> bool:
	return st == &"ready" and st_t > 0.25 and flat(player.global_position, _ball_home()) < BUCK and up_by() < 0.6 and _from_you().dot(dir) > 0.45


func _show_aim() -> void:
	var on := _can_buck()
	var w := _aim_way()
	for i in _aim.size():
		_aim[i].visible = on
		if on:
			_aim[i].global_position = on_ground(_ball_home() + w * (1.2 + i * 1.25))
			_aim[i].emission_energy = 1.0 + 1.6 * maxf(0.0, sin(t * 8.0 - i * 0.9))


func _buck() -> void:
	_ball_way = _aim_way()
	balls += 1
	rolled += 1
	for a in _aim:
		a.visible = false
	_foul.visible = false
	if player.has_method("play_once"):
		player.call("play_once", &"rear")
	scene_cue(&"bonk", -3.0)
	jolt(0.12)
	puff(_rolling + Vector3(0, 0.4, 0), 1.4, Color(0.88, 0.82, 0.7, 0.85))
	pony_act(&"startle")
	if frame_i == 0 and balls == 1:
		say("WHEEEEEE!")
	_go(&"roll")


func _ball_rolls(delta: float) -> void:
	_rolling = on_ground(_rolling + _ball_way * ROLL * delta)
	_hold_ball(_rolling)
	pony.call("face", _ball_way)
	var v := pony.get(&"visuals") as Node3D
	if v != null:
		# (Over and over about her middle, not about her hooves.)
		set_meta(&"spun", true)
		var a := -st_t * 13.0
		v.rotation.x = a
		v.position = Basis(Vector3.UP, v.rotation.y) * (Vector3(0, 0.55, 0) - Basis(Vector3.RIGHT, a) * Vector3(0, 0.55, 0))
	if int(st_t * 12.0) % 2 == 0:
		_dust(_rolling)
	for q in pins:
		if not q.down and flat(q.at, _rolling) < 0.85 * (1.25 if eased else 1.0):
			_knock(q, _ball_way, 0)
	if st_t > 1.15:
		_upright()
		_from = _rolling
		_go(&"back")


## Over it goes, and takes with it whoever stands behind.
func _knock(q: Dictionary, way: Vector3, deep: int) -> void:
	if q.down:
		return
	q.down = true
	_hit_any = true
	var n: Node3D = q.n
	var off := (((q.at as Vector3) - _rolling) * Vector3(1, 0, 1)).normalized() if deep == 0 else way
	var go := (way * 1.2 + off).normalized()
	var to := on_ground((q.at as Vector3) + go * randf_range(2.2, 3.6))
	var axis := Vector3.UP.cross(go).normalized()
	var was := n.global_basis
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		n.global_position = (q.at as Vector3).lerp(to, k) + Vector3(0, sin(k * PI) * 1.4 + 0.12 * k, 0)
		n.global_basis = Basis(axis, k * (TAU + PI * 0.5)) * was, 0.0, 1.0, 0.6)
	sound(&"hoof_wood", q.at)
	scene_cue(&"bonk", -8.0, 1.3 + 0.1 * deep)
	burst((q.at as Vector3) + Vector3(0, 0.6, 0), Color(1.0, 0.95, 0.8), 6, 0.05)
	if deep > 3:
		return
	for o in pins:
		var d := ((o.at as Vector3) - (q.at as Vector3)) * Vector3(1, 0, 1)
		if not o.down and d.length() < 1.15 and d.normalized().dot(go) > 0.35:
			_knock(o, d.normalized(), deep + 1)


func _upright() -> void:
	if not has_meta(&"spun") or not is_instance_valid(pony):
		return
	remove_meta(&"spun")
	var v := pony.get(&"visuals") as Node3D
	if v != null:
		v.rotation.x = 0.0
		v.position = Vector3.ZERO


func _comes_back() -> void:
	var left := pins.filter(func(q: Dictionary) -> bool: return not q.down).size()
	if st_t < 0.1 and _said != rolled:
		_said = rolled
		pony_act(&"hop")
		if left == 0:
			scene_cue(&"fanfare" if balls == 1 else &"okay_sparkle", -8.0)
			sound(StringName("dig_gem_%d" % (3 + 2 * frame_i)), _rolling)
			glint(_rolling + Vector3(0, 1.5, 0), Color(1.0, 0.9, 0.5))
			if frame_i < FRAMES - 1:
				say("STRIKE! Look, no hooves!" if balls == 1 else "Spare! I meant that.")
		elif not _hit_any:
			say("Ow. Tree. Left a bit!")
			fail()
		elif balls == 2:
			say("One more! It's looking at me!")
			fail()
	if left == 0 and frame_i >= FRAMES - 1:
		if st_t > 0.6:
			_said = 0
			_go(&"end")
		return
	if st_t < 0.5:
		return
	# (Back over their heads in one hop: nopony likes to wait for a ball.)
	var k := clampf((st_t - 0.5) / 0.7, 0.0, 1.0)
	_hold_ball(_from.lerp(_ball_home(), k))
	pony_up(sin(k * PI) * 2.6)
	if k >= 1.0:
		pony_up(0.0)
		if left == 0:
			_set_pins()
		_ready_ball()


func _last_frame() -> void:
	pony_face(player.global_position)
	if _said == 0:
		_said = 1
		pony_to(on_ground(player.global_position + _aim_way() * 2.2), 7.0)
		if rolled == FRAMES:
			say("Three strikes! That's a TURKEY!")
		else:
			say("Did I get my mark?! Did I?!")
	elif _said == 1 and st_t > 1.6:
		_said = 2
		if rolled == FRAMES and _hen != null:
			# The hen heard that.
			scene_cue(&"squawk", 0.0)
			hop_up(_hen)
		else:
			pony_act(&"look")
	elif _said == 2 and st_t > 2.6:
		_said = 3
		say("...Hen. I meant hen." if rolled == FRAMES else "...That's a bruise. COOL!")
	elif _said == 3 and st_t > 3.7:
		win()


func hop_up(n: Node3D) -> void:
	var y := n.global_position.y
	var tw := n.create_tween()
	tw.tween_property(n, "global_position:y", y + 0.7, 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "global_position:y", y, 0.16).set_ease(Tween.EASE_IN)


func _bot_bowl(want_win: bool) -> Dictionary:
	if st != &"ready":
		return {"to": Vector3.INF}
	var up := pins.filter(func(q: Dictionary) -> bool: return not q.down)
	if up.is_empty():
		return {}
	var q: Dictionary = up[0]
	# (Where it will be when she gets there.)
	var to: Vector3 = (q.home as Vector3) + side * (_pin_off(q, t + flat(q.at, _ball_home()) / ROLL) if frame_i > 0 else 0.0)
	if not want_win:
		to = mid_lane + dir * 3.0 + side * 5.0
	var w := ((to - _ball_home()) * Vector3(1, 0, 1)).normalized()
	w = dir.rotated(Vector3.UP, dir.signed_angle_to(w, Vector3.UP) / STEADY)
	var behind := _ball_home() - w * 1.3
	# (Round her, not through her.)
	var off := (player.global_position - _ball_home()) * Vector3(1, 0, 1)
	if off.dot(w) > -0.6 and off.length() < 3.0:
		var by := w.cross(Vector3.UP) * (1.0 if off.dot(w.cross(Vector3.UP)) >= 0.0 else -1.0)
		return {"to": _ball_home() + by * 1.7 - w * (0.9 if off.dot(by) > 1.2 else -0.3), "eyes": to}
	var there := flat(player.global_position, behind) < 0.3
	var on := _ball_home() + _aim_way() * flat(to, _ball_home())
	# (A small step at a time once she is near it: the last hoof counts.)
	var last := behind - player.global_position
	var goal := behind if last.length() > 0.5 or last.length() < 0.04 else player.global_position + last.normalized() * 0.6
	return {"to": goal, "speed": 6.0 if last.length() > 0.5 else 1.2, "act": there and _can_buck() and (not want_win or flat(on, to) < 0.6) and Engine.get_process_frames() % 2 == 0, "eyes": to}
