extends "res://char_games/char_game.gd"
## MARBLE PIE: painfully shy. She half-hides beside a big boulder. She shows it: peeks out, takes
## two little steps toward you, catches you seeing her and ducks back. A glowing ring is
## where to wait. Stand in it, stay still, and look AWAY: only then does she step closer
## (soft hoofsteps, little glowing hoofprints behind her). Look at her and she freezes with
## her face hidden. Move while she is out in the open = she scurries back behind her boulder
## (soft fail). She reaches your side = win.

const STEP := 0.7

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var spot := Vector3.ZERO
var ring: MeshInstance3D
var step_t := 0.0
var step_every := 0.8
var demo_stage := 0
var prints := 0


func begin() -> void:
	timeout = 30.0
	show_seconds = 4.0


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
		pony_to(o, 6.0)
	var to_p := player.global_position - o
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	# Her boulder, between her and you; she hides behind it.
	var rock := open_spot(o + dir * 0.9 - right * 1.1, 0.8, 2.0)
	prop(&"sphere", Vector3(2.4, 1.9, 1.8), Color(0.55, 0.52, 0.55), rock + Vector3(0, 0.8, 0))
	prop(&"sphere", Vector3(1.2, 0.9, 1.0), Color(0.5, 0.48, 0.52), rock + right * 1.2 + Vector3(0, 0.35, 0))
	home = o
	# The waiting ring between her and you (never behind you), 5 to 10 m from her.
	var gap := clampf(flat(o, player.global_position) * 0.7, 5.0, 10.0)
	spot = open_spot(o + dir * gap, 1.2, 4.0)
	pony_face(o + dir)


func _peek() -> Vector3:
	return on_ground(home + dir * 0.6)


func demo(_delta: float, s: float) -> void:
	if demo_stage == 0 and s > 0.3:
		demo_stage = 1
		pony_to(_peek() + dir * 1.4, 1.4)
	elif demo_stage == 1 and s > 2.4:
		demo_stage = 2
		pony_act(&"startle")
		pony_to(home, 4.0)


func start_play() -> void:
	ring = marker(spot, Color(0.75, 0.65, 0.95))


func _out() -> bool:
	return flat(pony.global_position, home) > 1.2


func _seen() -> bool:
	return looking_at(pony.global_position + Vector3(0, 0.8, 0), 40.0)


func step(delta: float, _dist: float) -> void:
	var inside := flat(player.global_position, spot) < 1.4
	if _out() and not player_still() and step_t > -10.0:
		fail()
		return
	if not inside:
		return
	# Close enough to be at your side (the camera behind you sees her there): she made it.
	if flat(pony.global_position, player.global_position) < 2.3:
		pony_face(player.global_position)
		win()
		return
	if _seen():
		pony_face(pony.global_position + (pony.global_position - player.global_position))
		pony_to(pony.global_position, 1.0)
		step_t = 0.0
		return
	step_t += delta
	if step_t >= step_every:
		step_t = 0.0
		var pp := pony.global_position
		var to := player.global_position - pp
		to.y = 0.0
		if to.length() < 1.6:
			pony_face(player.global_position)
			win()
			return
		# dash_to stops 0.6 m short of its point: aim past the step.
		pony_to(pp + to.normalized() * (STEP + 0.6), 1.6)
		sound(&"hoof_grass", pp)
		prints += 1
		var hp := prop(&"cylinder", Vector3(0.16, 0.01, 0.2), Color(0.85, 0.7, 1.0), on_ground(pp) + right * (0.12 if prints % 2 == 0 else -0.12) + Vector3(0, 0.02, 0), 1.2)
		var tw := hp.create_tween()
		tw.tween_interval(4.0)
		tw.tween_property(hp, "scale", Vector3.ZERO, 0.6)
		tw.tween_callback(hp.queue_free)


func reset_round() -> void:
	pony_act(&"startle")
	pony.global_position = home
	pony_to(home, 4.0)
	step_t = 0.0


func make_easier() -> void:
	step_every = 0.5


func bot(want_win: bool) -> Dictionary:
	if spot == Vector3.ZERO:
		return {}
	var inside := flat(player.global_position, spot) < 0.6
	if not inside and not (not want_win and _out()):
		return {"to": spot}
	if want_win:
		var away := player.global_position - pony.global_position
		away.y = 0.0
		return {"look": player.global_position + away.normalized() * 6.0 + Vector3(0, 1.0, 0)}
	if _out():
		return {"to": pony.global_position, "look": player.global_position + (player.global_position - pony.global_position) * 3.0}
	return {"look": player.global_position + (player.global_position - pony.global_position) * 3.0}
