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
	var across := player.global_position - pony.global_position
	across.y = 0.0
	across = across.normalized() if across.length_squared() > 0.01 else Vector3.BACK
	var lane := clear_lane(across.rotated(Vector3.UP, PI * 0.5), 9.5, 9.0)
	var c: Vector3 = lane[0]
	dir = lane[1]
	side = dir.cross(Vector3.UP).normalized()
	ramp_at = on_ground(c - dir * 1.5)
	lip = on_ground(ramp_at + dir * RAMP_LEN * 0.5)
	start = on_ground(ramp_at - dir * 7.0)
	_build_ramp()
	for i in 1 + mini(tier, 1):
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


func start_play() -> void:
	launched = false
	_was = -1.0
	_cue.visible = true
	# She waits off to the side of the landing, to watch.
	pony_to(_beyond() + side * 2.4, 4.0)
	say("Your turn! Jump at the top!")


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
	if launched or not _set:
		return false
	var a := _along(player.global_position)
	if not _on_lane(player.global_position):
		return false
	var v: Vector3 = player.get(&"velocity") if player is CharacterBody3D else Vector3.ZERO
	var fwd := Vector2(v.x, v.z).dot(Vector2(dir.x, dir.z))
	return a >= -lip_len - fwd * EARLY and a <= 0.15 and fwd >= min_speed


func act() -> void:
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
		win()
		return
	_add_crate()
	if cleared == NEED - 1:
		_seat_hen()
	say(["Whoa! Bigger!", "That hen? She lives there."][mini(cleared - 1, 1)])
	pony_to(_beyond() + side * 2.4, 4.0)


func _crash() -> void:
	pony_act(&"sad")
	if misses < 2:
		say("Nooo! JUMP at the top!")
	fail()


func reset_round() -> void:
	launched = false
	_early = false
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
