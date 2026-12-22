extends "res://char_games/char_game.gd"
## SCOOTALOO: scooter stunts, Cutie Mark Crusaders style (playtest 2026-12-20 G4: hopping logs
## "was just random"). In the show she buzzes her little wings to power her scooter and jumps
## ramps over anything the Crusaders can stack up. Her plank ramp and a row of crates.
## SHOW: she scoots in, wings buzzing, off the ramp, over the crates, lands, spins round: "Cool!"
## PLAY: your run. Gallop up her ramp and press E at its lip to launch over the crates. Each
## clean jump she drags another crate on (bigger every time!). Run through the crates, or off
## the lip without jumping, and she groans; back to the start.
## HARDER LATER (tier): more crates to start with, a shorter lip to hit, a faster run-up needed.

const NEED := 3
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
var air_t := 0.0
var lip_len := 1.5
var min_speed := 2.5
var scooter: Node3D
var _was := -1.0
var _cue: Node3D
var _set := false
var _demo := 0
var _bot_stage := 0


func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true
	# On her scooter, wings buzzing: quicker than her hooves, still well under Dash (G10).
	speed_boost = 1.15


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	if scooter != null and pony != null:
		# Under her hooves, up in the air with her on a jump (her body rides up, not her feet).
		var body: Node3D = pony.get(&"visuals")
		var lift := body.position.y if body != null else 0.0
		scooter.global_position = pony.global_position + Vector3(0, 0.02 + lift, 0)
		scooter.global_basis = Basis.looking_at(_her_heading(), Vector3.UP)
	super(delta, dist)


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
	var c := arena(8.0)
	var dir0 := player.global_position - c
	dir0.y = 0.0
	dir0 = dir0.normalized() if dir0.length_squared() > 0.01 else Vector3.BACK
	dir0 = dir0.rotated(Vector3.UP, PI * 0.5)
	# The whole lane (run-up, ramp, crates, landing) on open ground; else another bearing.
	# No clear lane through the middle: one beside it (2026-12-21: the last bearing tried was
	# taken blocked or not, and her crates stood behind a tree).
	var mid := c
	var least := INF
	var best := [c, dir0]
	for off: Vector2 in [Vector2.ZERO, Vector2(5, 0), Vector2(-5, 0), Vector2(0, 5), Vector2(0, -5), Vector2(8, 8), Vector2(-8, 8), Vector2(8, -8), Vector2(-8, -8)]:
		for k in 12:
			var ang := 0.5 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0)
			var blocked := _blocked(mid + Vector3(off.x, 0, off.y), dir0.rotated(Vector3.UP, ang))
			if blocked < least:
				least = blocked
				best = [mid + Vector3(off.x, 0, off.y), dir0.rotated(Vector3.UP, ang)]
			if least <= 0.0:
				break
		if least <= 0.0:
			break
	c = best[0]
	dir = best[1]
	side = dir.cross(Vector3.UP).normalized()
	ramp_at = on_ground(c - dir * 1.5)
	lip = on_ground(ramp_at + dir * RAMP_LEN * 0.5)
	start = on_ground(ramp_at - dir * 7.0)
	_build_ramp()
	for i in 1 + mini(tier, 1):
		_add_crate()
	scooter = _make_scooter()
	_cue = ground_cue(start, Color(1.0, 0.7, 0.3), 0.9)


## How much stands in a lane through `c` along `d`: 0 is clear and level all the way.
func _blocked(c: Vector3, d: Vector3) -> float:
	var s := d.cross(Vector3.UP).normalized()
	var a := c - d * 9.5
	var b := c + d * 9.0
	var n := 0.0
	for off: float in [0.0, 1.0, -1.0]:
		n += 0.0 if open_line(a + s * off, b + s * off) else 1.0
	for i in 6:
		var p := a.lerp(b, i / 5.0)
		n += 0.0 if absf(ground(p.x, p.z) - ground(c.x, c.z)) < 1.2 else 1.0
	return n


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
	elif _demo == 1 and st >= 0.9:
		_demo = 2
		pony_to(_beyond() + dir * 2.5, HER_SPEED)
	elif _demo == 2:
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


func demo_focus() -> Vector3:
	return lip + dir * 0.8 + Vector3(0, 0.8, 0)


func start_play() -> void:
	launched = false
	_was = -1.0
	_cue.visible = true
	# She waits off to the side of the landing, to watch.
	pony_to(_beyond() + side * 2.4, 4.0)
	say("Your turn! Hit the lip!")


# --- play -----------------------------------------------------------------------------

## Along the lane: metres past the lip (negative before it).
func _along(p: Vector3) -> float:
	return (p - lip).dot(dir)


func _on_lane(p: Vector3) -> bool:
	return absf((p - lip).dot(side)) <= 1.1


func step(delta: float, _dist: float) -> void:
	if pony != null and not pony.call("is_dashing"):
		pony_face(player.global_position)
	var a := _along(player.global_position)
	var lane := _on_lane(player.global_position)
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
	if lane and _was != -1.0 and not _grounded() and _was <= 0.15 and a > 0.15:
		# Already in the air off the lip (her own jump button): that counts as a launch.
		launched = true
		air_t = 0.0
	elif lane and _was != -1.0:
		# Off the lip without jumping, or straight into the crates.
		if _was <= 0.15 and a > 0.15 and _was > -RAMP_LEN:
			_crash()
		elif _was <= crate_from and a > crate_from:
			_crash()
	_was = a


func _grounded() -> bool:
	return player.is_on_floor() if player is CharacterBody3D else true


func can_act() -> bool:
	if launched or not _set:
		return false
	var a := _along(player.global_position)
	if not _on_lane(player.global_position):
		return false
	var v: Vector3 = player.get(&"velocity") if player is CharacterBody3D else Vector3.ZERO
	var fwd := Vector2(v.x, v.z).dot(Vector2(dir.x, dir.z))
	return a >= -lip_len and a <= 0.15 and fwd >= min_speed


func act() -> void:
	launched = true
	air_t = 0.0
	if player is CharacterBody3D:
		var body := player as CharacterBody3D
		body.velocity.y = 6.4 + 0.35 * crates.size()
	if player.has_method("play_once"):
		player.call("play_once", &"jump")
	sound(&"scoop_pop", player.global_position)


func _landed() -> void:
	launched = false
	cleared += 1
	pony_act(&"hop")
	sound(&"sparkle", player.global_position)
	if cleared >= NEED:
		say("That was SO COOL!")
		win()
		return
	say(["Whoa! Bigger!", "AWESOME! One more!"][mini(cleared - 1, 1)])
	_add_crate()
	pony_to(_beyond() + side * 2.4, 4.0)


func _crash() -> void:
	pony_act(&"sad")
	if misses < 2:
		say("Nooo! JUMP at the top!")
	fail()


func reset_round() -> void:
	launched = false
	_was = -1.0


func make_easier() -> void:
	lip_len = maxf(lip_len, 2.0)
	min_speed = 2.0


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play":
		return {"to": Vector3.INF}
	var p := player.global_position
	var a := _along(p)
	if _bot_stage == 0:
		# Round to the run-up start (off the lane while coming back past the crates).
		var back := start - dir * 1.5
		var via := back if absf((p - lip).dot(side)) > 1.4 or a < -RAMP_LEN - 0.5 else p - side * 2.0
		if flat(p, back) < 0.5:
			_bot_stage = 1
		return {"to": via if flat(p, back) > 0.5 else back}
	# The run: straight up the ramp and on past the crates.
	var end := _beyond() + dir * 2.0
	if flat(p, end) < 0.8 or a > crates.size() * CRATE + GAP + 1.0:
		_bot_stage = 0
	return {"to": end, "act": want_win and can_act() and a > -0.9, "look": pony.global_position + Vector3(0, 0.8, 0)}
