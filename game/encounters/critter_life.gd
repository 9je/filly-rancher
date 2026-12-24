extends Node
## A LITTLE ANIMAL'S LIFE (playtest 2026-12-20, G11: the old primitive critters stood like
## statues). A child of a critter built by encounters/critters.gd; it moves the critter's own
## parts (never the critter's root, which the games and the scenes move and turn), so it
## layers under whatever a scene does with the animal:
##   chicken  pecks at the ground, looks about, fluffs, scratches; when she is moving her legs
##            run, she leans and bobs, and at a sprint her wings flap
##   bird     the quick head tilts of a songbird, a tail flick now and then
##   bunny    breathes, blinks, twitches her nose, turns her head, flicks one ear
## A bird's wings and a bunny's ears' lay-back (rotation.x) belong to the scenes
## (critters.gd flap(), the visits' tweens): this never touches them.

var kind: StringName = &"bird"

var _root: Node3D
var _parts := {}
var _rest := {}
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _last := Vector3.INF
var _speed := 0.0
var _run := 0.0
## The current idle beat, how long it has run, and when the next one starts.
var _beat: StringName = &""
var _beat_t := 0.0
var _next := 0.0
var _look := Vector3.ZERO
var _look_to := Vector3.ZERO
var _ear := "EarL"
## True on the frame a beat starts.
var _fresh := false
## A bunny's shut lids, and when she next blinks (below 0: blinking).
var _lids: Node3D
var _blink := 2.0


func _ready() -> void:
	_root = get_parent() as Node3D
	for n: String in ["Head", "Tail", "WingL", "WingR", "LegL", "LegR", "Body", "EarL", "EarR"]:
		var p := _root.get_node_or_null(n) as Node3D
		if p != null:
			_parts[n] = p
			_rest[n] = p.position
	_rng.seed = _root.get_instance_id()
	_lids = _root.get_node_or_null(^"Head/LidsShut") as Node3D
	_blink = _rng.randf_range(0.5, 4.0)
	_next = _rng.randf_range(0.1, 1.0)


func _process(delta: float) -> void:
	if _root == null or not _root.is_visible_in_tree() or delta <= 0.0:
		return
	_t += delta
	var p := _root.global_position
	if _last != Vector3.INF:
		var v := Vector2(p.x - _last.x, p.z - _last.z).length() / delta
		_speed = lerpf(_speed, minf(v, 12.0), clampf(delta * 8.0, 0.0, 1.0))
	_last = p
	match kind:
		&"chicken":
			_chicken(delta)
		&"bird":
			_bird(delta)
		&"bunny":
			_bunny(delta)


## Start an idle beat from `beats` when the last has run out.
func _pick(delta: float, beats: Array) -> void:
	_beat_t += delta
	_next -= delta
	_fresh = _next <= 0.0
	if _fresh:
		_beat = beats[_rng.randi() % beats.size()]
		_beat_t = 0.0
		_ear = "EarL" if _rng.randf() < 0.5 else "EarR"
		_next = _rng.randf_range(0.7, 2.0)


## 0 -> 1 -> 0 over `secs`, from the beat's start.
func _pulse(secs: float) -> float:
	return sin(clampf(_beat_t / secs, 0.0, 1.0) * PI)


func _set_rot(n: String, r: Vector3, rate: float, delta: float) -> void:
	var node: Node3D = _parts.get(n)
	if node == null:
		return
	node.rotation = node.rotation.lerp(r, clampf(delta * rate, 0.0, 1.0))


func _chicken(delta: float) -> void:
	var walking := _speed > 0.2
	var running := _speed > 0.8
	var bob := 0.0
	var head := Vector3.ZERO
	var wing := 0.0
	var tail := 0.0
	var legs := 0.0
	if walking:
		_run += delta * (7.0 + _speed * 3.5)
		legs = sin(_run) * clampf(0.35 + _speed * 0.25, 0.0, 0.9)
		bob = absf(sin(_run)) * 0.025 * clampf(_speed, 0.3, 2.0)
	if running:
		head = Vector3(-0.3 + sin(_run * 2.0) * 0.12, 0.0, 0.0)
		if _speed > 1.6:
			# A sprint: wings out and beating, the way a hen runs from you.
			wing = 0.55 + sin(_t * 28.0) * 0.4
		tail = -0.15
		_beat = &""
		_next = _rng.randf_range(0.2, 0.8)
	else:
		# Pottering or standing: she pecks and looks about as she goes.
		_pick(delta, [&"peck", &"peck", &"look", &"fluff", &"scratch", &"look"])
		match _beat:
			&"peck":
				# Three quick pecks at the ground.
				var k := clampf(_beat_t / 1.2, 0.0, 1.0)
				var s := absf(sin(k * PI * 3.0)) if k < 1.0 else 0.0
				head = Vector3(-1.15 * s, 0.0, 0.0)
			&"look":
				if _fresh:
					_look_to = Vector3(_rng.randf_range(-0.15, 0.2), _rng.randf_range(-0.8, 0.8), _rng.randf_range(-0.3, 0.3))
				head = _look_to if _beat_t < 1.1 else Vector3.ZERO
			&"fluff":
				var f := _pulse(0.6)
				wing = 0.35 * f * (0.6 + 0.4 * sin(_t * 30.0))
				tail = -0.25 * f
			&"scratch":
				if not walking:
					legs = -0.7 * absf(sin(clampf(_beat_t / 0.8, 0.0, 1.0) * PI * 2.0))
	_set_rot("Head", head, 22.0 if _beat == &"peck" else 10.0, delta)
	_set_rot("Tail", Vector3(tail, 0, 0), 12.0, delta)
	_set_rot("WingR", Vector3(0, 0, wing), 30.0, delta)
	_set_rot("WingL", Vector3(0, 0, -wing), 30.0, delta)
	if walking:
		_set_rot("LegL", Vector3(legs, 0, 0), 40.0, delta)
		_set_rot("LegR", Vector3(-legs, 0, 0), 40.0, delta)
	else:
		_set_rot("LegL", Vector3(0, 0, 0), 14.0, delta)
		_set_rot("LegR", Vector3(legs, 0, 0), 20.0, delta)
	for n: String in _rest:
		var lift := bob * (0.5 if n in ["LegL", "LegR"] else 1.0)
		(_parts[n] as Node3D).position = (_rest[n] as Vector3) + Vector3(0, lift, 0)


func _bird(delta: float) -> void:
	if _speed > 1.0:
		# Flying: head level, tail straight.
		_set_rot("Head", Vector3.ZERO, 10.0, delta)
		_set_rot("Tail", Vector3.ZERO, 10.0, delta)
		return
	_beat_t += delta
	_next -= delta
	if _next <= 0.0:
		# A songbird's head moves in snaps, then holds.
		_next = _rng.randf_range(0.35, 1.4)
		_look_to = Vector3(_rng.randf_range(-0.25, 0.2), _rng.randf_range(-0.8, 0.8), _rng.randf_range(-0.4, 0.4))
		_beat = &"flick" if _rng.randf() < 0.3 else &""
		_beat_t = 0.0
	_set_rot("Head", _look_to, 26.0, delta)
	_set_rot("Tail", Vector3(-0.6 * _pulse(0.25) if _beat == &"flick" else 0.0, 0, 0), 30.0, delta)


func _bunny(delta: float) -> void:
	var body: Node3D = _parts.get("Body")
	if body != null:
		var b := 1.0 + sin(_t * 3.2) * 0.018
		body.scale = Vector3(1.0 / sqrt(b), b, 1.0 / sqrt(b))
	if _lids != null:
		_blink -= delta
		_lids.visible = _blink < 0.0
		if _blink < -0.12:
			_blink = _rng.randf_range(1.8, 5.0)
			_lids.visible = false
	_pick(delta, [&"sniff", &"sniff", &"look", &"ear"])
	var head := _look * 0.98
	match _beat:
		&"sniff":
			# The nose twitch: tiny quick nods of the whole head.
			head = _look + Vector3(sin(_beat_t * 42.0) * 0.035 if _beat_t < 0.6 else 0.0, 0, 0)
		&"look":
			if _fresh:
				_look = Vector3(_rng.randf_range(-0.1, 0.15), _rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.2, 0.2))
			head = _look
		&"ear":
			var ear: Node3D = _parts.get(_ear)
			if ear != null and _beat_t < 0.35:
				ear.rotation.z = sin(_beat_t / 0.35 * PI * 2.0) * 0.3 * (1.0 if _ear == "EarL" else -1.0)
	for e: String in ["EarL", "EarR"]:
		var ear: Node3D = _parts.get(e)
		if ear != null and not (_beat == &"ear" and e == _ear and _beat_t < 0.35):
			ear.rotation.z = lerpf(ear.rotation.z, 0.0, clampf(delta * 12.0, 0.0, 1.0))
	_look = _look.lerp(Vector3.ZERO, clampf(delta * 0.15, 0.0, 1.0))
	_set_rot("Head", head, 16.0, delta)
