extends Node3D
## THE HIGH ROLLER HUSTLE (world/vegas_story.gd). You are Impossibly Rich, in his chair, in his office. The box on the desk
## talks to the whole hall for as long as a hoof is on its button. He brags; you hold it; he looks round; you do not. Now
## and then he wants a nod.

signal over(won: bool)

const GameProps := preload("res://world/game_props.gd")
const Folk := preload("res://world/gala_folk.gd")
const KeysScript := preload("res://world/vegas_keys.gd")
## What he says, each once it has gone out over the hall.
const LINES: Array[String] = ["I tell each brother the other said it.", "Keep 'em feudin', they work for free.", "Four-day line? There's no line, honey.",
	"I'm nopony's friend. I'm EVERYPONY'S friend.", "And the best part? They thank me for it."]
const NEED := 2.1
const TELL := 0.62

var s: Node3D
var place: Node3D
var on := false
var line := 0
## How much of this one the hall has had.
var heard := 0.0
var held := false
var strikes := 0
## "brag", "tell", "look", "nod", "wait"
var phase := ""
var _t := 0.0
var _long := 2.0
var _size := 1.0
var _clock := 0.0
var _box: Node3D
var _lamp: OmniLight3D
var _keys: CanvasLayer
var _hum: AudioStreamPlayer
var _x := 0.0
var _way := 1.0
var _nods := 0
var _hall: Label3D


func setup(story: Node3D) -> void:
	name = "Brag"
	s = story
	place = s.get("place")


func _him() -> StageActor:
	return s.get("gladmane")


func begin() -> void:
	on = true
	line = 0
	heard = 0.0
	strikes = 0
	_nods = 0
	_box = GameProps.make_vegas(&"vg_box")
	add_child(_box)
	_box.global_transform = Transform3D(place.call("office_basis"), place.call("office", 1.05, -0.95, 1.07))
	_box.rotate_y(PI)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.25, 0.2)
	_lamp.omni_range = 1.7
	_lamp.light_energy = 0.0
	_lamp.shadow_enabled = false
	_box.add_child(_lamp)
	_lamp.position = Vector3(0, 0.9, 0)
	_keys = KeysScript.new()
	add_child(_keys)
	_keys.call("show_keys", [[&"interact", "hold"], [&"move_back", "nod"]])
	_hum = s.call("loop", "buzz", -60.0)
	s.call("hold_you", true)
	_sit()
	_start("brag", 2.4)
	_look()


func _sit() -> void:
	s.call("carry", Transform3D((place.call("office_basis") as Basis) * Basis(Vector3.UP, PI), place.call("office", 0.55, -2.45)))
	s.call("your_clip", &"sit")


func _look() -> void:
	s.call("lens", place.call("office", -1.75, -3.05, 2.75), place.call("office", 0.75, 1.3, 1.15), 58.0)


func _start(p: String, long: float) -> void:
	phase = p
	_t = 0.0
	_long = long


func _process(delta: float) -> void:
	if not on or Cinematic.is_playing():
		return
	_t += delta
	_clock += delta
	_sit()
	_look()
	held = phase != "wait" and Input.is_action_pressed(&"interact")
	var b := _box.find_child("Button", true, false) as Node3D
	b.position.y = lerpf(b.position.y, 0.45 if held else 0.52, 1.0 - exp(-24.0 * delta))
	_lamp.light_energy = 0.8 if held else 0.0
	_hum.volume_db = -14.0 if held else -60.0
	_walk(delta)
	match phase:
		"brag":
			_bragging(delta)
		"tell":
			if _t > _long:
				_start("look", randf_range(0.8, 1.3))
		"look":
			if held:
				_heard_it()
			elif _t > _long:
				_start("brag", randf_range(1.5, 2.7))
		"nod":
			_nodding()
		"wait":
			if _t > _long:
				_start("brag", 2.0)
	if not on:  # (That was the last line of it.)
		return
	_keys.call("hot", &"interact", phase == "brag" and not held)
	_keys.call("hot", &"move_back", phase == "nod")


## To and fro along his balcony. The hair goes first, and then he does.
func _walk(dt: float) -> void:
	var g := _him()
	var moving := phase == "brag"
	if moving:
		_x += _way * 1.1 * dt
		if absf(_x) > 1.9:
			_x = clampf(_x, -1.9, 1.9)
			_way = -_way
	g.global_position = place.call("office", _x + 0.5, 1.9)
	var b: Basis = place.call("office_basis")
	var out := b.get_euler().y
	var to := out
	if phase in ["look", "nod", "wait"]:
		to = out
	elif phase == "tell":
		to = out - 0.9 * _way
	else:
		to = out + (PI * 0.5 if _way < 0.0 else -PI * 0.5) + 0.9 * _way
	g.rotation.y = lerp_angle(g.rotation.y, to, 1.0 - exp(-(9.0 if phase == "look" else 6.0) * dt))
	g.clip(&"walk" if moving else &"idle")
	hair(1.0 + 0.16 * line, 0.55 * smoothstep(0.0, 0.25, _t) if phase == "tell" else 0.0)


## It grows with every word.
func hair(size: float, turned := 0.0) -> void:
	_size = lerpf(_size, size, 0.12)
	Folk.hair_at(_him(), Vector3(0, turned * 1.6 * _way, turned * sin(_clock * 28.0) * 0.4), _size)


func _bragging(dt: float) -> void:
	if held:
		heard += dt
		if fmod(_clock, 0.9) < dt:
			s.call("bark", _him(), LINES[line], 1.6)
	elif fmod(_clock, 1.1) < dt:
		s.call("bark", _him(), "Blah blah, sugar, blah.", 1.0)
	if heard >= NEED:
		heard = 0.0
		line += 1
		s.call("snd", "gasp", place.call("at", 0.0, 0.0, 1.0), -4.0, 14.0)
		if line >= LINES.size():
			end(true)
			return
		if line in [2, 4]:
			_ask()
			return
	if _t > _long:
		_start("tell", TELL)
		s.call("snd", "tick", _him().global_position, 0.0)


func _ask() -> void:
	_start("nod", 2.6)
	_him().express(&"coy", 0.1)
	s.call("bark", _him(), "Ain't that right, Miss Rich?" if _nods == 0 else "You follow me, Miss Rich?", 2.2)
	_nods += 1


func _nodding() -> void:
	if held and _t > 0.45:
		_heard_it()
	elif s.call("pressed", &"move_back"):
		(load("res://world/gala_crowd.gd") as GDScript).call("manner", s.call("visuals"), "down", 0.6)
		s.call("snd", "pop", (s.get("player") as Node3D).global_position, -4.0)
		_him().express(&"grin", 0.1)
		_start("brag", 2.2)
	elif _t > _long:
		s.call("bark", _him(), "...You all right, sugar?", 1.8)
		_start("look", 1.0)


## The box squeals. He has another look at you; so has the wig.
func _heard_it() -> void:
	strikes += 1
	heard = 0.0
	s.call("snd", "zap", _box.global_position, 2.0)
	_him().express(&"deadpan", 0.1)
	s.call("bark", _him(), ["That box do that a lot?", "Somepony ought to fix that box.", "Must be the wig, sugar."][(strikes - 1) % 3], 2.2)
	s.call("your_face", &"oh", 1.4)
	_start("wait", 2.3)


func end(won: bool) -> void:
	on = false
	phase = ""
	if _keys != null:
		_keys.queue_free()
		_keys = null
	if _hum != null:
		_hum.queue_free()
		_hum = null
	if won:
		over.emit(true)


## (In a film the lens is much nearer to it.)
func dim(k: float) -> void:
	if _lamp != null:
		_lamp.light_energy = k


func put_away() -> void:
	_size = 1.0
	Folk.hair_at(_him())
	if _box != null:
		_box.queue_free()
		_box = null
