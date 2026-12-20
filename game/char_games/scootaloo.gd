extends "res://char_games/char_game.gd"
## SCOOTALOO: wants to be cool. She hops each of three logs in a row; then you do: press E at
## each log to hop it, and she cheers. Walk through a log instead and she groans.

const LOGS := 3
const GAP := 3.6
const HALF := 1.5
const NEAR := 1.9

var logs: Array = []
var dir := Vector3.FORWARD
var cleared: Array = []
var sides: Array = []
var her_start := Vector3.ZERO
var near := NEAR
var _set := false
var _bot_lined := false



func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true

func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	timeout = 25.0
	show_seconds = 3.6
	her_start = pony.global_position
	var c := arena(8.0)
	var dir0 := player.global_position - c
	dir0.y = 0.0
	dir0 = dir0.normalized() if dir0.length_squared() > 0.01 else Vector3.BACK
	# A short course on open ground, running toward you: three logs a run-up apart. The whole
	# lane (run-up to run-out, log ends included) must be clear; else another bearing.
	var start := Vector3.ZERO
	for k in 12:
		var ang := 0.5 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0)
		dir = dir0.rotated(Vector3.UP, ang)
		var side := dir.cross(Vector3.UP).normalized()
		start = c + side * 2.5 + dir * 2.0
		var a := start - dir * 2.0
		var b := start + dir * (GAP * float(LOGS - 1) + 3.5)
		if open_line(a, b) and open_line(a + side * HALF, b + side * HALF) and open_line(a - side * HALF, b - side * HALF):
			break
	for i in LOGS:
		var at := on_ground(start + dir * GAP * float(i))
		var l := prop(&"cylinder", Vector3(0.4, HALF * 2.0, 0.4), Color(0.55, 0.36, 0.2), at + Vector3(0, 0.2, 0))
		l.look_at(l.global_position + dir, Vector3.UP)
		l.rotate_object_local(Vector3.FORWARD, PI * 0.5)
		logs.append(l)
		cleared.append(false)
		sides.append(0.0)


func _log_at(i: int) -> Vector3:
	var p := (logs[i] as Node3D).global_position
	return Vector3(p.x, p.y - 0.2, p.z)


func demo(_d: float, st: float) -> void:
	if st < 0.05:
		say("Watch this!")
		pony.global_position = _log_at(0) - dir * 1.5
		pony_to(_log_at(LOGS - 1) + dir * 1.5, 3.6)
	# A hop over each log as she gets to it.
	for i in LOGS:
		if flat(pony.global_position, _log_at(i)) < 0.6 and absf(fmod(st, 0.3)) < 0.02:
			pony_act(&"jump")


func start_play() -> void:
	pony_face(player.global_position)
	say("Your turn! Be awesome!")


func _next() -> int:
	return cleared.find(false)


func step(_delta: float, _dist: float) -> void:
	for i in LOGS:
		var rel := player.global_position - _log_at(i)
		rel.y = 0.0
		var s := signf(rel.dot(dir))
		var lateral := absf(rel.dot(dir.cross(Vector3.UP)))
		var was: float = sides[i]
		sides[i] = s
		if was != 0.0 and s != was and lateral <= HALF + 0.3 and not cleared[i]:
			# Straight through it, no hop.
			if misses < 2:
				say("Nooo, HOP it!")
			fail()
			return


func can_act() -> bool:
	var i := _next()
	return i >= 0 and flat(player.global_position, _log_at(i)) <= near


func act() -> void:
	var i := _next()
	cleared[i] = true
	# A hop: up off the ground (her controller carries her over).
	if player is CharacterBody3D:
		(player as CharacterBody3D).velocity.y = 6.0
	if player.has_method("play_once"):
		player.call("play_once", &"jump")
	pony_act(&"hop")
	sound(&"scoop_pop", player.global_position)
	var l := logs[i] as Node3D
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3(1.3, 1.0, 1.3), 0.1)
	tw.tween_property(l, "scale", Vector3.ONE, 0.15)
	if _next() < 0:
		say("That was SO COOL!")
		win()
	else:
		say(["Whoa!", "Awesome!"][i % 2])


func reset_round() -> void:
	for i in LOGS:
		cleared[i] = false
		sides[i] = 0.0


func make_easier() -> void:
	near = NEAR * 1.6


func bot(want_win: bool) -> Dictionary:
	if not _set:
		return {}
	var i := _next()
	if i < 0:
		return {"to": Vector3.INF}
	# Walk the course from its start end toward the far end.
	var at := _log_at(i)
	var before := at - dir * 1.0
	var end := _log_at(LOGS - 1) + dir * 3.0
	if not want_win:
		# Wrong: walk the course straight through the logs, no hops.
		if not _bot_lined:
			_bot_lined = flat(player.global_position, _log_at(0) - dir * 2.0) < 0.6
			return {"to": _log_at(0) - dir * 2.0}
		return {"to": end}
	if flat(player.global_position, before) > 0.5 and float(sides[i]) <= 0.0:
		return {"to": before}
	return {"to": at + dir * 1.2, "act": can_act(), "look": pony.global_position + Vector3(0, 0.8, 0)}


## Her course: the middle log.
func demo_focus() -> Vector3:
	return _log_at(LOGS / 2) + Vector3(0, 0.6, 0) if logs.size() == LOGS else super()
