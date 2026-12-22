extends "res://char_games/char_game.gd"
## BERRY PUNCH: grape stomping. Two tubs of grapes side by side; she stomps hers to a steady
## beat (a purple splash every stomp). Climb in yours and press E on her stomp: a ring shrinks
## onto your tub rim to land exactly on the beat. On the beat, your jug fills a notch; off it,
## a sad squelch (soft miss). Five good stomps.
## SHOW: she hops in and stomps four beats, her jug filling.

const NEED := 5

var her_tub := Vector3.ZERO
var my_tub := Vector3.ZERO
var beat := 0.9
var window := 0.2
var clock := 0.0
var last_beat := -1
var got := 0
var her_fill := 0
var my_jug: Node3D
var her_jug: Node3D
var cue: Node3D
var ring: Node3D
var _started := false
var _last_press := -1


var _set_up := false


func begin() -> void:
	pass


func arena_size() -> float:
	return 3.5


## Setup waits for the first frame: by then everything is in the tree and positions are real.
func _process_game(delta: float, dist: float) -> void:
	if not _set_up:
		_set_up = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	show_seconds = 6.0
	timeout = 30.0
	if pony != null:
		pony.set(&"scene_hold", true)
	var her: Vector3 = pony.global_position if pony != null else Vector3.ZERO
	var toward := player.global_position - her
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.BACK
	var across := toward.cross(Vector3.UP)
	var mid := arena(arena_size())
	her_tub = open_spot(mid - across * 1.4, 1.0)
	my_tub = open_spot(mid + across * 1.4, 1.0)
	for at in [her_tub, my_tub]:
		_tub(at)
	her_jug = _jug(open_spot(her_tub - toward * 1.4, 0.4))
	my_jug = _jug(open_spot(my_tub - toward * 1.4, 0.4))
	ring = marker(my_tub, Color(1.0, 0.85, 0.3))
	ring.scale = Vector3(1.0, 1.0, 1.0)
	# The beat cue: a purple ring that shrinks onto your tub's rim right on her stomp.
	cue = marker(my_tub, Color(0.85, 0.4, 1.0))
	cue.visible = false
	pony_to(her_tub, 3.0)


func demo(delta: float, st: float) -> void:
	if not _started and (st > 2.2 or (pony != null and flat(pony.global_position, her_tub) < 0.7)):
		_started = true
		clock = 0.0
		pony_face(player.global_position)
		say("Stomp with me!")
	if _started:
		_tick(delta)


func start_play() -> void:
	cue.visible = true


func step(delta: float, _dist: float) -> void:
	_tick(delta)
	var into := fmod(clock, beat) / beat
	var s := lerpf(2.6, 0.85, into)
	cue.scale = Vector3(s, 1.0, s)
	cue.global_position = my_tub + Vector3(0, 0.6, 0)
	# In the tub, only the beat is painted on it.
	ring.visible = flat(player.global_position, my_tub) > 1.0


func can_act() -> bool:
	if not _set_up:
		return false
	return flat(player.global_position, my_tub) < 1.0


func act() -> void:
	if player.has_method("play_once"):
		player.call("play_once", &"hop")
	var n := int(round(clock / beat))
	var off := absf(clock - n * beat)
	if off <= window and n != _last_press:
		_last_press = n
		got += 1
		_splash(my_tub)
		_fill(my_jug, got)
		sound(&"scoop_pop", my_tub)
		if got >= NEED:
			win()
		return
	sound(&"ui_denied", my_tub)
	fail()


func reset_round() -> void:
	pass


func make_easier() -> void:
	beat = 1.2
	window = 0.35
	clock = 0.0
	last_beat = -1
	_last_press = -1


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	var at := my_tub
	var there := flat(player.global_position, at) < 0.3
	var press := false
	if there and phase == &"play":
		var ph := fmod(clock, beat)
		if want_win:
			press = ph < 0.05 and int(round(clock / beat)) != _last_press
		else:
			press = absf(ph - beat * 0.5) < 0.02
	return {"to": at, "act": press, "look": her_tub if there else Vector3.INF}


# --- pieces ---------------------------------------------------------------------------

## Her stomp on every beat: a hop, a squelch, a splash, her jug fills.
func _tick(delta: float) -> void:
	clock += delta
	var n := int(floor(clock / beat))
	if n != last_beat:
		last_beat = n
		pony_act(&"hop")
		sound(&"hoof_wood", her_tub)
		_splash(her_tub)
		her_fill = mini(her_fill + 1, 8)
		_fill(her_jug, her_fill)


func _tub(at: Vector3) -> void:
	model(&"grape_tub", at)


func _jug(at: Vector3) -> Node3D:
	at = on_ground(at)
	# A glass pitcher; the juice inside grows.
	model(&"juice_jug", at, 1.0, player.global_position - at)
	var juice := model(&"juice_fill", at)
	juice.scale = Vector3(1, 0.02, 1)
	juice.set_meta(&"base", at + Vector3(0, 0.05, 0))
	return juice


func _fill(j: Node3D, n: int) -> void:
	var k := clampf(float(n) / float(NEED), 0.02, 1.0)
	j.scale = Vector3(1, k, 1)
	var base: Vector3 = j.get_meta(&"base")
	j.global_position = base + Vector3(0, 0.4 * k + 0.02, 0)


func _splash(at: Vector3) -> void:
	for k in 5:
		var d := model(&"drop", at + Vector3(0, 0.7, 0), 1.1)
		tint(d, Color(0.72, 0.22, 0.78), 0.2)
		var to := at + Vector3(randf_range(-1.0, 1.0), 1.4 + randf() * 0.5, randf_range(-1.0, 1.0))
		var tw := d.create_tween()
		tw.tween_property(d, "global_position", to, 0.25).set_ease(Tween.EASE_OUT)
		tw.tween_property(d, "scale", Vector3.ZERO, 0.2)
		tw.tween_callback(d.queue_free)
