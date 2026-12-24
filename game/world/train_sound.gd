extends Node3D
## WHAT THE TRAIN TO APPLELOOSA SOUNDS LIKE (owner 2026-12-24: "Train noises read as scary and suspenseful not train").
## It had no engine: a dry wind, a low knock every eleven meters, and the score turned down. Now it is a little steam
## engine: it chuffs, quicker as it goes quicker; the wheels go clickety-clack at the same rate; the coach is heard
## from a seat in it; in the hill it is the same train, softer. All of it real narrow gauge steam, cut by
## tools/cut_train_sounds.py.
##
## Whoever drives it: start(), step(delta, v, funnel, seat, in_hill) each frame, stop(). Nothing of it is left after.

const DIR := "res://assets/audio/scenes/apple/%s.wav"
const CHUFFS := 6
const CLACKS := 4
## Chuffs a second: so many to begin with, so many more for each m/s, and no more than an ear can count.
const RATE := Vector3(1.1, 0.30, 6.2)
## Joints in the rails, this far apart.
const JOINT := 12.0
const OFF := -60.0

var on := false
var _next := 0.0
var _beat := 0
var _joint := 4.0
var _hill := 0.0
var _coach: AudioStreamPlayer
var _coach_hill: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer3D] = []
var _voice := 0
var _rng := RandomNumberGenerator.new()
var _pull: Tween


static func rate(v: float) -> float:
	return 0.0 if v < 0.25 else minf(RATE.x + RATE.y * v, RATE.z)


func start() -> void:
	if _pull != null:
		_pull.kill()
	on = true
	_next = 0.0
	_beat = 0
	_hill = 0.0
	if _coach == null:
		_coach = _bed("coach")
		_coach_hill = _bed("coach_tunnel")
		for i in 10:
			var p := AudioStreamPlayer3D.new()
			p.bus = _bus()
			p.unit_size = 16.0
			p.max_distance = 160.0
			# (The first picture is taken from beside the engine.)
			p.max_db = -5.0
			# (Heard past other things, not from under a blanket.)
			p.attenuation_filter_cutoff_hz = 20500.0
			add_child(p)
			_voices.append(p)
	for b: AudioStreamPlayer in [_coach, _coach_hill]:
		b.volume_db = OFF
		b.play()


func stop() -> void:
	on = false
	for b: AudioStreamPlayer in [_coach, _coach_hill]:
		if b != null:
			b.stop()


func step(delta: float, v: float, funnel: Vector3, seat: Vector3, in_hill: bool) -> void:
	if not on:
		return
	v = absf(v)
	_hill = move_toward(_hill, 1.0 if in_hill else 0.0, delta / 0.5)
	# The coach: up close when the picture is in it, a little of it from outside.
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var near := 1.0 if cam == null else 1.0 - smoothstep(4.0, 14.0, cam.global_position.distance_to(seat))
	var loud := smoothstep(0.3, 9.0, v) * lerpf(0.22, 1.0, near)
	for b: Array in [[_coach, 1.0 - _hill], [_coach_hill, _hill]]:
		var p: AudioStreamPlayer = b[0]
		p.pitch_scale = lerpf(0.72, 1.04, clampf(v / 17.0, 0.0, 1.0))
		p.volume_db = lerpf(p.volume_db, maxf(OFF, linear_to_db(maxf(0.0001, loud * sqrt(float(b[1]))))), 1.0 - exp(-10.0 * delta))
	# (A beat is only as even as the frames are: what is left over goes on to the next.)
	_next -= delta * rate(v)
	if _next <= 0.0 and rate(v) > 0.0:
		_next = maxf(_next + 1.0, 0.2)
		var hard := lerpf(1.0, 0.0, clampf(v / 17.0, 0.0, 1.0))
		_play(("chuff_tunnel_%d" if _hill > 0.5 else "chuff_%d") % (1 + (_beat * 5) % CHUFFS), funnel,
			-7.0 + 4.0 * hard - (0.0 if _beat % 4 == 0 else 2.5), 1.0 + 0.10 * (1.0 - hard) + _rng.randf_range(-0.015, 0.015))
		_beat += 1
	_joint -= delta * v
	if _joint <= 0.0:
		_joint += JOINT
		_play("clack_%d" % _rng.randi_range(1, CLACKS), seat, -5.0 - 5.0 * _hill, lerpf(0.88, 1.12, clampf(v / 17.0, 0.0, 1.0)))


## Out of the platform by itself, over so many seconds and so many meters.
func pull_ahead(train: Node3D, secs: float, wait: float) -> void:
	start()
	var was := [train.global_position.x]
	_pull = create_tween()
	_pull.tween_interval(wait)
	_pull.tween_method(func(_k: float) -> void:
		var d := maxf(get_process_delta_time(), 0.0001)
		var x := train.global_position.x
		step(d, absf(x - was[0]) / d, train.to_global(Vector3(19.0, 4.7, 0)), train.to_global(Vector3(0, 1.6, 0)), false)
		was[0] = x, 0.0, 1.0, secs)
	_pull.tween_callback(stop)


func _play(id: String, at: Vector3, db: float, pitch: float) -> void:
	var p := _voices[_voice]
	_voice = (_voice + 1) % _voices.size()
	p.stream = load(DIR % id)
	p.volume_db = db
	p.pitch_scale = pitch
	p.global_position = at
	p.play()


func _bed(id: String) -> AudioStreamPlayer:
	var s := (load(DIR % id) as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(round(s.get_length() * s.mix_rate))
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = _bus()
	add_child(p)
	return p


static func _bus() -> StringName:
	return &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
