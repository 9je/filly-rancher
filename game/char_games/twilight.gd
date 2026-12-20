extends "res://char_games/char_game.gd"
## TWILIGHT: astronomy, her telescope. At dusk or night she shows you a constellation: three
## stars light up in turn and a line joins them. Then aim the camera at each, in her order.
## By day she sits reading by the telescope: the stars come out at dusk.

const PonyTraitsScript := preload("res://systems/pony_traits.gd")
const AIM_DEG := 9.0
const HOLD := 0.45

var stars: Array = []
var lines: Array = []
var next := 0
var hold := 0.0
var wrong := 0.0
var aim_deg := AIM_DEG
var _set := false
var _day_said := false


static func dark() -> bool:
	return PonyTraitsScript.night or PonyTraitsScript.dusk



func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true

func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	if not dark():
		# Daytime: she reads by her telescope; nothing runs until dusk.
		pony.set(&"scene_pose", &"sit")
		if not _day_said and dist < 8.0:
			_day_said = true
			say("Stars come out at dusk!")
		return
	pony.set(&"scene_pose", &"")
	super(delta, dist)


func _setup() -> void:
	timeout = 25.0
	show_seconds = 3.6
	var c := arena(3.0)
	pony_to(c, 3.0)
	var to := c - player.global_position
	to.y = 0.0
	to = to.normalized() if to.length_squared() > 0.01 else Vector3.FORWARD
	# Her telescope beside her, pointing at the sky.
	var side := to.cross(Vector3.UP).normalized()
	var base := open_spot(c + side * 1.2, 0.4, 3.0)
	for k in 3:
		var a := TAU * k / 3.0
		prop(&"cylinder", Vector3(0.05, 1.0, 0.05), Color(0.45, 0.3, 0.18), base + Vector3(cos(a) * 0.15, 0.5, sin(a) * 0.15))
	var tube := prop(&"cylinder", Vector3(0.18, 0.9, 0.18), Color(0.55, 0.35, 0.75), base + Vector3(0, 1.15, 0))
	tube.rotation = Vector3(deg_to_rad(-50), atan2(-to.x, -to.z), 0)
	var plan := [[-0.38, 0.2], [0.02, 0.3], [0.4, 0.22]]
	for k in plan.size():
		var d := to.rotated(Vector3.UP, float(plan[k][0]))
		var at := player.global_position + d * 60.0 + Vector3.UP * 60.0 * tan(float(plan[k][1]))
		var s := prop(&"sphere", Vector3(4.0, 4.0, 4.0), Color(0.55, 0.6, 0.8), at, 0.6)
		stars.append(s)


func _light(k: int, on: bool) -> void:
	var m := (stars[k] as MeshInstance3D).material_override as StandardMaterial3D
	m.albedo_color = Color(1.0, 0.92, 0.5) if on else Color(0.55, 0.6, 0.8)
	m.emission = m.albedo_color
	m.emission_energy_multiplier = 3.0 if on else 0.6


func _line(a: int, b: int) -> void:
	var pa: Vector3 = (stars[a] as Node3D).global_position
	var pb: Vector3 = (stars[b] as Node3D).global_position
	var l := prop(&"box", Vector3(0.6, 0.6, pa.distance_to(pb)), Color(0.7, 0.8, 1.0), pa.lerp(pb, 0.5), 2.0)
	l.look_at(pb, Vector3.UP)
	lines.append(l)


func _clear() -> void:
	for l: Node in lines:
		l.queue_free()
	lines.clear()
	for k in stars.size():
		_light(k, false)


func demo(_d: float, st: float) -> void:
	if st < 0.05:
		pony_face(stars[1].global_position)
		pony_act(&"nod")
		say("Look! The Little Dipper!")
	# She traces it: each star lights, a line joins it to the last.
	var k := int((st - 0.3) / 0.8)
	if k >= 0 and k < stars.size() and lines.size() < k:
		_light(k, true)
		_line(k - 1, k)
	elif k == 0 and lines.is_empty():
		_light(0, true)


func start_play() -> void:
	_clear()
	next = 0


func step(delta: float, _dist: float) -> void:
	if next >= stars.size():
		return
	var s := stars[next] as Node3D
	# The one to find twinkles.
	s.scale = Vector3.ONE * (1.0 + 0.3 * sin(play_t * 7.0)) * (1.6 if eased else 1.0)
	if looking_at(s.global_position, aim_deg):
		hold += delta
		wrong = 0.0
	else:
		hold = 0.0
		var off := false
		for k in range(next + 1, stars.size()):
			if looking_at((stars[k] as Node3D).global_position, AIM_DEG):
				off = true
		wrong = wrong + delta if off else 0.0
	if hold >= HOLD:
		hold = 0.0
		_light(next, true)
		if next > 0:
			_line(next - 1, next)
		sound(&"sparkle")
		next += 1
		if next >= stars.size():
			say("Ursa Minor! You're a natural!")
			win()
	elif wrong >= 0.6:
		wrong = 0.0
		if misses < 2:
			say("Hmm, not that one.")
		fail()


func reset_round() -> void:
	_clear()
	next = 0
	hold = 0.0


func make_easier() -> void:
	aim_deg = AIM_DEG * 2.0


func bot(want_win: bool) -> Dictionary:
	# The harness plays at night.
	PonyTraitsScript.night = true
	if not _set or stars.is_empty():
		return {}
	if want_win:
		return {"to": Vector3.INF, "look": (stars[mini(next, stars.size() - 1)] as Node3D).global_position}
	return {"to": Vector3.INF, "look": (stars[stars.size() - 1] as Node3D).global_position}


func demo_reset() -> void:
	_clear()


## Her show is in the sky: the lens looks up at the middle star.
func demo_focus() -> Vector3:
	return (stars[1] as Node3D).global_position if stars.size() > 1 else super()
