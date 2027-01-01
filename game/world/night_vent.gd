extends Node3D
## THE NIGHT, THE CHIMNEY (docs/HEIST.md): the room of jars, and the only way out of it.
##
## The presses breathe out through a pipe along the floor, a lump of steam at a time, and it all goes up
## one chimney. A pony on the grate goes with it, if somepony opens the valve just as the lump gets there.
##   E in time: up she goes. Too soon or too late: a small rude noise, and she is still here.
##   Every rude noise is heard. After so many the door comes in, and whoever is still down here stays.
## The lumps come quicker, and some of them stop on the way to think.
## With Dash's cloud waiting over the roof, two can go at once. The cello covers a few of the noises.
## You go last.
##
## Only this room. night_heist.gd calls begin(ids) and hears done(out, left).

signal done(out: Array[StringName], left: Array[StringName])

const Worn := preload("res://world/worn_tag.gd")
const Factory := preload("res://world/rainbow_factory.gd")
const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const BarkScript := preload("res://ui/bark.gd")
const JarScript := preload("res://world/night_jar.gd")

## In the works' own measure: the grate, the valve you stand at, and where the pipe leaves the wall.
const GRATE := Vector3(9.0, 0.0, 75.0)
const VALVE := Vector3(7.4, 0.0, 75.0)
const PIPE_FROM := 4.95
const YOU := Vector3(7.4, 0.05, 73.9)
const REACH := 2.4
## Seconds either side of its arrival.
const EARLY := 0.30
const LATE := 0.26
const SLOWEST := 1.7
const QUICKEST := 0.95
const HEARD := 6
const HEARD_CELLO := 9
## Between one lump and the next.
const REST := 0.75

enum { OFF, ON, BUSY, DONE }

var state := OFF
var ranch: Node3D
var player: CharacterBody3D
var works: Node3D
var queue: Array[StageActor] = []
var out: Array[StringName] = []
var each := 1
var misses := 0
var allowed := HEARD
## The lump: seconds since it left the wall, how long it takes, and how long it stops half way.
var t := 0.0
var takes := SLOWEST
var stops := 0.0
var _rest := 1.2
var _sent := 0
var _lump: MeshInstance3D
var _wheel: Node3D
var jar: Node3D
var _light: OmniLight3D


func setup(ranch_: Node3D, player_: CharacterBody3D, works_: Node3D) -> void:
	name = "NightVent"
	ranch = ranch_
	player = player_
	works = works_
	global_position = works.global_position


func begin(ids: Array[StringName], have: Dictionary) -> void:
	each = 2 if bool(have.get("cloud", false)) else 1
	allowed = HEARD_CELLO if bool(have.get("cello", false)) else HEARD
	_build()
	for i in ids.size():
		var a := StageActor.spawn(self, ids[i], global_position + _place(i))
		a.face(_looks_at(i))
		a.express(&"worried", 0.0)
		Worn.put_on(a)
		queue.append(a)
	_step_up()
	jar = JarScript.new()
	add_child(jar)
	jar.call("setup", ranch, player)
	player.set("sprint_on", false)
	ranch.call("_place_player", global_position + YOU, PI)
	state = ON


func end() -> void:
	state = OFF
	jar.call("end")
	player.set("sprint_on", true)
	for c in get_children():
		c.queue_free()
	queue = []


## Where the i-th of them waits: on the grate, then two and two back toward the door.
func _place(i: int) -> Vector3:
	if i < each:
		return GRATE + Vector3(0.0 if each == 1 else (0.42 if i == 0 else -0.42), 0.1, 0)
	var k := i - each
	return GRATE + Vector3(0.75 * (1.0 if k % 2 == 0 else -1.0) + 0.5, 0, -1.9 - 1.05 * (k / 2))


## The two on the grate look ahead, side by side (turned to the middle of it, each had her head in the other's); the rest look at them.
func _looks_at(i: int) -> Vector3:
	return global_position + (_place(i) + Vector3(0, 0, 4) if i < each else GRATE)


func _step_up() -> void:
	for i in queue.size():
		var a := queue[i]
		var to := global_position + _place(i)
		if a.global_position.distance_to(to) > 0.1:
			a.clip(&"trot")
			a.face(to)
			a.glide([to], clampf(a.global_position.distance_to(to) / 3.6, 0.15, 0.7)).tween_callback(func() -> void:
				a.clip(&"idle")
				a.face(_looks_at(i)))
	for i in mini(each, queue.size()):
		queue[i].express(&"oh", 0.1)


# --- the pipe -------------------------------------------------------------------------------------

## How long the n-th lump takes from the wall, and how long it stands still on its way.
static func lump(n: int) -> Vector2:
	var k := clampf(n / 9.0, 0.0, 1.0)
	return Vector2(lerpf(SLOWEST, QUICKEST, k), [0.0, 0.0, 0.0, 0.7, 0.0, 0.45, 0.9][n % 7] if n > 2 else 0.0)


## Where it is along the pipe, 0 at the wall and 1 at the valve, `s` seconds after it set out.
static func where(s: float, l: Vector2) -> float:
	var half := l.x * 0.55
	if s < half:
		return 0.55 * s / half
	if s < half + l.y:
		return 0.55
	return 0.55 + 0.45 * (s - half - l.y) / (l.x - half)


static func in_time(s: float, l: Vector2) -> bool:
	var off := s - (l.x + l.y)
	return off > -EARLY and off < LATE


func _physics_process(delta: float) -> void:
	if state != ON:
		return
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			t = 0.0
			var l := lump(_sent)
			takes = l.x
			stops = l.y
			_sent += 1
			_snd("res://assets/audio/scenes/strays/groan.wav", Vector3(PIPE_FROM, 0.4, VALVE.z), -8.0, 1.5)
		_lump.visible = false
		return
	t += delta
	var k := where(t, Vector2(takes, stops))
	_lump.visible = k < 1.1
	_lump.position = Vector3(lerpf(PIPE_FROM, VALVE.x, minf(k, 1.0)), 0.32, VALVE.z)
	# It shivers where it stands, and swells as it comes.
	var fat := 0.9 + 0.35 * k + 0.06 * sin(t * 40.0) * float(stops > 0.0 and absf(k - 0.55) < 0.01)
	_lump.scale = Vector3(1.15, 1.0, 1.0) * fat
	_light.light_energy = 0.3 + 0.8 * smoothstep(0.75, 1.0, k)
	if t > takes + stops + LATE:
		# Nopony opened it. It goes round again by itself, and that is not heard.
		_rest = REST


# --- E -----------------------------------------------------------------------------------------------

func offer(p: Vector3) -> String:
	if state != ON:
		return ""
	var q := p - global_position - VALVE
	if Vector2(q.x, q.z).length() < REACH:
		return "open it"
	return str(jar.call("offer", p))


func use() -> bool:
	var what := offer(player.global_position)
	if what == "take her":
		return bool(jar.call("use"))
	if what == "" or _rest > 0.0:
		return false
	_wheel.create_tween().tween_property(_wheel, "rotation:x", _wheel.rotation.x + PI, 0.25)
	var good := in_time(t, Vector2(takes, stops))
	_rest = REST
	if not good:
		_rude()
	elif queue.is_empty():
		_you()
	else:
		_up()
	return true


func _up() -> void:
	_snd("res://assets/audio/scenes/strays/pop.wav", GRATE, 6.0, 0.8 + 0.03 * out.size())
	_steam(1.0)
	for i in mini(each, queue.size()):
		var a: StageActor = queue.pop_front()
		out.append(a.id)
		a.stop()
		a.express(&"laugh", 0.05)
		a.clip(&"hop")
		var tw := a.create_tween().set_parallel()
		tw.tween_property(a, "global_position:y", global_position.y + 9.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(a, "rotation:y", a.rotation.y + TAU * 1.5, 0.7)
		tw.chain().tween_callback(a.queue_free)
	_step_up()


func _rude() -> void:
	misses += 1
	_snd("res://assets/audio/scenes/strays/creak.wav", GRATE, 4.0, 0.6)
	_steam(0.25)
	if not queue.is_empty():
		var a := queue[0]
		var y := a.global_position.y
		var tw := a.create_tween()
		tw.tween_property(a, "global_position:y", y + 0.7, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(a, "global_position:y", y, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		BarkScript.pop(a, ["Was that it?", "Pardon me.", "It tickles!", "Again?"][misses % 4], 1.2)
	if misses >= allowed:
		_door()
	elif misses == allowed - 2:
		_knock()


## They have heard you. This is the last warning.
func _knock() -> void:
	for i in 3:
		create_tween().tween_callback(func() -> void: _snd("res://assets/audio/scenes/strays/knock.wav", Vector3(9.0, 1.2, 68.3), 8.0)).set_delay(0.3 * i)
	for a in queue:
		a.express(&"oh", 0.1)


func _door() -> void:
	state = BUSY
	_snd("res://assets/audio/scenes/strays/slam.wav", Vector3(9.0, 1.2, 68.3), 8.0)
	await get_tree().create_timer(1.0, false).timeout
	if state == BUSY:
		_finish()


## A bigger one, for you.
func _you() -> void:
	state = BUSY
	_steam(1.4)
	_snd("res://assets/audio/scenes/strays/pop.wav", GRATE, 8.0, 0.6)
	player.velocity = Vector3.ZERO
	var tw := player.create_tween()
	tw.tween_property(player, "global_position", global_position + GRATE + Vector3(0, 0.4, 0), 0.15)
	tw.tween_property(player, "global_position:y", global_position.y + 5.5, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	_finish()


func _finish() -> void:
	state = DONE
	var left: Array[StringName] = []
	for a in queue:
		left.append(a.id)
	done.emit(out, left)


# --- what it is made of ----------------------------------------------------------------------------

func _build() -> void:
	works.call("build")
	var pour := Factory.Pour.new()
	pour.box("gun", Vector3(2.3, 0.1, 1.9), GRATE + Vector3(0, 0.03, 0))
	for i in 7:
		pour.box("gun_l", Vector3(0.1, 0.06, 1.8), GRATE + Vector3(-0.9 + 0.3 * i, 0.1, 0))
	# The pipe over the floor, and collars on it.
	var long := GRATE.x - 1.0 - PIPE_FROM
	pour.box("sun_d", Vector3(long, 0.34, 0.34), Vector3(PIPE_FROM + long * 0.5, 0.32, VALVE.z))
	for x: float in [PIPE_FROM + 0.1, 6.2, 8.0]:
		pour.box("sun", Vector3(0.14, 0.5, 0.5), Vector3(x, 0.32, VALVE.z))
	pour.box("gun_l", Vector3(0.12, 0.8, 0.12), VALVE + Vector3(0, 0.8, 0))
	pour.stand(self, "Pipe")
	_wheel = Node3D.new()
	add_child(_wheel)
	_wheel.position = VALVE + Vector3(0, 1.25, 0)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.2
	tor.outer_radius = 0.32
	ring.mesh = tor
	ring.material_override = _plain(Color(0.9, 0.16, 0.16), 0.0)
	ring.rotation.z = PI * 0.5
	_wheel.add_child(ring)
	_lump = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.36
	ball.height = 0.72
	_lump.mesh = ball
	_lump.material_override = _plain(Color(1.0, 0.55, 0.2), 0.6)
	_lump.visible = false
	add_child(_lump)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.7, 0.35)
	_light.omni_range = 4.5
	_light.light_energy = 0.3
	add_child(_light)
	_light.position = VALVE + Vector3(0.6, 1.6, 0)
	# The chimney's mouth, over the grate.
	pour = Factory.Pour.new()
	for s: float in [-1.0, 1.0]:
		pour.box("gun", Vector3(0.2, 1.6, 2.4), GRATE + Vector3(s * 1.2, 6.8, 0))
		pour.box("gun", Vector3(2.4, 1.6, 0.2), GRATE + Vector3(0, 6.8, s * 1.2))
	pour.box("black", Vector3(2.2, 0.1, 2.2), GRATE + Vector3(0, 7.5, 0))
	pour.stand(self, "Chimney")


static func _plain(c: Color, glow: float) -> Material:
	var src := StandardMaterial3D.new()
	src.albedo_color = c
	if glow > 0.0:
		src.emission_enabled = true
		src.emission = c
		src.emission_energy_multiplier = glow
	return ToonStyler.to_toon(src, ToonStyler.PRESETS[&"prop"])


func _steam(much: float) -> void:
	for i in int(4 + 8 * much):
		var s := Sprite3D.new()
		s.texture = GroundCue.picture(&"puff")
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.pixel_size = 0.009
		s.modulate = (Factory.COLORS[i % 6] as Color).lerp(Color.WHITE, 0.55)
		add_child(s)
		s.position = GRATE + Vector3(randf_range(-0.7, 0.7), 0.2, randf_range(-0.6, 0.6))
		var tw := s.create_tween().set_parallel()
		tw.tween_property(s, "position:y", 1.0 + 7.0 * much, 0.8 + randf() * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "modulate:a", 0.0, 1.1)
		tw.chain().tween_callback(s.queue_free)


func _snd(path: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	var s := AudioStreamPlayer3D.new()
	s.stream = load(path)
	s.volume_db = db
	s.pitch_scale = pitch
	s.unit_size = 10.0
	s.max_distance = 60.0
	if AudioServer.get_bus_index(&"Effects") >= 0:
		s.bus = &"Effects"
	add_child(s)
	s.position = at
	s.finished.connect(s.queue_free)
	s.play()
