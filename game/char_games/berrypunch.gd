extends "res://char_games/char_game.gd"
## BERRY PUNCH: grape stomping. Two tubs of grapes side by side; she stomps hers to a steady
## beat (a purple splash every stomp). Climb in yours.
##   1. STOMP: E on her stomp; a ring shrinks onto your tub rim to land exactly on the beat. On the
##      beat, your jug fills a notch; off it, a sad squelch (soft miss).
##   2. HIC: she drinks hers. It is only juice. Now the beat staggers, early and late, and some of
##      them are not stomps at all: a green bubble swells where the ring should be, and that beat is
##      hers alone. Stomp on a hiccup and you get the tub in your face.
##      Or, the next time (turn_kind, never the same one twice running), DO WHAT I DO: she stomps you a line of it, a drop up in
##      the air for every stomp and a green bubble for every hiccup, and you stomp it back; where the bubble is, you do not. They
##      get longer, and stagger. The last is the one everypony knows the end of, and she nods off just before it.
##   3. THE BIG ONE: one long gold ring. Land it together and the tubs go up, with you on top.
##
## THE WIKI ("Berry Punch" / "Berryshine"; looked at 2026-12-30): plum coat, raspberry mane, a bunch of grapes and a strawberry for a
## mark; her designer called her Pinot Noir. (It is only juice. Everything here says so.)
## SHOW: she hops in and stomps four beats, her jug filling.
## (2026-12-22: it was five stomps to one steady beat and no more. 2026-12-30: and the same hiccups in the same places.)

const LookHere := preload("res://world/look_here.gd")
const SOBER := 5
const TIPSY := 6
const BEATS: Array[StringName] = [&"stomp", &"hic", &"stomp", &"stomp", &"hic", &"stomp", &"hic", &"stomp", &"stomp", &"hic"]
## (Against the beat length: she is late, early, late...)
const STAGGER: Array[float] = [1.0, 1.25, 0.85, 1.3, 1.05, 0.8, 1.2, 0.95, 1.35, 1.0]
const RIM_Y := 0.85
const RIM_R := 0.95
const JUICE := Color(0.72, 0.22, 0.78)

var her_tub := Vector3.ZERO
var my_tub := Vector3.ZERO
var beat := 0.9
var window := 0.2
## The beat now running: what it is, how long, how far in, and if you have stomped for it; and the
## one before it (you may be a hair late).
var kind: StringName = &"stomp"
var beat_len := 0.9
var beat_t := 0.0
var pressed := false
var was_kind: StringName = &""
var was_pressed := true
var tipsy := false
var beat_i := 0
var sober_need := SOBER
var tipsy_need := TIPSY
var bub: Node3D
var gold: Node3D
## Where the hoop is on the beat: it lies there, on the rim, and flashes when you have it.
var rim: Node3D
var geyser := -1.0
var got := 0
var her_fill := 0
var my_jug: Node3D
var her_jug: Node3D
var cue: Node3D
var ring: Node3D
var _started := false
var _glow_t := 0.0


var _set_up := false


static var _last_turn := -1
var turn_kind: StringName = &"hiccups"
var part_now: StringName:
	get: return turn_kind if echoing or tipsy else &"stomp"


func begin() -> void:
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"hiccups", &"echo"][_last_turn]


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
	timeout = 45.0
	beat = by_tier(0.9, 0.82, 0.74)
	window = by_tier(0.2, 0.17, 0.14)
	sober_need = by_tier(SOBER, 4, 4)
	tipsy_need = by_tier(TIPSY, 7, 8)
	beat_len = beat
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
	# (Beside your tub: straight behind it you stood in front of it yourself.)
	my_jug = _jug(open_spot(my_tub + across * 1.45 - toward * 0.5, 0.4))
	ring = marker(my_tub, Color(1.0, 0.85, 0.3))
	ring.scale = Vector3(1.0, 1.0, 1.0)
	# The beat cue: a purple ring that shrinks onto your tub's rim right on her stomp.
	# (Hoops in the air at the rim, not light on the grass: the tub stood on that, and the last of it, the beat itself, was
	# never seen. 2026-12-25.)
	cue = _hoop(Color(1.0, 0.5, 1.0))
	gold = _hoop(Color(1.0, 0.8, 0.15))
	rim = _hoop(Color(1.0, 1.0, 1.0, 0.75))
	bub = model(&"bubble", my_tub, 0.1)
	tint(bub, Color(0.45, 0.95, 0.4), 0.3)
	bub.visible = false
	pony_to(her_tub, 3.0)


## A flat hoop over your tub, a metre in radius.
func _hoop(color: Color) -> Node3D:
	var s := glow_sprite(&"hoop", my_tub + Vector3(0, RIM_Y, 0), 2.0 / 0.88, color)
	s.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	s.axis = Vector3.AXIS_Y
	s.no_depth_test = true
	s.visible = false
	return s


func stands_back() -> float:
	return 5.0


func demo(delta: float, st: float) -> void:
	if not _started and (st > 2.2 or (pony != null and flat(pony.global_position, her_tub) < 0.7)):
		_started = true
		pony_face(player.global_position)
		say("Stomp with me!")
	if _started:
		_tick(delta)


func start_play() -> void:
	cue.visible = true
	LookHere.at(self, my_tub)


func step(delta: float, _dist: float) -> void:
	if geyser >= 0.0:
		_up_we_go(delta)
		return
	if echoing:
		_echo(delta)
		return
	_tick(delta)
	var into := clampf(beat_t / beat_len, 0.0, 1.0)
	cue.visible = kind == &"stomp"
	gold.visible = kind == &"big"
	bub.visible = kind == &"hic"
	if kind == &"hic":
		bub.scale = Vector3.ONE * lerpf(0.15, 1.7, into)
		bub.global_position = my_tub + Vector3(0.05 * sin(t * 13.0), 1.0 + 1.0 * into, 0)
	else:
		var s := lerpf(3.4 if kind == &"big" else 2.6, RIM_R, into)
		for c: Node3D in [cue, gold]:
			c.scale = Vector3(s, 1.0, s)
	_glow_t = maxf(0.0, _glow_t - delta * 4.0)
	rim.visible = _in_tub()
	rim.scale = Vector3(RIM_R + 0.25 * _glow_t, 1.0, RIM_R + 0.25 * _glow_t)
	# In the tub, only the beat is painted on it.
	ring.visible = not _in_tub()


func can_act() -> bool:
	if not _set_up:
		return false
	return geyser < 0.0 and _in_tub()


## In at the rim, out half a metre past it: a stomp on the beat is not lost to one step of drifting (2026-12-31: half the
## misses of the second part were that, and nothing said so).
var _was_in := false


func _in_tub() -> bool:
	_was_in = flat(player.global_position, my_tub) < (1.5 if _was_in else 1.0)
	return _was_in


func act() -> void:
	if player.has_method("play_once"):
		player.call("play_once", &"hop")
	if echoing:
		_answer()
		return
	# Which beat was that for: this one a hair early, the last a hair late, or neither.
	var what := &""
	if beat_len - beat_t <= window and not pressed:
		what = kind
		pressed = true
	elif beat_t <= window and not was_pressed:
		what = was_kind
		was_pressed = true
	match what:
		&"stomp":
			got += 1
			_glow_t = 1.0
			_splash(my_tub)
			_fill(my_jug, got)
			sound(&"scoop_pop", my_tub)
		&"big":
			geyser = 0.0
			_blow()
		&"hic":
			# In the face.
			_splash(my_tub, 12)
			puff(player.global_position + Vector3(0, 1.1, 0), 1.6, Color(0.72, 0.3, 0.8, 0.9), 0.2, 0.7)
			scene_cue(&"pinkie_squeak", -4.0, 0.7)
			if player.has_method("stumble"):
				player.call("stumble", 0.7)
			fail()
		_:
			sound(&"ui_denied", my_tub)
			fail()


func reset_round() -> void:
	pass


func make_easier() -> void:
	beat = 1.15
	window = 0.32


## Both tubs from the side, once you are in yours: over your shoulder it was her head before the rings (2026-12-31).
func play_shot() -> Array:
	if not _in_tub() or geyser >= 0.0:
		return []
	shot_fades = false
	var between := her_tub.lerp(my_tub, 0.62)
	var way := (her_tub - my_tub).cross(Vector3.UP).normalized()
	if way.dot(her_tub - her_jug.global_position) < 0.0:
		way = -way
	return [between + way * 6.0 + Vector3(0, 3.8, 0), between + Vector3(0, 0.8, 0)]


func act_word() -> String:
	return "Stomp"


func count() -> String:
	return "%d/%d" % [mini(got, sober_need + tipsy_need), sober_need + tipsy_need] if phase == &"play" and kind != &"big" and geyser < 0.0 else ""


func task() -> String:
	if phase == &"show" or player == null or not _in_tub() and geyser < 0.0:
		return "Climb into the glowing tub"
	if echoing:
		return "Stomp it back with E" if e_state == &"answer" else "Watch which beats she stomps"
	if kind == &"big" or geyser >= 0.0:
		return "Press E when gold ring closes"
	return "E on rings, not green bubbles" if tipsy else "Press E when the rings meet"


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	var at := my_tub
	var there := can_act()
	var press := false
	if there and phase == &"play" and echoing:
		press = _bot_echo(want_win)
	elif there and phase == &"play":
		if want_win:
			press = kind != &"hic" and not pressed and beat_len - beat_t < 0.05
		else:
			press = absf(beat_t - beat_len * 0.5) < 0.02
	# (There is a hoop closing, or a bubble to keep off: that is the game, not a wait.)
	return {"to": at, "act": press, "watch": there and phase == &"play" and geyser < 0.0, "look": her_tub if there else Vector3.INF}


## Her stomp on every beat: a hop, a squelch, a splash, her jug fills. Or a hiccup.
func _tick(delta: float) -> void:
	beat_t += delta
	if beat_t < beat_len:
		return
	beat_t -= beat_len
	if kind == &"hic":
		pony_act(&"startle")
		show_mood(&"dazed_goofy", 0.8)
		scene_cue(&"pinkie_squeak", -2.0, 1.3)
		_bubbles(pony.global_position + Vector3(0, 1.5, 0), 3)
		puff(bub.global_position, 1.6, Color(0.6, 1.0, 0.5, 0.7), 0.4, 0.4)
	else:
		pony_act(&"hop")
		sound(&"hoof_wood", her_tub)
		_splash(her_tub)
		her_fill = mini(her_fill + 1, sober_need + tipsy_need)
		_fill(her_jug, her_fill)
	was_kind = kind
	was_pressed = pressed
	pressed = false
	_next_beat()


func _next_beat() -> void:
	kind = &"stomp"
	beat_len = beat
	if phase != &"play":
		return
	if not tipsy:
		if got >= sober_need:
			_drink()
		return
	if got >= sober_need + tipsy_need:
		kind = &"big"
		beat_len = beat * 2.2
		pony_act(&"rear")
		return
	if turn_kind == &"echo":
		_echo_starts()
		return
	kind = BEATS[beat_i % BEATS.size()]
	beat_len = beat * STAGGER[beat_i % STAGGER.size()] * 1.08
	beat_i += 1


## Down in one.
func _drink() -> void:
	tipsy = true
	kind = &"hic"
	beat_len = 1.2
	say("Hic! It's only juice!")
	show_mood(&"dazed_goofy", 2.5)
	var full := her_jug.scale.y
	var tw := her_jug.create_tween()
	tw.tween_method(func(k: float) -> void: _fill(her_jug, k), full * (sober_need + tipsy_need), 0.0, 0.8)
	her_fill = 0
	_bubbles(her_jug.global_position + Vector3(0, 0.8, 0), 6)


func _bubbles(at: Vector3, n: int) -> void:
	for i in n:
		var b := model(&"bubble", at, 0.12 + 0.12 * randf())
		tint(b, Color(0.6, 1.0, 0.55), 0.2)
		var tw := b.create_tween()
		tw.tween_interval(0.1 * i)
		tw.tween_property(b, "global_position", at + Vector3(randf_range(-0.5, 0.5), 1.2 + randf(), randf_range(-0.5, 0.5)), 1.1)
		tw.tween_callback(b.queue_free)


# --- the big one --------------------------------------------------------------------------

const RISE := 2.3


func _blow() -> void:
	gold.visible = false
	cue.visible = false
	rim.visible = false
	bub.visible = false
	ring.visible = false
	jolt(0.5)
	scene_cue(&"boulder_plonk", 0.0, 0.8)
	scene_cue(&"party_pop", -2.0, 0.6)
	show_mood(&"dazed_goofy", RISE)
	pony_act(&"rear")


## Two fountains of it, and the pair of you on top, over once, and down.
func _up_we_go(delta: float) -> void:
	geyser += delta
	var k := clampf(geyser / RISE, 0.0, 1.0)
	var y := 4.2 * sin(k * PI)
	ride(my_tub + Vector3(0, y, 0), true)
	set_flip(TAU * smoothstep(0.25, 0.75, k))
	pony.global_position = her_tub + Vector3(0, y * 0.9, 0)
	if "velocity" in pony:
		pony.set(&"velocity", Vector3.ZERO)
	if int(geyser / 0.05) != int((geyser - delta) / 0.05) and k < 0.8:
		for at: Vector3 in [my_tub, her_tub]:
			puff(at + Vector3(randf_range(-0.2, 0.2), 0.7 + randf() * maxf(0.0, y - 0.6), randf_range(-0.2, 0.2)), 1.3, Color(0.7, 0.25, 0.8, 0.95), 0.9, 0.5)
		_splash(my_tub, 3, y)
		_splash(her_tub, 3, y)
	if k >= 1.0:
		set_flip(0.0)
		ride_end()
		_splash(my_tub, 10)
		_splash(her_tub, 10)
		if asleep:
			asleep = false
			_awake()
			say("...Huh? Did we win?" if misses < 3 else "...Whose turn is it? Hic!")
		win()


func _exit_tree() -> void:
	if is_instance_valid(player):
		set_flip(0.0)
	if asleep:
		_awake()
	super()


# --- pieces ---------------------------------------------------------------------------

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


func _fill(j: Node3D, n: float) -> void:
	var k := clampf(n / float(sober_need + tipsy_need), 0.02, 1.0)
	j.scale = Vector3(1, k, 1)
	var base: Vector3 = j.get_meta(&"base")
	j.global_position = base + Vector3(0, 0.4 * k + 0.02, 0)


func _splash(at: Vector3, n := 5, up := 0.0) -> void:
	for k in n:
		var d := model(&"drop", at + Vector3(0, 0.7 + up, 0), 1.1)
		tint(d, JUICE, 0.2)
		var to := at + Vector3(randf_range(-1.0, 1.0), 1.4 + up + randf() * 0.5, randf_range(-1.0, 1.0))
		var tw := d.create_tween()
		tw.tween_property(d, "global_position", to, 0.25).set_ease(Tween.EASE_OUT)
		tw.tween_property(d, "scale", Vector3.ZERO, 0.2)
		tw.tween_callback(d.queue_free)


# --- do what I do -------------------------------------------------------------------------

## In beats from the first; the ones in HIC are hiccups. The last: everypony knows how it ends.
const LINES := [[0.0, 1.0, 1.5, 2.0], [0.0, 0.5, 1.0, 2.0, 3.0], [0.0, 1.0, 1.5, 2.0, 3.0, 3.5, 4.0]]
const HICS := [[], [2.0], [1.5, 3.5]]
const KNOCK := [0.0, 1.0, 1.5, 2.0, 3.0]
const TWO_BITS := [5.0, 6.0]
var echoing := false
var asleep := false
var e_line := 0
## call (she does it), answer (you do).
var e_state: StringName = &"call"
var e_t := 0.0
var marks: Array[Node3D] = []
## The one in the line that is due.
var e_i := 0


func _line() -> Array:
	if e_line < LINES.size():
		return LINES[e_line]
	return KNOCK if e_state == &"call" else TWO_BITS


func _is_hic(at: float) -> bool:
	return e_line < HICS.size() and at in HICS[e_line]


## (Slower than the first part: it is to be remembered as well.)
func _e_beat() -> float:
	return beat * (1.12 if e_line < LINES.size() else 1.0)


func _echo_starts() -> void:
	echoing = true
	cue.visible = false
	bub.visible = false
	gold.visible = false
	say("Now do what I do! Hic!")
	_call()


func _call() -> void:
	e_state = &"call"
	e_t = -1.6
	e_i = 0
	_hang_line()


## Up over your tub, a drop for each; small till it has been stomped.
func _hang_line() -> void:
	for m in marks:
		if is_instance_valid(m):
			m.queue_free()
	marks.clear()
	var all: Array = LINES[e_line] if e_line < LINES.size() else KNOCK + TWO_BITS
	var side := (her_tub - my_tub)
	side.y = 0.0
	side = side.normalized()
	# (Read from the left, from where you came.)
	if side.cross(Vector3.UP).dot(her_jug.global_position - her_tub) > 0.0:
		side = -side
	var most: float = all[-1]
	for at: float in all:
		var hic := _is_hic(at)
		var m := model(&"bubble" if hic else &"drop", (my_tub + her_tub) * 0.5 + side * (at / most - 0.5) * (1.1 + 0.42 * most) + Vector3(0, 3.0, 0), 1.0)
		tint(m, Color(0.45, 0.95, 0.4) if hic else JUICE, 0.3)
		m.scale = Vector3.ONE * _small(hic)
		marks.append(m)


func _small(hic: bool) -> float:
	return 0.22 if hic else 1.1


func _pop_mark(i: int, good := true) -> void:
	if i >= marks.size():
		return
	var m := marks[i]
	var hic := e_line < LINES.size() and _is_hic(LINES[e_line][i])
	var big := _small(hic) * (2.0 if good else 0.5)
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE * big * 1.3, 0.07)
	tw.tween_property(m, "scale", Vector3.ONE * big, 0.12)
	if good:
		glint(m.global_position, Color(1.0, 0.8, 1.0))


func _echo(delta: float) -> void:
	e_t += delta
	var b := _e_beat()
	var line := _line()
	_glow_t = maxf(0.0, _glow_t - delta * 4.0)
	rim.visible = _in_tub()
	rim.scale = Vector3(RIM_R + 0.25 * _glow_t, 1.0, RIM_R + 0.25 * _glow_t)
	ring.visible = not rim.visible
	if e_state == &"call":
		cue.visible = false
		if e_i < line.size() and e_t >= float(line[e_i]) * b:
			if _is_hic(line[e_i]):
				pony_act(&"startle")
				show_mood(&"dazed_goofy", 0.5)
				scene_cue(&"pinkie_squeak", -2.0, 1.3)
				_bubbles(pony.global_position + Vector3(0, 1.5, 0), 3)
			else:
				pony_act(&"hop")
				sound(&"hoof_wood", her_tub)
				_splash(her_tub)
			_pop_mark(e_i)
			e_i += 1
		var last: float = float(line[-1]) * b
		if e_line >= LINES.size() and e_i >= line.size() and not asleep and e_t > last + 0.3 * b:
			# And... two...
			asleep = true
			pony.set(&"scene_pose", &"sleep")
			show_mood(&"asleep", 20.0)
			puff(pony.global_position + Vector3(0, 1.6, 0), 0.8, Color(0.75, 0.85, 1.0, 0.9), 0.8, 1.4)
		if e_t > last + (0.9 * b if e_line < LINES.size() else 1.3 * b):
			_your_go()
		return
	# YOURS. A hoop closes on the first of it, so you know when; after that it is in your head (and over it).
	var due: float = float(line[e_i]) * b if e_i < line.size() else INF
	var first: float = float(line[0]) * b
	var hoops := e_i == 0 or eased or e_line >= LINES.size()
	var into := clampf(1.0 - (due - e_t) / (1.5 * b), 0.0, 1.0)
	var end := e_line >= LINES.size() and e_i == 1
	cue.visible = hoops and due < INF and not end and not (e_i < line.size() and _is_hic(line[e_i]))
	gold.visible = end
	for c: Node3D in [cue, gold]:
		c.scale = Vector3(lerpf(2.6, RIM_R, into), 1.0, lerpf(2.6, RIM_R, into))
	if due == INF:
		return
	if e_t > due + _slack():
		if _is_hic(line[e_i]):
			# Held your hooves still. That is the hard one.
			_pop_mark(e_i)
			sound(StringName("dig_gem_%d" % clampi(e_i + 1, 1, 9)), my_tub)
			_next_mark()
		elif not _in_tub():
			# (You are not even in it: she waits.)
			_your_go()
		else:
			_wrong(first)


func _slack() -> float:
	# (Out of your head, not off a hoop: more room than the hoops have, and never so much that two stomps run into one.)
	return minf(window * 1.6, _e_beat() * 0.24)


func _your_go() -> void:
	e_state = &"answer"
	e_i = 0
	if e_line < LINES.size():
		e_t = -1.5 * _e_beat()
		for i in marks.size():
			_pop_small(i)
		if e_line == 0:
			say("Your go!")
	else:
		e_t = (float(TWO_BITS[0]) - 1.5) * _e_beat()


func _pop_small(i: int) -> void:
	marks[i].create_tween().tween_property(marks[i], "scale", Vector3.ONE * _small(_is_hic(LINES[e_line][i])), 0.15)


func _answer() -> void:
	if e_state != &"answer":
		# (Along with her: nothing wrong with that.)
		_splash(my_tub, 2)
		return
	var line := _line()
	if e_i >= line.size():
		return
	var due := float(line[e_i]) * _e_beat()
	if e_t < due - _slack() and e_i == 0:
		return  # (Shuffling her hooves before it begins.)
	if _is_hic(line[e_i]):
		if e_t < due - _slack():
			_wrong(0.0)
			return
		_splash(my_tub, 12)
		puff(player.global_position + Vector3(0, 1.1, 0), 1.6, Color(0.72, 0.3, 0.8, 0.9), 0.2, 0.7)
		scene_cue(&"pinkie_squeak", -4.0, 0.7)
		if player.has_method("stumble"):
			player.call("stumble", 0.7)
		_wrong(0.0)
		return
	if absf(e_t - due) > _slack():
		_wrong(0.0)
		return
	_glow_t = 1.0
	_splash(my_tub)
	sound(&"scoop_pop", my_tub)
	sound(StringName("dig_gem_%d" % clampi(e_i + 1, 1, 9)), my_tub)
	got += 1
	_fill(my_jug, minf(got, sober_need + tipsy_need))
	_pop_mark(e_i if e_line < LINES.size() else KNOCK.size() + e_i)
	_next_mark()


func _next_mark() -> void:
	e_i += 1
	if e_i < _line().size():
		return
	if e_line >= LINES.size():
		for m in marks:
			if is_instance_valid(m):
				m.queue_free()
		marks.clear()
		geyser = 0.0
		_blow()
		return
	e_line += 1
	if e_line < LINES.size():
		say(["", "Ooh, fancy! Try THIS!", "Hic! ...That was part of it!"][e_line])
	else:
		say("Last one! You know this one!")
	_call()


func _wrong(_first: float) -> void:
	sound(&"ui_denied", my_tub)
	if e_i < marks.size() and e_line < LINES.size():
		_pop_mark(e_i, false)
	if e_line < LINES.size():
		if misses < 2:
			say("Nope! Listen: like THIS!")
		_call()
	else:
		_your_go()
	fail()


func _awake() -> void:
	if is_instance_valid(pony):
		pony.set(&"scene_pose", &"")


func _bot_echo(want_win: bool) -> bool:
	if e_state != &"answer" or e_i >= _line().size():
		return false
	var due := float(_line()[e_i]) * _e_beat()
	if _is_hic(_line()[e_i]):
		return not want_win and absf(e_t - due) < 0.02
	if want_win:
		return absf(e_t - due) < 0.03
	return e_i > 0 and e_t > due - _slack() * 1.8 and e_t < due - _slack() * 1.5
