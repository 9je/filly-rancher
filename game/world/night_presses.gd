extends Node3D
## THE NIGHT, THE PRESSES (docs/HEIST.md): the belt, five presses over it, and the ponies you let out
## trotting nose to tail behind you (night_line.gd). In at the slide, out by the hood at the far end.
##
## A press stands open for four seconds in every seven and a half, each in its turn. Go at an easy gait
## and every pony waits for her own moment. Sprint, and they all bolt with you.
## You under a press: it throws you back out, ears ringing. A pony under a press: a jar.
##
## Only this room. Whoever owns the night calls begin(ids) once you are in the works, and hears done().

const Steps := preload("res://systems/steps.gd")
signal done(out: Array, gone: Array)

const Worn := preload("res://world/worn_tag.gd")
const LineScript := preload("res://world/night_line.gd")
const PressScript := preload("res://world/sight_press.gd")
const CamScript := preload("res://world/press_cam.gd")
const LayersScript := preload("res://world/collision_layers.gd")

const BELT_Y := 1.31
const START_Z := 29.2
const END_Z := 61.6
const LEAVE_Z := 63.0
## Half of the press along the belt, and half of the belt's own width.
const DEEP := 1.4
const WIDE := 1.35
## Room for a pony on the belt, ears and all.
const HEAD := 1.7
## On the belt you pick your way.
const PACE := 0.65
## By day they fall in a row and a sprint could ride the wave. Not tonight.
const ORDER: Array[int] = [0, 3, 1, 4, 2]

enum { OFF, ON, DONE }
var state := OFF
var ranch: Node3D
var player: CharacterBody3D
var works: Node3D
var line: Node3D
var out: Array[StringName] = []
var gone: Array[StringName] = []
## How often one of them came down on you.
var hits := 0
## You have the hollow crystal with you.
var crystal := false

var cam: Camera3D
var _body: StaticBody3D
var _shut: Array[CollisionShape3D] = []
var _were: Array[CollisionShape3D] = []
var _past := 0.0
## Which of them has landed since the last tick.
var _bit: Array[bool] = []
static var _open_from := -1.0


func setup(ranch_: Node3D, player_: CharacterBody3D, works_: Node3D) -> void:
	name = "NightPresses"
	ranch = ranch_
	player = player_
	works = works_
	global_position = works.global_position


func _at(x: float, y: float, z: float) -> Vector3:
	return works.call("at", x, y, z)


func begin(ids: Array[StringName]) -> void:
	state = ON
	out = []
	gone = []
	hits = 0
	works.set("order", ORDER.duplicate())
	player.set("sprint_on", false)
	player.set("speed_mult", PACE)
	ranch.call("_place_player", _at(0, BELT_Y + 0.05, START_Z + 2.4), PI)
	_open_up(true)
	line = LineScript.new()
	line.beside = 0.55
	# Two rows between two presses, and nopony is lost for waiting her turn at one of them.
	line.gap = 1.0
	line.far = 11.0
	add_child(line)
	line.start(_at(0, BELT_Y, START_Z - 1.5))
	line.tick(0.0, player.global_position, false)
	for i in ids.size():
		var a := StageActor.spawn(self, ids[i], _at(0.45 * (1 if i % 2 == 0 else -1), BELT_Y, START_Z + 1.1 - 0.75 * i), 180.0)
		a.express(&"worried", 0.0)
		Worn.put_on(a)
		line.add(a)
	var z: Array = works.get("PRESS_Z")
	for i in z.size():
		line.danger(Rect2(works.global_position.x - 2.0, works.global_position.z + z[i] - DEEP, 4.0, DEEP * 2.0), shut_in.bind(i), func() -> bool: return _bit[i])
	_bit.resize(z.size())
	line.pressed.connect(_on_pressed)
	line.lost.connect(func(p: Node3D) -> void: (p as StageActor).express(&"oh", 0.1))
	line.found.connect(func(p: Node3D) -> void: (p as StageActor).express(&"happy", 0.1))


func end() -> void:
	if state == OFF:
		return
	state = OFF
	_open_up(false)
	works.set("order", [0, 1, 2, 3, 4] as Array[int])
	player.set("speed_mult", 1.0)
	player.set("sprint_on", true)
	line.queue_free()
	line = null


## How long after it bites a press is high enough to go under.
static func open_from() -> float:
	if _open_from < 0.0:
		var f := preload("res://world/rainbow_factory.gd")
		_open_from = 1.2
		while f.face_at(_open_from) < BELT_Y + HEAD:
			_open_from += 0.02
	return _open_from


## Is press `i` down, or on its way up, at any time from `a` to `b` seconds from now?
func shut_in(a: float, b: float, i: int) -> bool:
	var beat: float = works.get("BEAT")
	return shut_between(float(works.get("_t")) - (works.get("order") as Array)[i] * beat, a, b, beat * (works.get("PRESS_Z") as Array).size())


static func shut_between(t: float, a: float, b: float, whole: float) -> bool:
	# Counted from its bite: shut from just before it until it is up again.
	var from := t + a + 0.08
	var into := fposmod(from, whole)
	return into < open_from() + 0.08 or into + (b - a) >= whole


func _physics_process(delta: float) -> void:
	if state != ON:
		return
	var here := player.global_position - works.global_position
	var z: Array = works.get("PRESS_Z")
	for i in z.size():
		var shut := shut_in(0.0, 0.0, i)
		_bit[i] = shut and _shut[i].disabled
		if _bit[i] and absf(here.z - z[i]) < DEEP + 0.35 and absf(here.x) < 2.0:
			_threw_you(i, here.z)
		_shut[i].disabled = not shut
	var fast := bool(player.call("is_sprinting")) and Vector2(player.velocity.x, player.velocity.z).length() > 3.9
	var was := {}
	for p: Dictionary in line.line:
		was[p.node] = (p.node as Node3D).global_position
	# With you at the end they go on past you, into the dark.
	_past = minf(_past + LineScript.TROT * delta, LineScript.GAP * 14.0) if here.z > END_Z - 0.8 else 0.0
	line.tick(delta, Vector3(player.global_position.x, _at(0, BELT_Y, 0).y, player.global_position.z + _past), fast, player.global_position)
	for p: Dictionary in line.line.duplicate():
		if not p.gone:
			_dress(p, (p.node as Node3D).global_position.distance_to(was.get(p.node, p.node.global_position)) / maxf(delta, 0.001), fast)
			if (p.node as Node3D).global_position.z - works.global_position.z > END_Z - 0.3:
				_through(p)
	# You step out yourself, and nopony is still on her way. One who lost you stays: that is up to you.
	if here.z > LEAVE_Z and line.with_you() == 0 or line.line.all(func(p: Dictionary) -> bool: return p.gone):
		state = DONE
		done.emit(out, gone)


## What she looks like doing it.
func _dress(p: Dictionary, speed: float, fast: bool) -> void:
	var a := p.node as StageActor
	var clip: StringName = Steps.of(a).pick(speed, get_physics_process_delta_time(), Steps.WALKS)
	if a.anim != null and a.anim.current_animation != clip:
		a.clip(clip, 0.2)
	var face := &"oh" if fast and not p.lost else &"worried"
	if p.get("face", &"") != face:
		p.face = face
		a.express(face, 0.15)


## Out at the far end: down the hood, into the dark, to wait for you.
func _through(p: Dictionary) -> void:
	line.line.erase(p)
	var a := p.node as StageActor
	out.append(a.id)
	a.express(&"happy", 0.1)
	var tw := a.create_tween()
	tw.tween_property(a, "global_position", a.global_position + Vector3(0, 0, 3.6), 1.0)
	tw.tween_callback(a.queue_free)


func _on_pressed(p: Node3D) -> void:
	var a := p as StageActor
	if crystal and _held(a):
		return
	gone.append(a.id)
	a.visible = false
	PressScript.burst(works, a.global_position + Vector3(0, 0.4, 0), Vector3(0, 0.4, 1 if a.global_position.z > player.global_position.z else -1))
	cam.call("jolt", 0.6)


## THE HOLLOW CRYSTAL (docs/AREA_DEPTH.md 4, world/caves_copy.gd): it holds what the press takes, once. She is out
## in front of it with her color given back, and the crystal is dust.
func _held(a: StageActor) -> bool:
	for q: Dictionary in line.line:
		if q.node != a:
			continue
		crystal = false
		q.gone = false
		q.lost = false
		# Back along the way she came, till she is out from under.
		var z: Array = works.get("PRESS_Z")
		var on := float(q.on)
		for k in 40:
			var at: Vector3 = line.place(on)
			if not z.any(func(m: float) -> bool: return absf(at.z - works.global_position.z - m) < DEEP + 1.2):
				break
			on -= 0.15
		q.on = on
		a.global_position = line.place(on)
		var c := Color(str((preload("res://world/recital.gd").COLORS.get(String(a.id), ["ffd0f0", ""]) as Array)[0]))
		var l := OmniLight3D.new()
		l.light_color = c
		l.light_energy = 6.0
		l.omni_range = 7.0
		add_child(l)
		l.global_position = a.global_position + Vector3.UP * 1.2
		var tw := l.create_tween()
		tw.tween_property(l, "light_energy", 0.0, 1.6)
		tw.tween_callback(l.queue_free)
		var s := AudioStreamPlayer.new()
		s.stream = load("res://assets/audio/scenes/caves/shatter.wav")
		if AudioServer.get_bus_index(&"Effects") >= 0:
			s.bus = &"Effects"
		add_child(s)
		s.finished.connect(s.queue_free)
		s.play()
		a.express(&"gasp", 0.05)
		cam.call("jolt", 0.6)
		if ranch.has_method("_toast"):
			ranch.call("_toast", "The crystal held her color. It's dust now.")
		return true
	return false


## It gets you by the tail, and out you go, the way you were nearest to.
func _threw_you(i: int, z: float) -> void:
	hits += 1
	var mid: float = (works.get("PRESS_Z") as Array)[i]
	var way := 1.0 if z > mid else -1.0
	player.global_position = _at(0, BELT_Y + 0.05, mid + way * (DEEP + 0.65))
	player.velocity = Vector3(0, 3.0, way * 2.5)
	SceneSound.play(ranch, &"bonk", -4.0)
	cam.call("jolt", 0.8)


## By day a press is one solid lump. Tonight there is a way through.
func _open_up(on: bool) -> void:
	if on:
		cam = CamScript.on(self, ranch, player)
	elif cam != null:
		cam.call("off")
		cam = null
	if not on:
		for cs in _were:
			if is_instance_valid(cs):
				cs.disabled = false
		_were = []
		_shut = []
		if _body != null:
			_body.queue_free()
			_body = null
		return
	for cs: CollisionShape3D in (works.get("_body") as Node).get_children():
		var b := cs.shape as BoxShape3D
		if b != null and (b.size.is_equal_approx(Vector3(7.0, 8, 4.0)) or b.size.is_equal_approx(Vector3(3.0, 1.6, 38))):
			cs.disabled = true
			_were.append(cs)
	_body = StaticBody3D.new()
	_body.collision_layer = LayersScript.TERRAIN
	_body.collision_mask = 0
	add_child(_body)
	_box(Vector3(WIDE * 2.0 + 0.6, 1.3, 38.6), Vector3(0, 0.65, 45.3))
	for s: float in [-1.0, 1.0]:
		# The belt's own edge, so nopony steps off it.
		_box(Vector3(0.3, 2.2, 38.6), Vector3(s * (WIDE + 0.45), BELT_Y + 1.0, 45.3))
		for z: float in works.get("PRESS_Z"):
			_box(Vector3(2.0, 8, 4.0), Vector3(s * (WIDE + 1.15), 4, z))
	_box(Vector3(3.6, 3.0, 0.3), Vector3(0, BELT_Y + 1.5, 26.2))
	_box(Vector3(3.6, 3.0, 0.3), Vector3(0, BELT_Y + 1.5, 64.4))
	for z: float in works.get("PRESS_Z"):
		var cs := _box(Vector3(WIDE * 2.0 + 0.6, 6.0, DEEP * 2.0 - 0.2), Vector3(0, BELT_Y + 3.0, z))
		cs.disabled = true
		_shut.append(cs)


func _box(size: Vector3, at: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = at
	_body.add_child(cs)
	return cs
