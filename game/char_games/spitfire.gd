extends "res://char_games/char_game.gd"
## SPITFIRE: the Wonderbolts' drill sergeant. Two rows of three cones, hers and yours, face to face,
## and you are her reflection. She gallops to a cone: gallop to yours across from it. She jumps:
## jump. She stops dead: stop dead, not a hair. The ring under you closes: be done before it does.
## Each order comes a little quicker than the last. Late, or twitching, and she blows it dead and
## gives the same one again (soft fail).
## (Rewritten 2026-12-22: it was "run to the cone and stand still", three times.)
## SHOW: she runs through one of each. No button but jump: everything you do is something she did.

const APART := 3.6
const NEED := 8
const GOLD := Color(1.0, 0.8, 0.2)
const RED := Color(1.0, 0.25, 0.2)
const ORDERS: Array[StringName] = [&"run", &"jump", &"run", &"halt", &"jump", &"run", &"halt", &"run", &"jump", &"run"]

var dir := Vector3.BACK
var right := Vector3.RIGHT
var hers: Array[Vector3] = []
var yours: Array[Vector3] = []
var tips: Array[Node3D] = []
var at_i := 1
var drill := 0
var need := NEED
var order: StringName = &""
## "ready" (a breath), "go" (your time), "well" (done right)
var st: StringName = &"ready"
var st_t := 0.0
var span := 1.6
var still := 0.0
var ring: Decal
var mark: Decal
var pace := 1.0
var _set := false
var _demo := 0


func begin() -> void:
	timeout = 40.0
	show_seconds = 5.0
	need = by_tier(10, 12, 14)
	pace = by_tier(1.0, 0.86, 0.75)


func arena_size() -> float:
	return 6.5


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	var c := arena(arena_size())
	dir = (player.global_position - c) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.5 else Vector3.BACK
	# A bearing with room for both rows.
	for k in 8:
		var d := dir.rotated(Vector3.UP, 0.4 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0))
		var s := Vector3(-d.z, 0, d.x)
		var ok := true
		for x: float in [-1.0, 0.0, 1.0]:
			ok = ok and is_open(c + s * APART * x + d * 2.6, 0.8) and is_open(c + s * APART * x - d * 2.6, 0.8)
		if ok:
			dir = d
			break
	right = Vector3(-dir.z, 0, dir.x)
	for x: float in [-1.0, 0.0, 1.0]:
		for row: Array in [[hers, -2.6], [yours, 2.6]]:
			var at := on_ground(c + right * APART * x + dir * float(row[1]))
			(row[0] as Array[Vector3]).append(at)
			# The cone stands behind the mark, out of the way of your hooves.
			var cone := at + dir * (0.95 if float(row[1]) > 0.0 else -0.95)
			model(&"cone", on_ground(cone), 1.15, dir)
			if float(row[1]) > 0.0:
				tips.append(model(&"cone_lamp", on_ground(cone) + Vector3(0, 0.97, 0), 1.15, dir))
	ring = ground_cue(yours[1], GOLD, 1.0, 2.2)
	ring.visible = false
	mark = ground_cue(yours[1], Color(1.0, 0.55, 0.15), 0.85, 1.2)
	pony_to(hers[1], 7.0)


func _lamps(on: int) -> void:
	for i in tips.size():
		var lit := i == on
		tint(tips[i], GOLD if lit else Color(0.8, 0.78, 0.66), 1.2 if lit else 0.0)
		tips[i].scale = Vector3.ONE * (1.7 if lit else 1.15)


## She does it; `on` is the cone for a run.
func _she_does(what: StringName) -> void:
	match what:
		&"run":
			pony_to(hers[at_i] + (hers[at_i] - pony.global_position).normalized() * 0.5, 8.0)
			sound(&"race_gallop", pony.global_position)
		&"jump":
			pony_face(player.global_position)
			pony_act(&"jump")
			scene_cue(&"pinkie_boing", -8.0, 1.2)
		&"halt":
			pony_face(player.global_position)
			pony_act(&"rear")
			sound(&"gate_latch", pony.global_position)


func demo(_d: float, s: float) -> void:
	if _demo == 0 and s >= 0.6:
		_demo = 1
		say("Do what I do, rookie!")
		at_i = 2
		_she_does(&"run")
	elif _demo == 1 and s >= 1.9:
		_demo = 2
		_she_does(&"jump")
	elif _demo == 2 and s >= 3.1:
		_demo = 3
		_she_does(&"halt")
	elif _demo == 3 and s >= 4.2:
		_demo = 4
		at_i = 1
		_she_does(&"run")


func demo_focus() -> Vector3:
	return hers[1].lerp(pony.global_position, 0.6) + Vector3(0, 0.9, 0) if not hers.is_empty() else super()


func start_play() -> void:
	at_i = 1
	st = &"ready"
	st_t = -0.4


func _give() -> void:
	order = ORDERS[drill % ORDERS.size()]
	st = &"go"
	st_t = 0.0
	still = 0.0
	var quick := pace * (1.0 - 0.028 * drill) * (1.5 if eased else 1.0)
	match order:
		&"run":
			span = 1.0 * quick + flat(player.global_position, yours[at_i]) / 5.2
		&"jump":
			span = 1.35 * quick
		&"halt":
			span = 1.7
	ring.visible = true
	GroundCueScript.set_color(ring, GOLD if order != &"halt" else RED)
	_lamps(at_i)
	mark.global_position = yours[at_i]
	_she_does(order)


func step(delta: float, _dist: float) -> void:
	st_t += delta
	ring.global_position = on_ground(player.global_position)
	match st:
		&"ready", &"well":
			# (A breath to begin with, and less of one as you get into it: it was half of the drill.)
			if st_t < maxf(0.45 - 0.03 * drill, 0.24):
				return
			if st == &"well" or order == &"":
				var what := ORDERS[drill % ORDERS.size()]
				if what == &"run":
					at_i = (at_i + (1 if (drill * 7 + int(at_i)) % 2 == 0 else 2)) % 3
			_give()
		&"go":
			var k := clampf(st_t / span, 0.0, 1.0)
			ring.scale = Vector3(lerpf(2.1, 0.55, k), 1, lerpf(2.1, 0.55, k))
			match order:
				&"run":
					if flat(player.global_position, yours[at_i]) < 1.15:
						_well()
				&"jump":
					if up_by() > 0.3:
						_well()
				&"halt":
					# A moment to pull up; after that, not a hoof.
					if st_t > 0.65 and (player_speed() > 0.7 or up_by() > 0.4):
						_wrong()
						return
					if k >= 1.0:
						_well()
			if st == &"go" and k >= 1.0:
				_wrong()


func _well() -> void:
	drill += 1
	st = &"well"
	st_t = 0.0
	ring.visible = false
	_lamps(-1)
	burst(player.global_position + Vector3(0, 0.7, 0), GOLD, 8, 0.05)
	scene_cue(&"okay_sparkle", -3.0, 0.8 + 0.06 * drill)
	if drill >= need:
		pony_act(&"rear")
		say("Not bad. Wonderbolt material.")
		win()


func _wrong() -> void:
	pony_face(player.global_position)
	pony_act(&"shake")
	scene_cue(&"party_horn", -8.0, 0.7)
	if misses < 2:
		say("Again!")
	fail()


func reset_round() -> void:
	st = &"ready"
	st_t = -0.5
	ring.visible = false


func make_easier() -> void:
	pass  # `eased`: half as long again for each.


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play" or not want_win or st != &"go":
		return {}
	match order:
		&"run":
			return {"to": yours[at_i]}
		&"jump":
			return {"jump": st_t > 0.2}
		&"halt":
			return {"still": true}
	return {}
