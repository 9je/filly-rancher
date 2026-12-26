extends "res://char_games/char_game.gd"
## STARLIGHT GLIMMER: teleport magic. She goes up in light, and the light flies: a streak of stars
## over the grass to where she will come out. Several places glow; only one has the streak end in
## it. Be standing there when she pops out and you are nose to nose. Anywhere else, she laughs and
## goes again (soft fail). Five times or more, each quicker than the last.
## (Rewritten 2026-12-22: it was "walk up to her, press E", three times.)
## SHOW: she does it once, slowly. No button: watch, and be there first.

const NEED := 4
const HERE := 1.7
const TEAL := Color(0.35, 0.95, 0.85)
const VIOLET := Color(0.8, 0.45, 1.0)

var c := Vector3.ZERO
var spots: Array[Vector3] = []
var cues: Array[Node3D] = []
var hits := 0
var need := NEED
var true_i := 0
var from := Vector3.ZERO
## gap (she stands there), fly (she is the streak), over (she has popped out)
var st: StringName = &"gap"
var st_t := 0.0
var pop_at := 2.0
var slack := 1.1
const FLY := 0.75
## Stood where she is coming out, this long: she comes out. (She kept you standing there till her time was up, 2026-12-25.)
const READY := 0.25
## Nose to nose, then off she goes again: a breath after you had her, a longer one if you did not.
var _gap := 1.0
var _here := 0.0
var _glint_t := 0.0
var _set := false
var _demo := 0


func begin() -> void:
	timeout = 44.0
	show_seconds = 4.4
	need = by_tier(NEED + 1, 6, 7)
	slack = by_tier(1.3, 1.1, 0.8)


func arena_size() -> float:
	return 7.0


## (Her five places are all round you.)
func stands_back() -> float:
	return 7.0


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		c = arena(arena_size())
		pony_to(c, 5.0)
		for i in 5:
			var a := TAU * i / 5.0 + 0.4
			spots.append(open_spot(c + Vector3(sin(a), 0, cos(a)) * 5.6, 1.0, 3.0, spots, 3.5))
			var q := ground_cue(spots[i], TEAL, 1.5, 2.8)
			q.visible = false
			cues.append(q)
	super(delta, dist)


## Gone, in a flash; every place there is glows.
func _vanish(to: int, wait: float) -> void:
	true_i = to
	from = pony.global_position
	burst(from + Vector3(0, 1.0, 0), VIOLET, 12, 0.0)
	scene_cue(&"spin_swish", -5.0, 1.4)
	pony.visible = false
	st = &"fly"
	st_t = 0.0
	_here = 0.0
	pop_at = wait
	for q in cues:
		q.visible = true


func _pop_out() -> void:
	var at := spots[true_i]
	pony.visible = true
	pony.global_position = at
	pony_to(at, 1.0)
	pony_face(player.global_position)
	burst(at + Vector3(0, 1.0, 0), TEAL, 12, 0.08)
	magic(0.7, [], true)
	scene_cue(&"pop_up", -3.0, 1.1)
	for i in cues.size():
		cues[i].visible = false
		if i != true_i:
			puff(spots[i] + Vector3(0, 0.3, 0), 0.8, Color(0.6, 0.95, 0.9, 0.5), 0.8, 0.6)
	st = &"over"
	st_t = 0.0


## The streak: up off the grass and down into the place she will be; then that light simmers with
## the rest and tells you nothing.
func _streak(delta: float) -> void:
	var k := clampf(st_t / FLY, 0.0, 1.0)
	_glint_t -= delta
	if k < 1.0:
		while _glint_t <= 0.0:
			_glint_t += 0.016
			var at := from.lerp(spots[true_i], k) + Vector3(0, 1.0 + 1.5 * sin(k * PI) - 0.6 * k, 0)
			var s := glow_sprite(&"star", at + Vector3(randf_range(-0.12, 0.12), randf_range(-0.12, 0.12), randf_range(-0.12, 0.12)),
				randf_range(0.4, 0.75), VIOLET.lerp(TEAL, k).lightened(0.25))
			var tw := s.create_tween()
			tw.tween_property(s, "scale", Vector3.ZERO, 0.6)
			tw.tween_callback(s.queue_free)
	elif _glint_t <= 0.0:
		_glint_t = 0.07
		glint(spots[randi() % spots.size()] + Vector3(0, 1.0, 0), TEAL)
	for i in cues.size():
		var p := 1.0 + 0.12 * sin(t * 7.0 + i)
		cues[i].scale = Vector3(p, 1, p)


func demo(delta: float, s: float) -> void:
	if _demo == 0 and s > 0.1:
		magic(0.8)
	if _demo == 0 and s > 0.6:
		_demo = 1
		say("Catch me if you can.")
		_vanish(_far_from(pony.global_position), 2.3)
	if st == &"fly":
		st_t += delta
		_streak(delta)
		if st_t >= pop_at:
			_pop_out()
			pony_act(&"hop")


func demo_focus() -> Vector3:
	if st == &"fly":
		return from.lerp(spots[true_i], clampf(st_t / FLY, 0.0, 1.0)) + Vector3(0, 0.9, 0)
	return pony.global_position + Vector3(0, 0.9, 0)


func start_play() -> void:
	pony.visible = true
	st = &"gap"
	st_t = 0.0


## One you must run to: not beside you, nor where she stands.
func _far_from(p: Vector3) -> int:
	var ok: Array[int] = []
	var best := 0
	for i in spots.size():
		var d := flat(spots[i], p)
		if d > 4.0 and flat(spots[i], pony.global_position) > 1.5:
			ok.append(i)
		if d > flat(spots[best], p):
			best = i
	# (The first ones near enough to run to with a look round first; right across comes later.)
	if hits < 2 and phase == &"play" and ok.size() > 1:
		ok.sort_custom(func(a: int, b: int) -> bool: return flat(spots[a], p) < flat(spots[b], p))
		ok.resize(ceili(ok.size() * 0.5))
	return ok[randi() % ok.size()] if not ok.is_empty() else best


func step(delta: float, _dist: float) -> void:
	st_t += delta
	match st:
		&"gap", &"over":
			if st_t > _gap - 0.45:
				magic(0.6)
			if st_t >= _gap:
				var i := _far_from(player.global_position)
				var run := maxf(flat(player.global_position, spots[i]) - HERE, 0.0) / 5.2 + 0.6 * turn_secs(spots[i])
				_vanish(i, FLY * 0.5 + run + slack * (1.0 - 0.09 * hits) * (1.7 if eased else 1.0))
		&"fly":
			_streak(delta)
			var here := st_t > FLY and flat(player.global_position, spots[true_i]) <= HERE and player_speed() < 1.0
			_here = _here + delta if here else 0.0
			if st_t >= maxf(pop_at, FLY) or _here > READY:
				_pop_out()
				if flat(player.global_position, spots[true_i]) <= HERE:
					_caught_her()
				else:
					_gap = 1.0
					pony_act(&"laugh")
					if misses < 2:
						say("Over here!")
					fail()


func _caught_her() -> void:
	hits += 1
	_gap = 0.4
	pony_act(&"startle")
	sound(&"sparkle")
	burst(pony.global_position.lerp(player.global_position, 0.5) + Vector3(0, 1.2, 0), Color(1.0, 0.9, 0.5), 12, 0.2)
	if hits >= need:
		say("Not bad. Not bad at all.")
		win()


func reset_round() -> void:
	pass


## A last wink out of sight, and back at your side.
func ending(s: float, d: float) -> void:
	if _on_beat(2, s, 0.05):
		magic(1.6, [], true)
	if _on_beat(0, s, 0.55):
		burst(pony.global_position + Vector3(0, 1, 0), VIOLET, 10, 0.0)
		scene_cue(&"spin_swish", -5.0, 1.5)
		pony.visible = false
	if _on_beat(1, s, 0.85):
		var you := player.global_position
		var at := you + ((pony.global_position - you) * Vector3(1, 0, 1)).normalized() * 2.4
		pony.global_position = at + Vector3(0, 0.05, 0)
		pony.visible = true
		pony_face(you)
		pony_act(&"hop")
		burst(at + Vector3(0, 1, 0), TEAL, 12, 0.1)
		scene_cue(&"pop_up", -3.0, 1.2)
		hearts(4)


func _exit_tree() -> void:
	if pony != null and is_instance_valid(pony):
		pony.visible = true
	super()


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play" or not want_win or st != &"fly":
		return {}
	return {"to": spots[true_i]}
