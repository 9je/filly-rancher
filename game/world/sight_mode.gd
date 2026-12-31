extends Node3D
## WHAT THE TWO OTHER WAYS INTO THE FACTORY SHARE (world/sight_invited.gd, world/sight_broke_in.gd):
## first_sight.gd's own hooks, empty, and a small box of tools: somepony who walks where she is sent, a
## thing put down, a sound, confetti.

const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")
const NpcScript := preload("res://actors/npc/npc.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const Ways := preload("res://world/sight_ways.gd")
const SND := "res://assets/audio/scenes/"

## first_sight.gd, which has the place, her, her jar and the Mayor's office.
var fs: Node3D
var ranch: Node3D
var player: CharacterBody3D
## What it has put into the factory, and what stands outside.
var _in: Node3D
var _out: Node3D
var _marker: Marker3D


# --- first_sight.gd asks -------------------------------------------------------------------------

func tick(_phase: int, _day: int) -> void:
	pass


## The word for E where you stand, or "".
func offer(_p: Vector3) -> String:
	return ""


func use(_what: String) -> void:
	pass


## You are in.
func entered() -> void:
	pass


## You are out again, and everything in there can go.
func left() -> void:
	if _in != null:
		_in.queue_free()
		_in = null


## Outside: is the way in open?
func outside(_on: bool) -> void:
	pass


## Where you come out.
func door() -> Transform3D:
	return fs._door()


func lead() -> Node3D:
	return _marker


## Every frame in there; `q` is where you are, in the factory's own measure.
func frame(_delta: float, _q: Vector3) -> void:
	pass


## The Mayor's five lines over tea.
func tea(words: Array) -> Array:
	return words


func bye() -> String:
	return "Same time tomorrow, dear!"


# --- the tools -----------------------------------------------------------------------------------

func w(x: float, y: float, z: float) -> Vector3:
	return fs._w(x, y, z)


func cin() -> Cinematic:
	return Cinematic.shared(get_tree())


func later(secs: float, f: Callable) -> void:
	fs._later(secs, f)


func wait(secs: float) -> void:
	await get_tree().create_timer(secs, false).timeout


## A thing, put down: on `on`, in its own measure.
func put(on: Node3D, id: StringName, at: Vector3, yaw := 0.0, s := 1.0) -> Node3D:
	var n := GameProps.make(id)
	on.add_child(n)
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * s
	return n


func lamp(on: Node3D, at: Vector3, c: Color, reach: float, energy: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = reach
	l.light_energy = energy
	l.shadow_enabled = false
	on.add_child(l)
	l.position = at
	return l


## Something she cannot walk through.
func block(on: Node3D, size: Vector3, at: Vector3, yaw := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	b.add_child(cs)
	on.add_child(b)
	b.position = at
	b.rotation.y = yaw
	return b


## A sound from somewhere (or, at Vector3.INF, from everywhere).
func snd(path: String, at := Vector3.INF, db := 0.0, pitch := 1.0) -> Node:
	var stream := load(SND + path) as AudioStream
	var bus := &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	if at == Vector3.INF:
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.volume_db = db
		p.pitch_scale = pitch
		p.bus = bus
		add_child(p)
		p.finished.connect(p.queue_free)
		p.play()
		return p
	var q := AudioStreamPlayer3D.new()
	q.stream = stream
	q.volume_db = db
	q.pitch_scale = pitch
	q.unit_size = 9.0
	q.max_distance = 70.0
	q.bus = bus
	add_child(q)
	q.global_position = at
	q.finished.connect(q.queue_free)
	q.play()
	return q


func say(over: Node3D, text: String, secs := 2.6) -> void:
	if over != null and is_instance_valid(over):
		BarkScript.pop(over, text, secs)


# --- somepony of the town, who stands where she is put ---------------------------------------------

func townspony(id: StringName, at: Vector3) -> Npc:
	var n: Npc
	if id == &"mayor":
		n = MayorIntroScript.make_mayor(fs, at, null)
	else:
		n = NpcScript.new()
		n.name = "Npc_%s" % id
		fs.add_child(n)
		n.remove_from_group(NpcScript.GROUP)
		n.setup(load("res://data/characters/%s.tres" % id) as CharacterDef)
		n.character_id = id
	n.set_physics_process(false)
	n.global_position = at
	return n


## Out of sight, and out of the way: an unseen Mayor stood solid on her own stairs (2026-12-23).
static func gone(n: Npc) -> void:
	n.visible = false
	n.collision_layer = 0


static func body_of(n: Npc) -> Node3D:
	var v := n.get_node_or_null(^"Visuals") as Node3D
	return v if v != null else n


static func yaw_to(from: Vector3, to: Vector3) -> float:
	return atan2(-(to.x - from.x), -(to.z - from.z))


func turn(n: Npc, to: Vector3, secs := 0.0) -> void:
	if n == null or not is_instance_valid(n):
		return
	var b := body_of(n)
	n.rotation.y = 0.0
	var from := b.rotation.y
	var yaw := from + wrapf(yaw_to(n.global_position, to) - from, -PI, PI)
	n.set("_yaw", yaw)
	if secs <= 0.0:
		b.rotation.y = yaw
	else:
		b.create_tween().tween_property(b, "rotation:y", yaw, secs).set_trans(Tween.TRANS_SINE)


func clip(n: Npc, id: StringName, blend := 0.2, speed := 1.0) -> void:
	var a := n.get_animation_player() if n != null and is_instance_valid(n) else null
	if a != null and a.has_animation(id):
		a.speed_scale = speed
		if a.current_animation != id:
			a.play(id, blend)


## Off she goes, through `points`, and stands. The tween she walks on.
func walk(n: Npc, points: Array, speed := 1.7) -> Tween:
	halt(n)
	var tw := n.create_tween()
	n.set_meta(&"walk", tw)
	clip(n, &"walk", 0.2, speed / Gait.WALK_CLIP_SPEED)
	var from := n.global_position
	for p: Vector3 in points:
		tw.tween_callback(func() -> void: turn(n, p, 0.25))
		tw.tween_property(n, "global_position", p, maxf(from.distance_to(p) / speed, 0.05))
		from = p
	tw.tween_callback(func() -> void: clip(n, &"idle"))
	return tw


func halt(n: Npc) -> void:
	var tw: Variant = n.get_meta(&"walk") if n.has_meta(&"walk") else null
	if tw is Tween and (tw as Tween).is_valid():
		(tw as Tween).kill()
	clip(n, &"idle")


# --- confetti --------------------------------------------------------------------------------------

const PAPER: Array[Color] = [Color(0.96, 0.25, 0.3), Color(1.0, 0.82, 0.25), Color(0.35, 0.8, 0.75), Color(1.0, 0.56, 0.75), Color(0.6, 0.45, 0.9), Color(1, 1, 1)]


## A cloud of paper out of a cannon's mouth. `on`'s own measure; `rain` lets it down slowly from above.
func confetti(on: Node3D, at: Vector3, dir: Vector3, n := 140, speed := 9.0, rain := false) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.direction = dir.normalized()
	m.spread = 24.0
	m.initial_velocity_min = speed * 0.45
	m.initial_velocity_max = speed
	m.gravity = Vector3(0, -2.6, 0)
	m.damping_min = 2.0
	m.damping_max = 4.0
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.angular_velocity_min = -260.0
	m.angular_velocity_max = 260.0
	m.scale_min = 0.7
	m.scale_max = 1.4
	if rain:
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(3.0, 0.3, 3.0)
		m.direction = Vector3.DOWN
		m.initial_velocity_min = 0.2
		m.initial_velocity_max = 0.8
		m.gravity = Vector3(0, -0.9, 0)
		m.damping_min = 0.0
		m.damping_max = 0.2
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array(range(PAPER.size()).map(func(i: int) -> float: return float(i) / PAPER.size()))
	g.colors = PackedColorArray(PAPER)
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_initial_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.13, 0.075)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	q.material = mat
	p.draw_pass_1 = q
	p.amount = n
	p.lifetime = 6.0 if rain else 3.4
	p.one_shot = true
	p.explosiveness = 0.55 if rain else 0.95
	p.visibility_aabb = AABB(Vector3(-14, -10, -14), Vector3(28, 24, 28))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(p)
	p.position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p
