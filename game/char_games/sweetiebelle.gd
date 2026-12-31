extends "res://char_games/char_game.gd"
## SWEETIE BELLE: singing. Three colored pads in front of her with a big note of the same color over
## each. She sings two notes, each lighting its pad: walk them in her order. Then three. Then the
## chorus, and now it is a dance: a note lights, be on it before the beat is out, and the next, and
## the next, quicker as it goes. Three late and she takes the chorus from the top (soft fail), as she
## sings it again when you tread on a wrong one. The last note, and all three burst.
## HER SONG HANGS OVER HER HEAD, note by note as she sings it, in its order (owner 2026-12-26: "idk what's happening ...
## not clear what's happening"): the first one stays there while you walk it, each gone as you have it; the second she only
## sings. She opens her mouth for it. In the chorus the notes that are not called are small.
## (2026-12-22: it was the three notes and no more, and the pads were flat rings nobody saw.)

const LookHere := preload("res://world/look_here.gd")
const CrittersScript := preload("res://encounters/critters.gd")
## As wide as the pad ever glows (1.1 left its bright edge counting for nothing).
const PAD_R := 1.5
const PITCH := [0.8, 1.0, 1.26]
const COLORS := [Color(1.0, 0.8, 0.2), Color(0.35, 0.65, 1.0), Color(1.0, 0.4, 0.7)]
const NOTE_UP := 1.5
const NOTE_SIZE := 1.1
const CHORUS := 10

var pads: Array = []
var notes: Array[Node3D] = []
var birds: Array[Node3D] = []
var tune: Array = []
var next := 0
var inside := -1
var replay_t := -1.0
var pad_r := PAD_R
## 0 two notes, 1 three notes, 2 the chorus
var stage := 0
var got := 0
var late := 0
var beat_t := 0.0
var beat_len := 1.7
var on_pad := -1
var _rest := 0.0
var _set := false
var _swell: Array[float] = [0.0, 0.0, 0.0]
var _sung := -1
var _over := -1.0
var _over_wrong := 0.0
var _you := Vector3.ZERO
## Her song in the air over her.
var _row: Array[Node3D] = []
const ROW_UP := 2.15
const ROW_GAP := 0.62


func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true


func arena_size() -> float:
	return 5.0


## (All three pads, while you stand on one.)
func stands_back() -> float:
	return 5.5


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	for k in 3:
		_swell[k] = move_toward(_swell[k], 0.0, delta * 1.6)
		var n := notes[k]
		n.position.y = (pads[k] as Node3D).global_position.y + NOTE_UP + 0.1 * sin(t * 2.4 + k * 2.0) + 0.35 * _swell[k]
		var called := stage < 2 or on_pad < 0 or on_pad == k
		n.scale = n.scale.lerp(Vector3.ONE * NOTE_SIZE * (1.0 + 0.7 * _swell[k]) * (1.0 if called else 0.45), 1.0 - exp(-14.0 * delta))
		n.rotation.z = 0.25 * _swell[k] * sin(t * 16.0)
	_hang_song(delta)
	super(delta, dist)


## The notes sung so far, side by side over her, square to your lens; the next one to walk is the big one.
func _hang_song(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if _row.is_empty() or cam == null or pony == null:
		return
	var across := cam.global_basis.x
	var mid := pony.global_position + Vector3(0, ROW_UP, 0)
	for i in _row.size():
		var n := _row[i]
		if not is_instance_valid(n):
			continue
		n.global_position = mid + across * (float(i) - (tune.size() - 1) * 0.5) * ROW_GAP + Vector3(0, 0.05 * sin(t * 3.0 + i), 0)
		n.look_at(n.global_position + (n.global_position - cam.global_position) * Vector3(1, 0, 1), Vector3.UP)
		var mine := phase == &"play" and replay_t < 0.0 and i == next
		var big := 0.0 if phase == &"play" and replay_t < 0.0 and i < next else (0.75 + 0.1 * sin(t * 7.0) if mine else 0.55)
		var now := n.get_meta(&"k", 0.0) as float
		now = lerpf(now, big, 1.0 - exp(-10.0 * delta))
		n.set_meta(&"k", now)
		n.scale = Vector3.ONE * maxf(now, 0.01)


func _clear_song() -> void:
	for n in _row:
		if is_instance_valid(n):
			puff(n.global_position, 0.4, Color(1, 1, 1, 0.5))
			n.queue_free()
	_row.clear()


func _setup() -> void:
	timeout = 40.0
	beat_len = by_tier(2.1, 1.9, 1.7)
	var c := arena(arena_size())
	pony_to(c, 3.0)
	var to := player.global_position - c
	to.y = 0.0
	to = to.normalized() if to.length_squared() > 0.01 else Vector3.BACK
	var taken: Array[Vector3] = []
	for k in 3:
		var d := to.rotated(Vector3.UP, (float(k) - 1.0) * 0.85)
		var at := open_spot(c + d * 3.1, 1.0, 3.0, taken, 2.5)
		taken.append(at)
		pads.append(ground_cue(at, COLORS[k], 1.15, 0.6))
		var n := model(&"note", at + Vector3(0, NOTE_UP, 0), NOTE_SIZE, to)
		tint(n, COLORS[k], 0.35)
		notes.append(n)
	for k in 2:
		var b := CrittersScript.bird(COLORS[k])
		add_child(b)
		b.scale = Vector3.ONE * 1.6
		b.global_position = on_ground(c + to.rotated(Vector3.UP, 1.9 if k == 0 else -1.9) * 1.8)
		b.look_at(b.global_position + to, Vector3.UP)
		birds.append(b)
	_new_tune()
	show_seconds = 1.6 + 0.8 * tune.size()


func _new_tune() -> void:
	tune = [0, 1, 2]
	tune.shuffle()
	tune.resize(2 + stage)
	next = 0


func _lit(k: int, on: bool) -> void:
	(pads[k] as Decal).emission_energy = 3.4 if on else 0.6
	(pads[k] as Node3D).scale = Vector3(1.2, 1.0, 1.2) if on else Vector3.ONE


func _note(k: int) -> void:
	_lit(k, true)
	magic(0.6, [notes[k]] if k < notes.size() else [])
	_swell[k] = 1.0
	if SceneSound.has(&"okay_sparkle"):
		SceneSound.play(self, &"okay_sparkle", -4.0, float(PITCH[k]))
	for b in birds:
		var y := ground(b.global_position.x, b.global_position.z)
		var tw := b.create_tween()
		tw.tween_property(b, "position:y", y + 0.3, 0.12).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "position:y", y, 0.14).set_ease(Tween.EASE_IN)


## Her tune, played over `st` seconds from its start: one pad lit at a time.
func _sing(st: float) -> void:
	var i := floori(st / 0.8)
	var on := i >= 0 and i < tune.size() and fmod(st, 0.8) < 0.55
	for k in 3:
		if not on or k != int(tune[i]):
			_lit(k, false)
	if on and _sung != i:
		_sung = i
		if i == 0:
			_clear_song()
		var n := model(&"note", pony.global_position + Vector3(0, ROW_UP, 0), 0.01)
		tint(n, COLORS[tune[i]], 0.5)
		_row.append(n)
		show_mood(&"sing", 0.5)
		_note(tune[i])
		pony_face((pads[tune[i]] as Node3D).global_position)
		pony_act(&"nod")


func demo(_d: float, st: float) -> void:
	if st < 0.05:
		_sung = -1
		say("La la LA!")
	_sing(st - 1.0)


## Her and her three notes, all in the one picture.
func demo_focus() -> Vector3:
	return ((pads[1] as Node3D).global_position + pony.global_position) * 0.5 + Vector3(0, 0.9, 0)


## Your first go begins on all three pads and her, from your side of them.
const OPENS := 2.4


func play_shot() -> Array:
	if stage > 0 or play_t > OPENS:
		return []
	shot_fades = false
	var mid := (pads[1] as Node3D).global_position
	var way := ((mid - pony.global_position) * Vector3(1, 0, 1)).normalized()
	return [on_ground(mid + way * 5.5) + Vector3(0, 4.2, 0), mid.lerp(pony.global_position, 0.25) + Vector3(0, 0.6, 0)]


func start_play() -> void:
	for k in 3:
		_lit(k, false)
	# (Off the notes: you began upon the yellow one, and it was the one you were on, or the one to go to? 2026-12-31)
	var mid := (pads[1] as Node3D).global_position
	if _pad_under() >= 0:
		LookHere.stand(self, on_ground(mid + ((mid - pony.global_position) * Vector3(1, 0, 1)).normalized() * (pad_r + 1.4)), mid)
	_your_turn()
	pony_face(player.global_position)


## Standing on a pad as her song ends: the right one counts there and then (owner, 2026-12-24: "not always
## registering you": it wanted you off it and on again), a wrong one is no mistake.
func _your_turn() -> void:
	# (The longer one you have to have listened to.)
	if stage > 0:
		_clear_song()
	inside = _pad_under()
	if inside == int(tune[next]):
		inside = -1
	_over_wrong = 0.0
	_you = player.global_position


## The nearest, where two reach the same grass.
func _pad_under() -> int:
	var best := -1
	var near := pad_r
	for k in 3:
		var d := flat(player.global_position, (pads[k] as Node3D).global_position)
		if d <= near:
			near = d
			best = k
	return best


func step(delta: float, _dist: float) -> void:
	if _over >= 0.0:
		_over += delta
		if _over > 0.5:
			win()
		return
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0 and stage < 2:
			replay_t = 0.0
			_sung = -1
		return
	if replay_t >= 0.0:
		replay_t += delta
		_sing(replay_t - 0.3)
		if replay_t >= 0.3 + 0.8 * tune.size():
			replay_t = -1.0
			_your_turn()
			for k in 3:
				_lit(k, false)
			pony_face(player.global_position)
		return
	if stage == 2:
		_chorus(delta)
		return
	var now := _pad_under()
	var moving := flat(player.global_position, _you) > 1.2 * delta
	_you = player.global_position
	if now == inside:
		_over_wrong = 0.0
		return
	# (Crossing one on the way to another is not a wrong note, however slowly: stopping on it is.)
	if now >= 0 and now != int(tune[next]):
		_over_wrong = 0.0 if moving else _over_wrong + delta
		if _over_wrong < 0.35:
			return
	_over_wrong = 0.0
	if inside >= 0:
		_lit(inside, false)
	inside = now
	if now < 0:
		return
	if now == tune[next]:
		_note(now)
		burst(notes[now].global_position, COLORS[now], 6, 0.0)
		next += 1
		if next >= tune.size():
			stage += 1
			_clear_song()
			_rest = 0.9
			pony_act(&"hop")
			sound(&"sparkle", pony.global_position)
			if stage < 2:
				_new_tune()
			else:
				on_pad = -1
	else:
		_giggle()
		if misses < 2:
			say("Hee! Again!")
		fail()


func _giggle() -> void:
	pony_act(&"laugh")
	if SceneSound.has(&"pinkie_squeak"):
		SceneSound.play(self, &"pinkie_squeak", -6.0, 1.3)


# --- the chorus ---------------------------------------------------------------------------

func _chorus(delta: float) -> void:
	if on_pad < 0:
		_call()
	beat_t += delta
	var left := 1.0 - beat_t / (beat_len * (1.0 - 0.035 * got))
	# Its ring draws in as the beat runs out.
	var ring := pads[on_pad] as Node3D
	ring.scale = Vector3.ONE * lerpf(0.75, 1.5, clampf(left, 0.0, 1.0))
	(ring as Node3D).scale.y = 1.0
	_swell[on_pad] = maxf(_swell[on_pad], 0.55 + 0.25 * sin(t * 12.0))
	if _pad_under() == on_pad:
		burst(notes[on_pad].global_position, COLORS[on_pad], 10, 0.05)
		sound(StringName("dig_gem_%d" % clampi(2 + got, 1, 9)), notes[on_pad].global_position)
		jolt(0.06)
		got += 1
		_lit(on_pad, false)
		if got >= CHORUS:
			_finale()
			return
		pony_act(&"hop" if got % 2 == 0 else &"nod")
		_call()
	elif left <= 0.0:
		late += 1
		_lit(on_pad, false)
		puff(notes[on_pad].global_position, 0.8, Color(1, 1, 1, 0.7))
		if late >= 3:
			_giggle()
			fail()
		else:
			pony_act(&"shake")
			_call()


## The next one: never where you stand.
func _call() -> void:
	var under := _pad_under()
	var can: Array[int] = []
	for k in 3:
		if k != under and k != on_pad:
			can.append(k)
	on_pad = can[randi() % can.size()]
	beat_t = 0.0
	_note(on_pad)
	pony_face((pads[on_pad] as Node3D).global_position)


func _finale() -> void:
	_over = 0.0
	for k in 3:
		_note(k)
		burst(notes[k].global_position + Vector3(0, 0.3, 0), COLORS[k], 14, 0.1 * k)
	sound(&"bloom_fanfare", pony.global_position)
	HornGlow.flare(pony)
	for b in birds:
		CrittersScript.flap(b, 0.9, 7.0, 3.0)
		b.create_tween().tween_property(b, "position:y", b.position.y + 2.2, 0.9)
	say("We should start a band!")


func hint_point() -> Vector3:
	if phase != &"play" or replay_t >= 0.0 or _rest > 0.0:
		return Vector3.INF
	var k := on_pad if stage == 2 else int(tune[next])
	return (pads[k] as Node3D).global_position if k >= 0 else Vector3.INF


func reset_round() -> void:
	next = 0
	got = 0
	late = 0
	on_pad = -1
	inside = -1
	if stage < 2:
		replay_t = 0.0
		_sung = -1
	else:
		_rest = 0.8


func make_easier() -> void:
	pad_r = PAD_R * 1.25
	beat_len *= 1.4


func count() -> String:
	return "%d/%d" % [mini(next, tune.size()), tune.size()] if phase == &"play" and replay_t < 0.0 and stage < 2 else ""


func task() -> String:
	if phase == &"show" or replay_t >= 0.0:
		return "Watch which notes she sings"
	return "Step on the note that lights" if stage == 2 else "Step on them in her order"


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play" or replay_t >= 0.0 or _rest > 0.0 or _over >= 0.0:
		return {"to": Vector3.INF}
	if stage == 2:
		return {"to": (pads[on_pad if on_pad >= 0 else 1] as Node3D).global_position} if want_win else {"to": pony.global_position}
	var k: int = tune[next] if want_win else tune[(next + 1) % tune.size()]
	if inside == k:
		# Step off before the next pad (a pad counts as you walk onto it).
		return {"to": pony.global_position}
	return {"to": (pads[k] as Node3D).global_position, "look": pony.global_position + Vector3(0, 1, 0)}
