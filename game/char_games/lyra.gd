extends "res://char_games/char_game.gd"
## LYRA: her lyre. Four reeds stand in a row, each with a colored cattail and its own note.
## She plucks a note: a bubble in that note's color floats up from her lyre, it sounds, and
## the matching reed ripples in that color (so it reads with the sound off). She shows it:
## plucks, trots to the matching reed, and it hums back. Then you: walk to the reed that
## matches her note and press E; it hums.
## HER TUNE, PLAYED BACK (playtest 2026-12-21 N34, "Lyra too easy": it was one note at a time,
## with the answer lit). She plays a short phrase, the reeds rippling in turn; you play it back
## in order from memory. Each phrase you get adds a note. Wrong = a sour buzz and she plays the
## phrase again (soft fail). Three phrases = win.

const COLORS := [Color(1.0, 0.35, 0.35), Color(1.0, 0.85, 0.25), Color(0.3, 0.9, 0.8), Color(0.7, 0.45, 1.0)]
const PITCH := [392.0, 440.0, 523.3, 659.3]
const ORDER := [2, 0, 3, 1]
const PHRASES := 3
## Seconds between two notes of a phrase.
const BEAT := 0.62

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var lyre_at := Vector3.ZERO
var reeds: Array[Vector3] = []
var tops: Array[MeshInstance3D] = []
var tones: Array[AudioStreamWAV] = []
var players: Array[AudioStreamPlayer3D] = []
var lyre_audio: AudioStreamPlayer3D
var round_i := 1
var want := 2
var replay_t := 0.0
## How long you may stand about before she plays the phrase again for you.
var replay_every := 9.0
var phrase: Array[int] = []
## Notes of the phrase you have played back, and the next one she is still to play (-1: done).
var got := 0
var playing := -1
var beat_t := 0.0
var sway: Array[float] = [0.0, 0.0, 0.0, 0.0]
var demo_stage := 0
var cool := 0.0


func begin() -> void:
	timeout = 30.0
	show_seconds = 5.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(7.0)
	var o := home
	if flat(o, pony.global_position) > 0.5:
		pony_to(o, 6.0)
	var to_p := player.global_position - home
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	pony_face(home + dir)
	# Her lyre: a golden U on a little stand beside her.
	lyre_at = open_spot(home + right * 1.0 + dir * 0.4, 0.5, 2.0)
	var gold := Color(1.0, 0.8, 0.3)
	prop(&"cylinder", Vector3(0.08, 0.7, 0.08), Color(0.5, 0.35, 0.2), lyre_at + Vector3(0, 0.35, 0))
	for sgn in [-1.0, 1.0]:
		var arm := prop(&"cylinder", Vector3(0.07, 0.7, 0.07), gold, lyre_at + Vector3(0, 1.05, 0) + right * (0.22 * sgn), 0.6)
		arm.rotate_object_local(Vector3(0, 0, 1), -0.25 * sgn)
	var bar := prop(&"box", Vector3(0.6, 0.06, 0.06), gold, lyre_at + Vector3(0, 1.42, 0), 0.6)
	bar.look_at(bar.global_position + dir, Vector3.UP)
	var base := prop(&"box", Vector3(0.5, 0.08, 0.1), gold, lyre_at + Vector3(0, 0.72, 0), 0.6)
	base.look_at(base.global_position + dir, Vector3.UP)
	for k in 3:
		prop(&"box", Vector3(0.015, 0.65, 0.015), Color(1, 1, 1), lyre_at + Vector3(0, 1.06, 0) + right * (-0.1 + 0.1 * k))
	lyre_audio = AudioStreamPlayer3D.new()
	add_child(lyre_audio)
	lyre_audio.global_position = lyre_at + Vector3(0, 1, 0)
	# The reeds, in a row toward the player.
	for i in 4:
		var at := open_spot(home + dir * 4.5 + right * (-3.9 + 2.6 * i), 0.9, 6.0, reeds, 2.2)
		reeds.append(at)
		prop(&"cylinder", Vector3(0.07, 1.6, 0.07), Color(0.3, 0.6, 0.25), at + Vector3(0, 0.8, 0))
		var top := prop(&"cylinder", Vector3(0.24, 0.5, 0.24), COLORS[i], at + Vector3(0, 1.7, 0), 1.2)
		tops.append(top)
		ground_paint(at, Color(0.3, 0.45, 0.25, 0.7), 0.55)
		tones.append(_tone(float(PITCH[i])))
		var ap := AudioStreamPlayer3D.new()
		add_child(ap)
		ap.global_position = at + Vector3(0, 1.5, 0)
		players.append(ap)


## A plucked string: bright attack, quick decay.
func _tone(hz: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.8)
	var data := PackedByteArray()
	data.resize(n * 2)
	for s in n:
		var tt := float(s) / rate
		var env := minf(tt / 0.005, 1.0) * exp(-tt * 5.0)
		var w := sin(TAU * hz * tt) + 0.3 * sin(TAU * hz * 2.0 * tt) + 0.12 * sin(TAU * hz * 3.0 * tt)
		data.encode_s16(s * 2, int(clampf(w * env * 0.4, -1.0, 1.0) * 32000))
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = rate
	st.data = data
	return st


func _play(ap: AudioStreamPlayer3D, i: int) -> void:
	if ap != null and ap.is_inside_tree():
		ap.stream = tones[i]
		ap.play()


## Her note: a bubble of its color rises from the lyre, and the matching reed ripples.
func _pluck(i: int) -> void:
	_play(lyre_audio, i)
	var b := prop(&"sphere", Vector3(0.3, 0.3, 0.3), COLORS[i], lyre_at + Vector3(0, 1.5, 0), 2.0)
	var tw := b.create_tween()
	tw.tween_property(b, "global_position", b.global_position + Vector3(0, 1.4, 0), 1.2)
	tw.parallel().tween_property(b, "scale", Vector3(1.6, 1.6, 1.6), 1.2)
	tw.tween_callback(b.queue_free)
	_ripple(i)


func _ripple(i: int) -> void:
	sway[i] = 1.0
	for k in 2:
		var r := marker(reeds[i], COLORS[i])
		r.scale = Vector3(0.3, 1, 0.3)
		var tw := r.create_tween()
		tw.tween_interval(0.3 * k)
		tw.tween_property(r, "scale", Vector3(1.6, 1, 1.6), 0.9)
		tw.tween_callback(r.queue_free)


func _sway(delta: float) -> void:
	for i in 4:
		sway[i] = maxf(sway[i] - delta * 0.8, 0.0)
		tops[i].global_position = reeds[i] + Vector3(0, 1.7, 0) + right * sin(t * 14.0) * 0.18 * sway[i]
		tops[i].scale = Vector3.ONE * (1.0 + 0.35 * sway[i])


func demo(delta: float, st: float) -> void:
	_sway(delta)
	var first: int = ORDER[0]
	if demo_stage == 0 and st > 0.3:
		demo_stage = 1
		pony_act(&"nod")
		_pluck(first)
	elif demo_stage == 1 and st > 1.3:
		demo_stage = 2
		pony_to(reeds[first] - dir * 0.9, 4.0)
	elif demo_stage == 2 and st > 3.0:
		demo_stage = 3
		_play(players[first], first)
		_ripple(first)
		pony_act(&"hop")
	elif demo_stage == 3 and st > 3.8:
		demo_stage = 4
		pony_to(home, 4.5)


func start_play() -> void:
	round_i = 1
	_new_phrase()


## 2, 3, 4 notes on the first day; 3, 4, 5 later on. Never the same note twice running.
func _new_phrase() -> void:
	var n: int = round_i + int(by_tier(1, 1, 2))
	phrase.clear()
	while phrase.size() < n:
		var i := randi() % 4
		if phrase.is_empty() or phrase[-1] != i:
			phrase.append(i)
	_play_phrase(0.8)


func _play_phrase(wait: float) -> void:
	got = 0
	want = phrase[0]
	playing = 0
	beat_t = wait
	pony_face(lyre_at)


func step(delta: float, _dist: float) -> void:
	_sway(delta)
	cool = maxf(cool - delta, 0.0)
	if playing >= 0:
		beat_t -= delta
		if beat_t <= 0.0:
			_pluck(phrase[playing])
			playing += 1
			beat_t = BEAT * (1.5 if eased else 1.0)
			if playing >= phrase.size():
				playing = -1
				replay_t = replay_every
				pony_face(player.global_position)
		return
	replay_t -= delta
	if replay_t <= 0.0:
		_play_phrase(0.2)


## The NEAREST reed in reach (N43: it was the first one in reach, so where trees had crowded two
## together the one you stood at could be answered for by its neighbour, wrong every time).
func _reed_near() -> int:
	var best := -1
	var bd := 1.4
	for i in 4:
		var d := flat(player.global_position, reeds[i])
		if d < bd:
			bd = d
			best = i
	return best


func can_act() -> bool:
	return playing < 0 and not phrase.is_empty() and cool <= 0.0 and _reed_near() >= 0


func act() -> void:
	var i := _reed_near()
	cool = 0.6
	_play(players[i], i)
	_ripple(i)
	if i != want:
		fail()
		return
	replay_t = replay_every
	got += 1
	if got < phrase.size():
		want = phrase[got]
		return
	sound(&"sparkle", reeds[i])
	pony_act(&"hop")
	round_i += 1
	if round_i > PHRASES:
		win()
		return
	_new_phrase()


func reset_round() -> void:
	sound(&"ui_denied")
	pony_act(&"shake")
	_play_phrase(1.2)


## Slower, and shown again sooner.
func make_easier() -> void:
	replay_every = 6.0


func bot(want_win: bool) -> Dictionary:
	if reeds.is_empty() or phrase.is_empty():
		return {}
	var i := want if want_win else (want + 1) % 4
	var at: Vector3 = reeds[i] + dir * 0.6
	return {"to": at, "act": flat(player.global_position, reeds[i]) < 1.2 and cool <= 0.0 and int(t * 2.0) % 2 == 0}
