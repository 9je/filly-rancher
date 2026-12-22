extends "res://char_games/char_game.gd"
## OCTAVIA: the cellist, and you are her bow. A pool of light glides to and fro on the grass before
## her, one long stroke and then the other: gallop with it and her cello sings (the music goes only as
## long as you keep up); fall out of it and the note goes sour, she winces, and that phrase starts
## over (soft fail). A note rides over the light and leans the way it will go next.
## Three phrases: slow strokes; quick ones, of no two lengths; and then she forgets there is a stage,
## and the light goes round and round her. She plays until somepony cries: one of her four
## listeners bursts into tears at the end of each phrase, and at the end they all do.
## (2026-12-22: it was E as a line crossed eight lamps, for as long as it took.)

const CELLO := preload("res://assets/models/cello.glb")
const BOW := preload("res://assets/models/cello_bow.glb")
const CrittersScript := preload("res://encounters/critters.gd")
const PIECE := preload("res://assets/audio/scenes/recital/piece.ogg")
const GOLD := Color(1.0, 0.82, 0.35)
const DARK := Color(0.42, 0.3, 0.6)
const LINE := 3.1
const ROUND := 3.2
const SEATS := 4.9
const SEAT_UP := 0.54
const LAMPS := 9
const STAFF_W := 5.6
## How long you may be out of the light before the phrase is lost.
const GRACE := 0.75
## Each stroke: where to (metres along the line; in the last phrase, degrees round her), and how
## long it takes.
const LEGATO := [[-2.8, 1.5], [2.8, 2.6], [-1.4, 2.1]]
const ALLEGRO := [[2.6, 1.6], [0.6, 0.85], [2.9, 1.0], [-2.7, 2.0], [-0.8, 0.85], [-2.6, 0.95]]
const ROUNDS := [[200.0, 3.4], [80.0, 1.9], [360.0, 4.0]]
const LEAN := 0.4

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var cello_at := Vector3.ZERO
var bow: Node3D
var light: Decal
var rider: Node3D
var lamps: Array[Node3D] = []
var staff_c := Vector3.ZERO
## The front row: {node, seat, crying, t}
var row: Array[Dictionary] = []
var piece: AudioStreamPlayer3D
var phrase_i := 0
## Seconds into this phrase; it waits at the start for you to step in.
var bar_t := 0.0
var playing := false
var out_t := 0.0
var rest := 0.0
var good := 0
var pool := 1.35
var tempo := 1.0
var _sweet := 0.0
var _demo_i := -1
var _done_t := -1.0
var _left := 180.0
var _right := 180.0
var _dipped := false


func _init() -> void:
	replayable = true


func begin() -> void:
	timeout = 45.0
	show_seconds = 7.6
	pool = by_tier(1.4, 1.2, 1.05)
	tempo = by_tier(0.92, 1.0, 1.1)


func arena_size() -> float:
	return 6.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	_weeping(delta)
	super(delta, dist)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(arena_size())
	if flat(home, pony.global_position) > 0.5:
		pony_to(home, 6.0)
	var to_p := (player.global_position - home) * Vector3(1, 0, 1)
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	# The way with the most open grass before her.
	var most := -1
	var first := dir
	for turn: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.3, -1.3, 2.0, -2.0, PI]:
		var d := first.rotated(Vector3.UP, turn)
		var n := 0
		for x: float in [-3.0, -1.5, 0.0, 1.5, 3.0]:
			for out: float in [LINE, LINE + 2.5]:
				n += 1 if is_open(home + d * out + d.cross(Vector3.UP) * x, 0.7) else 0
		if n > most:
			most = n
			dir = d
		if n == 10:
			break
	right = Vector3(-dir.z, 0, dir.x)
	# How far round her there is grass to gallop on, each way.
	_left = _way_round(-1.0)
	_right = _way_round(1.0)
	pony_face(home + dir)
	cello_at = on_ground(home + right * 1.1 + dir * 0.35)
	var body := (CELLO.instantiate() as Node3D)
	add_child(body)
	body.global_position = cello_at
	body.look_at(cello_at - dir, Vector3.UP)
	body.scale = Vector3.ONE * 1.6
	ToonStyler.style(body, &"prop", {})
	bow = (BOW.instantiate() as Node3D)
	add_child(bow)
	bow.global_position = _bow_at(0.0)
	bow.look_at(bow.global_position + dir, Vector3.UP)
	bow.scale = Vector3.ONE * 1.4
	ToonStyler.style(bow, &"prop", {})
	# Her score, over her: a note lights for every bit of it you play.
	staff_c = on_ground(home - dir * 0.9) + Vector3(0, 3.0, 0)
	model(&"staff", staff_c, 1.0, dir)
	for i in LAMPS:
		var lp := model(&"note", _lamp_at(i), 1.0, dir)
		tint(lp, DARK)
		lamps.append(lp)
	light = ground_cue(_spot(0, 0.0), GOLD, pool, 2.2)
	rider = model(&"note", _spot(0, 0.0) + Vector3(0, 1.7, 0), 1.1, dir)
	tint(rider, GOLD, 0.6)
	# Four listeners, by invitation: at her two sides, where you see them go one by one.
	var seats: Array[float] = []
	for deg: float in [-66.0, 66.0, -90.0, 90.0, 114.0, -114.0, 42.0, -42.0]:
		if seats.size() < 4 and is_open(home + dir.rotated(Vector3.UP, deg_to_rad(deg)) * SEATS, 0.5):
			seats.append(deg)
	while seats.size() < 4:
		seats.append([-66.0, 66.0, -90.0, 90.0][seats.size()])
	for i in 4:
		var out := dir.rotated(Vector3.UP, deg_to_rad(seats[i]))
		var at := on_ground(home + out * SEATS)
		model(&"recital_chair", at, 1.0, -out.lerp(-dir, 0.35))
		var c: Node3D = CrittersScript.bunny() if i % 2 == 0 else CrittersScript.chicken([Color(0.97, 0.95, 0.9), Color(0.93, 0.68, 0.3)][i / 2])
		add_child(c)
		c.scale = Vector3.ONE * 1.25
		c.global_position = at + Vector3(0, SEAT_UP, 0)
		c.look_at(c.global_position - out.lerp(-dir, 0.35), Vector3.UP)
		row.append({"node": c, "seat": c.global_position, "way": out, "crying": false, "t": 0.0})
	piece = AudioStreamPlayer3D.new()
	piece.stream = PIECE
	piece.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	piece.unit_size = 14.0
	piece.volume_db = -40.0
	add_child(piece)
	piece.global_position = cello_at + Vector3(0, 1, 0)


func _lamp_at(i: int) -> Vector3:
	return staff_c + right * -((float(i) + 0.5) / LAMPS - 0.45) * STAFF_W + Vector3(0, [-0.3, 0.0, 0.15, 0.0, 0.3, 0.15, 0.3, 0.0, -0.15][i], 0) + dir * 0.06


func _way_round(sgn: float) -> float:
	for k in range(1, 25):
		if not is_open(_round_at(sgn * k * 15.0), 0.6):
			return maxf(0.0, (k - 1) * 15.0)
	return 360.0


func _round_at(deg: float) -> Vector3:
	return home + dir.rotated(Vector3.UP, deg_to_rad(deg)) * ROUND


# --- the light ----------------------------------------------------------------------------

func _strokes(p: int) -> Array:
	if p == 0:
		return LEGATO
	if p == 1:
		return ALLEGRO
	if _right >= 360.0:
		return ROUNDS
	# (Something stands in the way round: as far as there is grass, and back the other way.)
	return [[minf(_right, 200.0), 3.4 * minf(_right, 200.0) / 200.0 + 0.4], [-minf(_left, 200.0), 4.6 * (minf(_right, 200.0) + minf(_left, 200.0)) / 360.0 + 0.4], [0.0, 2.6]]


func _length(p: int) -> float:
	var s := 0.0
	for k: Array in _strokes(p):
		s += float(k[1])
	return s


## Where the light is, `bt` seconds into phrase `p`.
func _spot(p: int, bt: float) -> Vector3:
	var from := 0.0
	var at := 0.0
	for k: Array in _strokes(p):
		var secs := float(k[1])
		if bt < secs:
			# Off gently, gently to a stop, an even pull between.
			var x := clampf(bt / secs, 0.0, 1.0)
			at = lerpf(from, float(k[0]), lerpf(x, smoothstep(0.0, 1.0, x), 0.6))
			return on_ground(_round_at(at) if p >= 2 else home + dir * LINE + right * at)
		bt -= secs
		from = float(k[0])
	return on_ground(_round_at(from) if p >= 2 else home + dir * LINE + right * from)


## The bow goes with it: the way you gallop is the way she draws.
func _bow_at(x: float) -> Vector3:
	return cello_at + Vector3(0, 0.78, 0) + dir * 0.25 + right * x


func _show_light(p: int, bt: float) -> void:
	var at := _spot(p, bt)
	light.global_position = at
	var ahead := _spot(p, bt + LEAN)
	var lean := (ahead - at) * Vector3(1, 0, 1)
	rider.global_position = at + lean * 0.7 + Vector3(0, 2.75 + 0.12 * sin(t * 5.0), 0)
	rider.rotation.z = lerpf(rider.rotation.z, clampf(lean.dot(right), -1.0, 1.0) * 0.6, 0.2)
	bow.global_position = _bow_at(clampf((at - home).dot(right) / 3.0, -1.0, 1.0) * 0.34)


## Her cello, as well as you are keeping up: 1 sings, 0 is silent.
func _voice(want: float, delta: float) -> void:
	_sweet = move_toward(_sweet, want, delta * (4.0 if want > _sweet else 2.6))
	if not piece.is_inside_tree():
		return
	if want > 0.0 and not piece.playing:
		piece.play()
	piece.stream_paused = _sweet <= 0.01
	piece.volume_db = linear_to_db(maxf(_sweet, 0.01)) - 1.0
	piece.pitch_scale = lerpf(0.8, 1.0, _sweet)


# --- the show -----------------------------------------------------------------------------

func demo(delta: float, st: float) -> void:
	# The gold hen knows this one: she runs in the light, and it undoes her.
	var c: Node3D = row[3]["node"]
	if _demo_i < 0:
		_demo_i = 0
		_dip(true)
		say("I play until somepony cries.")
	var bt := maxf(0.0, st - 1.1)
	if bt < _length(0) and st < 7.2:
		_show_light(0, bt)
		_voice(1.0 if bt > 0.0 else 0.0, delta)
		var to := on_ground(_spot(0, bt))
		if _demo_i == 0:
			var was := c.global_position
			c.global_position = c.global_position.lerp(to + Vector3(0, absf(sin(st * 11.0)) * 0.16, 0), 1.0 - exp(-7.0 * delta))
			var go := (c.global_position - was) * Vector3(1, 0, 1)
			if go.length() > 0.004:
				c.look_at(c.global_position + go, Vector3.UP)
	if _demo_i == 0 and st > 5.6:
		_demo_i = 1
		_sob(3)


func demo_focus() -> Vector3:
	return home + dir * 2.0 + Vector3(0, 1.3, 0)


func demo_reset() -> void:
	_demo_i = -1


func start_play() -> void:
	var c: Node3D = row[3]["node"]
	var tw := c.create_tween()
	tw.tween_property(c, "global_position", (row[3]["seat"] as Vector3), 0.6)
	c.look_at(c.global_position - (row[3]["way"] as Vector3), Vector3.UP)
	bar_t = 0.0
	playing = false
	pony_face(home + dir)


# --- play ---------------------------------------------------------------------------------

func step(delta: float, _dist: float) -> void:
	if _done_t >= 0.0:
		_done_t += delta
		_voice(1.0, delta)
		if _done_t > 1.3:
			win()
		return
	if rest > 0.0:
		rest -= delta
		_voice(0.0, delta)
		if rest <= 0.0:
			light.visible = true
			rider.visible = true
		return
	var inside := flat(player.global_position, light.global_position) <= pool
	if not playing:
		# It waits for you, breathing.
		_show_light(phrase_i, 0.0)
		light.scale = Vector3.ONE * (1.0 + 0.14 * sin(t * 4.0))
		_voice(0.0, delta)
		if inside:
			playing = true
			light.scale = Vector3.ONE
			sound(&"sparkle", light.global_position)
		return
	bar_t += delta * tempo
	_show_light(phrase_i, bar_t)
	out_t = 0.0 if inside else out_t + delta
	_voice(1.0 if inside else 0.0, delta)
	light.emission_energy = 2.6 if inside else 0.9
	# Lost in it, eyes shut, as long as you do not spoil it.
	if inside:
		show_mood(&"asleep", 0.3)
	_sway(sin(bar_t * 2.6) * 0.075 if inside else 0.0)
	var done_n := phrase_i * 3 + clampi(int(3.0 * bar_t / _length(phrase_i)), 0, 3)
	if done_n > good:
		_light_lamp(good)
		good = done_n
	if out_t > GRACE:
		_sour()
	elif bar_t >= _length(phrase_i):
		_phrase_over()


func _sway(a: float) -> void:
	var v := pony.get(&"visuals") as Node3D
	if v != null:
		v.rotation.z = lerpf(v.rotation.z, a, 0.15)


func _light_lamp(i: int) -> void:
	tint(lamps[i], GOLD, 0.8)
	burst(lamps[i].global_position, GOLD, 5, 0.0)
	pony_act(&"nod")


func _sour() -> void:
	_sway(0.0)
	scene_cue(&"pinkie_squeak", -8.0, 0.55)
	pony_act(&"shake")
	puff(light.global_position + Vector3(0, 0.5, 0), 1.0, Color(0.6, 0.5, 0.75, 0.7))
	fail()


func reset_round() -> void:
	playing = false
	out_t = 0.0
	bar_t = 0.0
	for i in range(phrase_i * 3, good):
		tint(lamps[i], DARK)
	good = phrase_i * 3


func _phrase_over() -> void:
	_sob(phrase_i)
	phrase_i += 1
	playing = false
	bar_t = 0.0
	out_t = 0.0
	if phrase_i < 3:
		rest = 0.9
		light.visible = false
		rider.visible = false
		return
	# And that is all of them.
	_done_t = 0.0
	light.visible = false
	rider.visible = false
	for i in row.size():
		_sob(i)
	if player.has_method("play_once"):
		player.call("play_once", &"sad")
	# (There are four in the audience. It sounds like more.)
	scene_cue(&"applause", -8.0)
	say("Oh, well played!")


func make_easier() -> void:
	pool *= 1.3
	tempo *= 0.8
	light.size = light.size * Vector3(1.3, 1.0, 1.3)


# --- the front row ------------------------------------------------------------------------

func _sob(i: int) -> void:
	row[i]["crying"] = true
	row[i]["t"] = 0.0
	scene_cue(&"pinkie_squeak", -9.0, 0.8 + 0.12 * i)


## Two fountains apiece, and the shoulders going.
func _weeping(delta: float) -> void:
	for r in row:
		if not bool(r["crying"]):
			continue
		r["t"] = float(r["t"]) + delta
		var c: Node3D = r["node"]
		var tt := float(r["t"])
		c.rotation.z = 0.1 * sin(tt * 19.0)
		if int(tt / 0.13) == int((tt - delta) / 0.13):
			continue
		var look: Vector3 = -(r["way"] as Vector3)
		var side := look.cross(Vector3.UP)
		var eye := c.global_position + Vector3(0, 0.55, 0) + look * 0.12
		for sgn: float in [-1.0, 1.0]:
			var d := model(&"drop", eye + side * 0.1 * sgn, 0.75)
			tint(d, Color(0.45, 0.8, 1.0), 0.3)
			var out := side * sgn * randf_range(0.45, 0.75) + look * randf_range(0.0, 0.3)
			var tw := d.create_tween()
			tw.tween_property(d, "global_position", eye + out * 0.6 + Vector3(0, 0.42, 0), 0.2).set_ease(Tween.EASE_OUT)
			tw.tween_property(d, "global_position", on_ground(eye + out * 1.3), 0.32).set_ease(Tween.EASE_IN)
			tw.tween_callback(d.queue_free)


## The meadow's own music makes way for hers.
func _dip(on: bool) -> void:
	if on == _dipped:
		return
	_dipped = on
	var ranch := get_node_or_null(^"/root/Ranch")
	if ranch != null and ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


func _exit_tree() -> void:
	super()
	_dip(false)
	var v := pony.get(&"visuals") as Node3D if is_instance_valid(pony) else null
	if v != null:
		v.rotation.z = 0.0


func outro_step(delta: float) -> void:
	_weeping(delta)
	super(delta)


func hint_point() -> Vector3:
	return light.global_position if phase == &"play" and not playing and rest <= 0.0 and _done_t < 0.0 else Vector3.INF


func bot(want_win: bool) -> Dictionary:
	if not _built or phase != &"play" or _done_t >= 0.0:
		return {"to": Vector3.INF}
	var eyes := home + Vector3(0, 1.0, 0)
	if not want_win and playing:
		return {"to": home + dir * 4.4 - right * 3.0, "eyes": eyes}
	return {"to": _spot(phrase_i, bar_t + 0.12 if playing else 0.0), "eyes": eyes}
