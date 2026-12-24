extends Node3D
## THE WATER GOING UP in world/hurricane.gd: a tornado of lake water that the pegasi fly up (shaders/hurricane_spout), the foam
## and spray round it in one MultiMesh (shaders/hurricane_spray), and what it has picked up: barrels, crates, hay, and
## ducks, who sit in it as they sit on the lake. Three draws and a dozen props.
## It turns one way (angles grow less); you fly the other.

const GameProps := preload("res://world/game_props.gd")
const SPOUT := preload("res://shaders/hurricane_spout.gdshader")
const SPRAY := preload("res://shaders/hurricane_spray.gdshader")

const TALL := 34.0
const FOOT := 2.2
const WIDE := 10.0
const ROUND := 44
const RINGS := 40
const BLOTS := 260
## What goes round in it: prop, height, metres from the funnel, size, and whether it hurts.
const LOOSE: Array = [[&"imp_duck", 9.0, 2.6, 2.4, false], [&"imp_duck", 9.7, 3.1, 1.6, false], [&"imp_duck", 10.3, 3.6, 1.6, false],
	[&"barrel", 14.0, 1.6, 1.3, false], [&"crate", 20.0, 1.4, 1.4, false], [&"ursa_hay", 26.0, 2.0, 0.8, false]]
const TURN := 0.55

var t := 0.0
var body := 1.0: set = _set_body
var gust := 0.0
var _skin: ShaderMaterial
var _foam: ShaderMaterial
var _loose: Array[Node3D] = []


static func make() -> Node3D:
	var s := (load("res://world/hurricane_spout.gd") as GDScript).new() as Node3D
	s.name = "Spout"
	return s


## How far it leans at `h` (0 at the water, 1 at the top): the shaders do the same sum.
func axis(h: float) -> Vector2:
	return Vector2(sin(t * 0.7 - h * 2.2), cos(t * 0.55 - h * 1.8)) * h * h * 2.4


## Its middle and how thick it is, so many metres up.
func middle(up: float) -> Vector3:
	var a := axis(clampf(up / TALL, 0.0, 1.0))
	return global_position + Vector3(a.x, up, a.y)


func thick(up: float) -> float:
	return radius(up / TALL) * lerpf(0.35, 1.0, body)


static func radius(h: float) -> float:
	return FOOT + (WIDE - FOOT) * pow(clampf(h, 0.0, 1.0), 1.45)


func _ready() -> void:
	_skin = ShaderMaterial.new()
	_skin.shader = SPOUT
	var mi := MeshInstance3D.new()
	mi.mesh = _funnel()
	mi.material_override = _skin
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-30, 0, -30), Vector3(60, TALL + 2.0, 60))
	add_child(mi)
	_foam = ShaderMaterial.new()
	_foam.shader = SPRAY
	_foam.set_shader_parameter("tall", TALL)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = BLOTS
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in BLOTS:
		var low := i % 5 < 3
		var h := rng.randf_range(0.0, 0.06) if low else rng.randf_range(0.1, 0.95)
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), h, radius(h) + (rng.randf_range(0.2, 2.4) if low else rng.randf_range(0.4, 3.5)),
			rng.randf_range(0.7, 1.7) if low else rng.randf_range(0.18, 0.5)))
	var spray := MultiMeshInstance3D.new()
	spray.multimesh = mm
	spray.material_override = _foam
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.custom_aabb = AABB(Vector3(-18, -1, -18), Vector3(36, TALL + 4.0, 36))
	add_child(spray)
	_set_body(body)


static func _funnel() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for j in RINGS + 1:
		var h := float(j) / RINGS
		for i in ROUND + 1:
			var a := TAU * i / ROUND
			v.append(Vector3(cos(a) * radius(h), h * TALL, sin(a) * radius(h)))
			uv.append(Vector2(float(i) / ROUND, h))
	for j in RINGS:
		for i in ROUND:
			var k := j * (ROUND + 1) + i
			ix.append_array([k, k + 1, k + ROUND + 1, k + 1, k + ROUND + 2, k + ROUND + 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## One more of what goes round in it, a call; true when it is all there.
func load_up() -> bool:
	if _loose.size() >= LOOSE.size():
		return true
	var l: Array = LOOSE[_loose.size()]
	var n := GameProps.make(l[0])
	add_child(n)
	n.scale = Vector3.ONE * float(l[3])
	_loose.append(n)
	return false


func _set_body(k: float) -> void:
	body = k
	if _skin != null:
		_skin.set_shader_parameter("body", k)
		_foam.set_shader_parameter("much", lerpf(0.25, 1.0, k))


func grow(k: float) -> void:
	_skin.set_shader_parameter("grown", k)


## How much of it is not the color of water.
func tint(k: float) -> void:
	_skin.set_shader_parameter("tint", k)


func turn(delta: float) -> void:
	t += delta
	_skin.set_shader_parameter("t", t)
	_foam.set_shader_parameter("t", t)
	_foam.set_shader_parameter("gust", gust)
	for i in _loose.size():
		var n := _loose[i]
		if not is_instance_valid(n) or not n.visible:
			continue
		var l: Array = LOOSE[i]
		var up := float(l[1]) + 0.5 * sin(t * 1.3 + i)
		var a := -t * TURN - (0.32 * i if i < 3 else 1.7 * i)
		var m := middle(up)
		var r := thick(up) + float(l[2])
		n.global_position = m + Vector3(cos(a) * r, 0, sin(a) * r)
		# (The ducks face the way they go, and do not mind.)
		n.rotation = Vector3(0, -a, 0) if i < 3 else Vector3(t * 1.7 + i, t * 1.1, i)


func ducks() -> Array[Node3D]:
	return _loose.slice(0, 3)
