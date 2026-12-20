extends "res://char_games/char_game.gd"
## STARLIGHT GLIMMER: teleport magic. "Tag!" Reach her and press E; in a flash she blinks to
## a new spot. Three tags. Too slow and she blinks off laughing (and a little nearer).

const NEED := 3
const TAG := 2.2
const WAIT := 7.0

var tags := 0
var since := 0.0
var wait := WAIT
var near := 9.0
var _set := false


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		timeout = 25.0
		show_seconds = 2.2
		wait = by_tier(WAIT, 5.5, 4.5)
	super(delta, dist)


func _flash(at: Vector3) -> void:
	for i in 10:
		var c := Color(0.85, 0.45, 1.0) if i % 2 == 0 else Color(0.5, 0.85, 1.0)
		var s := prop(&"sphere", Vector3(0.14, 0.14, 0.14), c, at + Vector3(0, 1.0, 0), 3.0)
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", at + Vector3(randf_range(-1, 1), randf_range(0.4, 2.0), randf_range(-1, 1)), 0.4)
		tw.parallel().tween_property(s, "scale", Vector3.ZERO, 0.45)
		tw.tween_callback(s.queue_free)


func _blink(r: float) -> void:
	_flash(pony.global_position)
	# Open ground she can be reached on in a straight run.
	var a := randf() * TAU
	var to := Vector3.INF
	for k in 8:
		var q := open_spot(player.global_position + Vector3(cos(a + k * 0.8), 0, sin(a + k * 0.8)) * r, 1.0, 2.0)
		if open_line(player.global_position, q):
			to = q
			break
	if to == Vector3.INF:
		to = open_spot(player.global_position + Vector3(cos(a), 0, sin(a)) * r, 1.0, 5.0)
	pony.global_position = to
	pony_to(to, 1.0)
	pony_face(player.global_position)
	_flash(to)
	if is_inside_tree() and SceneSound.has(&"spin_swish"):
		SceneSound.play(self, &"spin_swish", -6.0, 1.4)
	since = 0.0


func demo(_d: float, st: float) -> void:
	if st < 0.05:
		say("Tag! Catch me if you can.")
	if absf(st - 1.0) < 0.01:
		_blink(7.0)


func start_play() -> void:
	since = 0.0


func step(delta: float, _dist: float) -> void:
	since += delta
	if since >= wait:
		pony_act(&"laugh")
		if misses < 2:
			say("Too slow!")
		fail()


func can_act() -> bool:
	return flat(player.global_position, pony.global_position) <= TAG


func act() -> void:
	tags += 1
	sound(&"sparkle")
	if tags >= NEED:
		say("Not bad. Not bad at all.")
		win()
		return
	_blink(near + randf_range(-1.0, 1.0))


func reset_round() -> void:
	_blink(maxf(4.0, near - 2.0))


func make_easier() -> void:
	near = 5.0
	wait = WAIT * 1.6


func bot(want_win: bool) -> Dictionary:
	if not _set:
		return {}
	if want_win:
		return {"to": pony.global_position, "act": can_act(), "look": pony.global_position + Vector3(0, 1, 0)}
	return {"to": Vector3.INF}
