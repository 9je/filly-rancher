extends Node3D
## WHAT THE RAINBOW FACTORY SOUNDS LIKE (world/rainbow_factory.gd makes it, and tells it the time).
## Every press has its own voices: it comes down (slam), lets off (steam), is lifted (rise), drips.
## Every room has its own bed, and only the weight of the presses comes through a wall. All of it is
## synthesized (tools/synth/factory_sfx.py). The valley's beds and tune stay out: Sound.ZONE_FACTORY.

const DIR := "res://assets/audio/scenes/factory/"
## The mix. The slam is the loudest thing in the game's quietest story, on purpose.
const SLAM_DB := 0.0
const RISE_DB := -7.0
const STEAM_DB := -8.0
const DRIP_DB := -5.0
## Each bed's level by room; a bed that is not named there is off.
const BEDS := {
	"hall": {},
	"coats": {"coats": 0.0},
	"press": {"hall": -3.0},
	"jars": {"glass": 0.0, "hall": -24.0},
	"office": {"office": 0.0},
}
## The slam through the wall, by room.
const FAR := {"hall": -24.0, "coats": -8.0, "jars": -7.0, "office": -2.0}
const OFF := -60.0

var _z: Array = []
var _slams: Array[AudioStreamPlayer3D] = []
var _rises: Array[AudioStreamPlayer3D] = []
var _steams: Array[AudioStreamPlayer3D] = []
var _drips: Array[AudioStreamPlayer3D] = []
var _far: AudioStreamPlayer
var _beds: Dictionary = {}
var _belt: AudioStreamPlayer3D
var _flow: AudioStreamPlayer3D
var _rng := RandomNumberGenerator.new()


func setup(press_z: Array, gutter_x: float) -> void:
	name = "Sound"
	_z = press_z
	for i in press_z.size():
		var z: float = press_z[i]
		_slams.append(_at("slam_%d" % (i % 3 + 1), Vector3(0, 1.8, z), SLAM_DB, 12.0))
		_rises.append(_at("rise", Vector3(0, 7.0, z), RISE_DB, 8.0))
		_steams.append(_at("steam", Vector3(-1.0, 2.0, z), STEAM_DB, 8.0))
		_drips.append(_at("drip_%d" % (i % 3 + 1), Vector3(0.8, 1.4, z), DRIP_DB, 4.0))
	_belt = _at("rollers", Vector3(0, 1.2, 45), OFF, 5.0, true)
	_flow = _at("flow", Vector3(gutter_x, 0.2, 45), -4.0, 4.0, true)
	_far = AudioStreamPlayer.new()
	_far.stream = load(DIR + "slam_far.wav")
	_far.bus = _bus(&"Effects")
	_far.max_polyphony = 3
	add_child(_far)
	for id: String in ["hall", "glass", "coats", "office"]:
		var p := AudioStreamPlayer.new()
		p.stream = _looped(id)
		p.bus = _bus(&"Ambient")
		p.volume_db = OFF
		add_child(p)
		_beds[id] = p


static func _bus(id: StringName) -> StringName:
	return id if AudioServer.get_bus_index(id) >= 0 else &"Master"


static func _looped(id: String) -> AudioStream:
	var s := (load(DIR + id + ".wav") as AudioStream).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(round(s.get_length() * s.mix_rate))
	return s


func _at(id: String, where: Vector3, db: float, size: float, loop := false) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = _looped(id) if loop else load(DIR + id + ".wav") as AudioStream
	p.volume_db = db
	# What she stands right beside goes no higher than this, whatever its level says.
	p.max_db = 1.0
	p.unit_size = size
	p.max_distance = 75.0
	p.attenuation_filter_cutoff_hz = 9000.0
	p.bus = _bus(&"Effects")
	add_child(p)
	p.position = where
	return p


## Press `i` is down. `room` is where she stands.
func slam(i: int, room: String) -> void:
	if room == "press":
		_slams[i].pitch_scale = _rng.randf_range(0.97, 1.03)
		_slams[i].play()
		_steams[i].play()
	elif FAR.has(room):
		_far.volume_db = FAR[room]
		_far.pitch_scale = 0.94 + 0.03 * i
		_far.play()


## Press `i` lets go of the belt.
func lift(i: int, room: String) -> void:
	if room == "press":
		_rises[i].play()
		_drips[i].pitch_scale = _rng.randf_range(0.85, 1.15)
		_drips[i].play()


## Every frame: which room, where she is, and how fast the belt runs (0..1).
func tick(delta: float, room: String, p: Vector3, belt: float) -> void:
	var k := 1.0 - exp(-delta * 3.0)
	var want: Dictionary = BEDS[room]
	for id: String in _beds:
		var bed: AudioStreamPlayer = _beds[id]
		var to := float(want.get(id, OFF))
		# By loudness, not by decibels: a bed on its way out is gone in a second.
		bed.volume_db = linear_to_db(maxf(0.0005, lerpf(db_to_linear(bed.volume_db), db_to_linear(to), k)))
		if to > OFF and not bed.playing:
			bed.play()
		elif bed.playing and to <= OFF and bed.volume_db < -52.0:
			bed.stop()
	# The belt and the groove run the length of the hall: they sound from beside her.
	_belt.position.z = clampf(p.z, 29.0, 62.0)
	_flow.position.z = clampf(p.z, 34.0, 63.0)
	var in_hall := room == "press"
	for v: AudioStreamPlayer3D in [_belt, _flow]:
		if in_hall and not v.playing:
			v.play()
		elif not in_hall and v.playing:
			v.stop()
	_belt.volume_db = linear_to_db(maxf(0.001, 0.55 * belt))
	_belt.pitch_scale = 0.7 + 0.35 * belt


func hush() -> void:
	for p in get_children():
		if p.has_method("stop"):
			p.call("stop")
