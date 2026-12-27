extends Node3D
## ONE QUARRAY EEL (world/ghastly_gorge.gd). It stands at its hole and faces out along +z; `out` is how many meters of it there
## are in the open. The model is one straight mesh (props_gorge.py gg_eel): its bones are made here, by where each corner lies
## along it, so it goes in and out like a thing that has a spine.
##
## ITS TIME: eyes in the dark and grit coming down (WARN), out in a sixth of a second (LUNGE), a snap or two (HOLD), back
## in (BACK), and nothing (the rest of its round). The warning is never shorter, for nopony.

const GameProps := preload("res://world/game_props.gd")

const WARN := 1.2
const LUNGE := 0.17
const HOLD := 0.75
const BACK := 0.75
## Hoof room between it and you, either side of its middle.
const THICK := 1.15
const FULL := 11.6
const BONES := 9
const FIRST := 0.4
const APART := 1.35
## Its head, when only its eyes are to be seen.
const PEEK := -0.7
const GONE := -5.5

static var _mesh: ArrayMesh
static var _skin: Skin
static var _parts := {}

var size := 1.0
## Its round: how long, and where in it it starts.
var round_s := 4.4
var phase := 0.0
var reach := FULL
var out := GONE
var jaw := 0.0
var state := &"in"
## Who hears it: (id, at, db).
var snd := Callable()
var asleep := false
var _sk: Skeleton3D
var _body: MeshInstance3D
var _jaw: Node3D
var _head: Node3D
var _dust: CPUParticles3D
## Two eyes in the dark, before the rest of it.
var _stare: Node3D
var _t := 0.0
var _snapped := 0
var _was := &"in"


static func _make() -> void:
	if _mesh != null:
		return
	var src := GameProps.make(&"gg_eel")
	for id: String in ["Body", "Jaw", "Eyes"]:
		var mi := src.find_child(id, true, false) as MeshInstance3D
		_parts[id] = [mi.mesh, mi.get_surface_override_material(0), mi.position]
	var body: Mesh = _parts["Body"][0]
	_mesh = ArrayMesh.new()
	for s in body.get_surface_count():
		var arr := body.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(vs.size() * 4)
		weights.resize(vs.size() * 4)
		for i in vs.size():
			var k := clampf((vs[i].z - FIRST) / APART - 0.5, 0.0, BONES - 1.0)
			# The head is one piece.
			if vs[i].z > 8.4:
				k = BONES - 1.0
			var a := int(k)
			bones[i * 4] = a
			bones[i * 4 + 1] = mini(a + 1, BONES - 1)
			weights[i * 4] = 1.0 - (k - a)
			weights[i * 4 + 1] = k - a
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = weights
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_skin = Skin.new()
	for i in BONES:
		_skin.add_bind(i, Transform3D(Basis.IDENTITY, Vector3(0, 0, -bone_z(i))))
	src.free()


## Asleep her sail lies down (she is run over): a mesh of her own.
var _folded := false
func fold() -> void:
	if _folded:
		return
	_folded = true
	var low := ArrayMesh.new()
	for s in _mesh.get_surface_count():
		var arr := _mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in vs.size():
			if absf(vs[i].x) < 0.08 and vs[i].y > 0.95 and vs[i].z < 8.4:
				vs[i].y = 0.95 + (vs[i].y - 0.95) * 0.14
		arr[Mesh.ARRAY_VERTEX] = vs
		low.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_body.mesh = low


static func bone_z(i: int) -> float:
	return FIRST + APART * i if i < BONES - 1 else 8.4


func _ready() -> void:
	_make()
	_sk = Skeleton3D.new()
	add_child(_sk)
	for i in BONES:
		_sk.add_bone("b%d" % i)
		if i > 0:
			_sk.set_bone_parent(i, i - 1)
		_sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, Vector3(0, 0, bone_z(i) - (bone_z(i - 1) if i > 0 else 0.0))))
		_sk.set_bone_pose_position(i, _sk.get_bone_rest(i).origin)
	var mi := MeshInstance3D.new()
	_body = mi
	mi.mesh = _mesh
	mi.skin = _skin
	mi.set_surface_override_material(0, _parts["Body"][1])
	mi.extra_cull_margin = 3.0
	_sk.add_child(mi)
	mi.skeleton = NodePath("..")
	var at := BoneAttachment3D.new()
	at.bone_name = "b%d" % (BONES - 1)
	_sk.add_child(at)
	_head = Node3D.new()
	at.add_child(_head)
	_head.position = Vector3(0, 0, -8.4)
	for id: String in ["Jaw", "Eyes"]:
		var p := MeshInstance3D.new()
		p.mesh = _parts[id][0]
		p.set_surface_override_material(0, _parts[id][1])
		p.position = _parts[id][2]
		_head.add_child(p)
		if id == "Jaw":
			_jaw = p
	_stare = GameProps.make(&"gg_eyes")
	add_child(_stare)
	_stare.scale = Vector3.ONE * 0.82
	_stare.visible = false
	_dust = _grit()
	add_child(_dust)
	_dust.position = Vector3(0, 1.9 * size, 0.3)
	scale = Vector3.ONE * size
	pose()


static func _grit() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.12, 0.09, 0.1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.42, 0.45, 0.50)
	b.material = m
	p.mesh = b
	p.emitting = false
	p.amount = 22
	p.lifetime = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.4, 0.2, 0.5)
	p.direction = Vector3(0, -0.2, 1)
	p.spread = 30.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.6
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.6
	p.angle_max = 360.0
	return p


## Where it is in its round at `t` seconds: [state, 0 to 1 through it].
func at_time(t: float) -> Array:
	var u := fposmod(t + phase, round_s)
	if u < WARN:
		return [&"warn", u / WARN]
	u -= WARN
	if u < LUNGE:
		return [&"lunge", u / LUNGE]
	u -= LUNGE
	if u < HOLD:
		return [&"hold", u / HOLD]
	u -= HOLD
	if u < BACK:
		return [&"back", u / BACK]
	return [&"in", (u - BACK) / maxf(0.01, round_s - WARN - LUNGE - HOLD - BACK)]


## One tick of its round.
func run(t: float) -> void:
	_t = t
	var s := at_time(t)
	state = s[0]
	var k: float = s[1]
	match state:
		&"warn":
			out = lerpf(GONE, PEEK, smoothstep(0.0, 0.35, k)) - 0.35 * smoothstep(0.75, 1.0, k)
			jaw = 0.12 + 0.1 * sin(t * 9.0)
		&"lunge":
			out = lerpf(PEEK - 0.35, reach, 1.0 - pow(1.0 - k, 2.2))
			jaw = 1.0
		&"hold":
			out = reach + 0.25 * sin(k * 14.0) * (1.0 - k)
			jaw = 0.75 * absf(cos(k * PI * 1.5))
		&"back":
			out = lerpf(reach, GONE, smoothstep(0.0, 1.0, k))
			jaw = 0.1
		_:
			out = GONE
	if state != _was:
		_heard()
	_was = state
	pose()


func _heard() -> void:
	match state:
		&"warn":
			_dust.restart()
			_dust.emitting = true
			_say("rumble", -4.0)
		&"lunge":
			_say("lunge_%d" % (1 + randi() % 3), 2.0)
		&"hold":
			_say("snap_%d" % (1 + randi() % 3), 1.0)
		&"in":
			_dust.emitting = false


func _say(id: String, db := 0.0) -> void:
	if snd.is_valid():
		snd.call(id, global_position, db)


## Put it as `out`, `jaw` and the time say.
func pose() -> void:
	_sk.visible = out > GONE + 0.05 and not _round_the_lens()
	_stare.visible = state == &"warn" and out > PEEK - 2.0
	if _stare.visible:
		# They open, they find you, they blink once.
		var k: float = at_time(_t)[1]
		var open := smoothstep(0.10, 0.22, k) * (1.0 - smoothstep(0.46, 0.50, k) + smoothstep(0.52, 0.56, k))
		_stare.scale = Vector3(0.82, 0.82 * maxf(0.04, open), 0.82) * (1.0 + 0.25 * smoothstep(0.6, 1.0, k))
		_stare.position = Vector3(0.05 * sin(_t * 9.0), 0.1, 0.0)
	if not _sk.visible:
		return
	_sk.position = Vector3(0, 0, out - 11.6)
	var free := clampf(out / FULL, 0.0, 1.0)
	for i in BONES:
		# A wave that runs up it, and only what is in the open moves.
		var open := clampf((bone_z(i) + out - 11.6) / 3.0, 0.0, 1.0)
		var a := sin(_t * 5.0 - i * 0.85) * 0.055 * open
		var b := cos(_t * 3.7 - i * 0.7) * 0.03 * open - 0.012 * free
		if i == BONES - 1:
			a *= -1.6
			b *= -1.4
		_sk.set_bone_pose_rotation(i, Quaternion(Vector3.UP, a) * Quaternion(Vector3.RIGHT, b))
	_jaw.rotation.x = 0.62 * jaw - 0.04


## The lens comes along behind you: it never looks out from inside one of them.
func _round_the_lens() -> bool:
	if asleep or Cinematic.is_playing() or not is_inside_tree():
		return false
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var l := global_transform.affine_inverse() * cam.global_position
	return absf(l.x) < 1.7 and l.y > -2.0 and l.y < 3.2 and l.z > -1.0 and l.z < out + 1.0


## Is `p` (in its own measure, hooves) in the way of it?
func hits(p: Vector3) -> bool:
	var l := global_transform.affine_inverse() * p
	return state in [&"lunge", &"hold"] and absf(l.x) < THICK and l.z > 0.0 and l.z < out + 0.5 and l.y > -2.6 and l.y < 1.4


## Where somepony is held in its mouth.
func mouth() -> Vector3:
	return _head.global_transform * Vector3(0, -0.45, 10.6)
