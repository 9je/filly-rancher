extends "res://char_games/char_game.gd"
## OCTAVIA: the cellist. Her score floats over her cello: eight note lamps on a staff, spaced
## by her rhythm, and a glowing bow-line sweeps across them. She plays it once (each lamp
## flashes and sings as the line crosses it). Then the line loops for you: press E as it
## crosses a lamp and that note lights gold for good. A press on no note is a soft fail: the
## lamps go dark and the phrase starts over. All eight gold wins.

const CELLO := preload("res://assets/models/cello.glb")
const BOW := preload("res://assets/models/cello_bow.glb")

## Note times in one bar (seconds at the normal tempo); an uneven, cello-ish rhythm.
const TIMES := [0.3, 0.8, 1.05, 1.3, 2.3, 2.8, 3.05, 3.3]
const PITCH := [130.8, 164.8, 196.0, 164.8, 174.6, 220.0, 261.6, 196.0]
const BAR := 3.9
const STAFF_W := 6.0

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var staff_c := Vector3.ZERO
var spot := Vector3.ZERO
var lamps: Array[MeshInstance3D] = []
var lit: Array[bool] = []
var head: MeshInstance3D
var bow: Node3D
var cello_at := Vector3.ZERO
var tempo := 1.0
var window := 0.15
var bar_t := 0.0
var prev_bar_t := 0.0
var player_3d: AudioStreamPlayer3D
var tones: Array[AudioStreamWAV] = []
var flash: Array[float] = []


func begin() -> void:
	timeout = 30.0
	show_seconds = BAR + 0.4


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	var o := arena(5.0)
	if flat(o, pony.global_position) > 0.5:
		pony_to(o, 6.0)
	var to_p := player.global_position - o
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	pony_face(o + dir)
	# Her cello, upright at her side: body, neck, scroll, the bow across it.
	cello_at = open_spot(o + right * 1.1 + dir * 0.3, 0.5, 2.0)
	# (Modelled, tools/blender_props/build_critters.py: playtest 2026-12-20 G11.) Big, for a
	# game piece read from the yard; its front toward you.
	var body := (CELLO.instantiate() as Node3D)
	add_child(body)
	body.global_position = cello_at
	body.look_at(cello_at - dir, Vector3.UP)
	body.scale = Vector3.ONE * 1.6
	ToonStyler.style(body, &"prop", {})
	bow = (BOW.instantiate() as Node3D)
	add_child(bow)
	bow.global_position = cello_at + Vector3(0, 0.75, 0) + dir * 0.25
	bow.look_at(bow.global_position + dir, Vector3.UP)
	bow.scale = Vector3.ONE * 1.4
	ToonStyler.style(bow, &"prop", {})
	# The score: a dark staff with eight note lamps on it, high behind her.
	staff_c = on_ground(o - dir * 0.8) + Vector3(0, 2.7, 0)
	for k in 3:
		var line := prop(&"box", Vector3(STAFF_W + 0.6, 0.03, 0.03), Color(0.12, 0.1, 0.12),
			staff_c + Vector3(0, -0.3 + k * 0.3, 0))
		line.look_at(line.global_position + dir, Vector3.UP)
	for i in TIMES.size():
		var lp := prop(&"sphere", Vector3(0.36, 0.36, 0.36), Color(0.3, 0.2, 0.4), _note_pos(i), 0.3)
		lamps.append(lp)
		lit.append(false)
		flash.append(0.0)
		tones.append(_tone(float(PITCH[i])))
	head = prop(&"box", Vector3(0.08, 1.4, 0.08), Color(1.0, 0.95, 0.8), staff_c, 2.5)
	spot = open_spot(o + dir * 3.2, 1.0, 3.0)
	player_3d = AudioStreamPlayer3D.new()
	add_child(player_3d)
	player_3d.global_position = cello_at + Vector3(0, 1, 0)
	_paint()


func _note_pos(i: int) -> Vector3:
	var x := (float(TIMES[i]) / BAR - 0.5) * STAFF_W
	var y: float = (float(PITCH[i]) - 130.8) / (261.6 - 130.8) * 0.6 - 0.3
	return staff_c + right * -x + Vector3(0, y, 0)


func _head_pos(bt: float) -> Vector3:
	return staff_c + right * -((bt / BAR - 0.5) * STAFF_W)


## A soft cello-ish tone (fundamental plus two overtones, bowed swell and fade).
func _tone(hz: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.45)
	var data := PackedByteArray()
	data.resize(n * 2)
	for s in n:
		var tt := float(s) / rate
		var env := minf(tt / 0.05, 1.0) * exp(-tt * 4.0)
		var w := sin(TAU * hz * tt) + 0.5 * sin(TAU * hz * 2.0 * tt) + 0.25 * sin(TAU * hz * 3.0 * tt)
		data.encode_s16(s * 2, int(clampf(w * env * 0.35, -1.0, 1.0) * 32000))
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = rate
	st.data = data
	return st


func _sing(i: int) -> void:
	flash[i] = 0.35
	if player_3d != null and player_3d.is_inside_tree():
		player_3d.stream = tones[i]
		player_3d.play()


func _paint() -> void:
	for i in lamps.size():
		var m := lamps[i].material_override as StandardMaterial3D
		var on := lit[i] or flash[i] > 0.0
		m.albedo_color = Color(1.0, 0.82, 0.25) if on else Color(0.3, 0.2, 0.4)
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 2.5 if on else 0.3
		lamps[i].scale = Vector3.ONE * (1.35 if flash[i] > 0.0 else 1.0)


## The bow-line sweeps; `auto` plays every note itself (her demonstration).
func _sweep(delta: float, auto: bool) -> void:
	prev_bar_t = bar_t
	bar_t += delta * tempo
	if bar_t >= BAR:
		bar_t -= BAR
		prev_bar_t = -0.001
	head.global_position = _head_pos(bar_t)
	bow.global_position = cello_at + Vector3(0, 0.75, 0) + dir * 0.25 + right * sin(bar_t * 5.0) * 0.25
	for i in TIMES.size():
		var nt := float(TIMES[i])
		if auto and prev_bar_t < nt and bar_t >= nt:
			_sing(i)
		flash[i] = maxf(flash[i] - delta, 0.0)
	_paint()


func demo(delta: float, st: float) -> void:
	if st < 0.3:
		pony_act(&"nod")
	_sweep(delta, true)


func start_play() -> void:
	marker(spot, Color(1.0, 0.82, 0.25))
	bar_t = 0.0


func step(delta: float, _dist: float) -> void:
	_sweep(delta, false)


func can_act() -> bool:
	return flat(player.global_position, spot) < 2.5


func _nearest(bt: float) -> int:
	var best := -1
	var bd := 99.0
	for i in TIMES.size():
		var d := absf(float(TIMES[i]) - bt)
		d = minf(d, BAR - d)
		if d < bd:
			bd = d
			best = i
	return best if bd <= window * tempo else -1


func act() -> void:
	var i := _nearest(bar_t)
	if i < 0:
		fail()
		return
	_sing(i)
	lit[i] = true
	_paint()
	if not lit.has(false):
		win()


func reset_round() -> void:
	for i in lit.size():
		lit[i] = false
	pony_act(&"shake")
	_paint()


func make_easier() -> void:
	tempo = 0.75
	window = 0.24


func bot(want_win: bool) -> Dictionary:
	if spot == Vector3.ZERO or flat(player.global_position, spot) > 1.0:
		return {"to": spot if spot != Vector3.ZERO else Vector3.INF}
	if want_win:
		var i := -1
		for k in TIMES.size():
			if not lit[k] and absf(float(TIMES[k]) - bar_t) < 0.04:
				i = k
		return {"to": spot, "act": i >= 0}
	# Wrong: press between notes, long rests only.
	return {"to": spot, "act": bar_t > 1.6 and bar_t < 2.0}
