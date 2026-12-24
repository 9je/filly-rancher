extends MultiMeshInstance3D
## GOBS OF COLOR (world/pump.gd): round drops that fly, fall and lie there a moment, or go along a way to its end (over
## the grass into a pipe, out of a jar into a funnel). All of them, whatever color, are one draw; at rest they cost nothing.

const G := 15.0
const MANY := 130

## (x, z) -> how high the ground is.
var ground := Callable()

var _at := PackedVector3Array()
var _v := PackedVector3Array()
var _life := PackedFloat32Array()
var _size := PackedFloat32Array()
## For one on its way: the way, how long it takes, how long it has been. Empty: it flies.
var _ways: Array[PackedVector3Array] = []
var _secs := PackedFloat32Array()
var _t := PackedFloat32Array()
var _next := 0
var awake := 0


func setup(ground_: Callable) -> void:
	name = "Gobs"
	ground = ground_
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 16
	ball.rings = 8
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = ball
	multimesh.instance_count = MANY
	# (One of the looks systems/shader_warmup.gd has built. An override, so that gray_valley.gd lets it be.)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	# (Paint, not mud: a drop is brighter than what it falls on.)
	m.albedo_color = Color(1.4, 1.4, 1.4)
	m.roughness = 1.0
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-30, -10, -30), Vector3(60, 40, 60))
	_at.resize(MANY)
	_v.resize(MANY)
	_life.resize(MANY)
	_size.resize(MANY)
	_secs.resize(MANY)
	_t.resize(MANY)
	_ways.resize(MANY)
	for i in MANY:
		_hide(i)
	visible = false
	set_process(false)


func _take(c: Color, size: float) -> int:
	var i := _next
	_next = (_next + 1) % MANY
	if _life[i] <= 0.0:
		awake += 1
	_size[i] = size
	_t[i] = 0.0
	multimesh.set_instance_color(i, c)
	visible = true
	set_process(true)
	return i


## One thrown.
func fly(from: Vector3, v: Vector3, c: Color, size := 0.22, secs := 2.4) -> void:
	var i := _take(c, size)
	_ways[i] = PackedVector3Array()
	_at[i] = from
	_v[i] = v
	_life[i] = secs


## One along `way` in `secs`, gone at its end. `wait` seconds before it is seen.
func run(way: PackedVector3Array, secs: float, c: Color, size := 0.22, wait := 0.0) -> int:
	var i := _take(c, size)
	_ways[i] = way
	_secs[i] = secs
	_t[i] = -wait
	_life[i] = 1.0
	return i


func still() -> bool:
	return awake <= 0


func _hide(i: int) -> void:
	multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -40, 0)))


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var home := global_transform.affine_inverse()
	for i in MANY:
		if _life[i] <= 0.0:
			continue
		var p := _at[i]
		var stretch := Vector3.ONE
		if not _ways[i].is_empty():
			_t[i] += dt
			var u := _t[i] / _secs[i]
			if u >= 1.0:
				_life[i] = 0.0
				awake -= 1
				_hide(i)
				continue
			if u < 0.0:
				continue
			p = along(_ways[i], u)
			var s := _size[i] * minf(1.0, minf(u * 9.0, (1.0 - u) * 9.0 + 0.35))
			stretch = Vector3.ONE * s
		else:
			_life[i] -= dt
			if _life[i] <= 0.0:
				awake -= 1
				_hide(i)
				continue
			var v := _v[i]
			var s := _size[i] * minf(1.0, _life[i] * 2.5)
			stretch = Vector3.ONE * s
			if v != Vector3.ZERO:
				v.y -= G * dt
				p += v * dt
				if v.y < 0.0:
					var low := float(ground.call(p.x, p.z)) + 0.03
					if p.y < low:
						p.y = low
						v = Vector3.ZERO
						_life[i] = minf(_life[i], 0.9)
				_v[i] = v
				_at[i] = p
			if v == Vector3.ZERO:
				# A spot of it, on the grass.
				stretch = Vector3(1.7, 0.18, 1.7) * s
		multimesh.set_instance_transform(i, home * Transform3D(Basis.from_scale(stretch), p))
	if awake <= 0:
		visible = false
		set_process(false)


static func along(way: PackedVector3Array, u: float) -> Vector3:
	var f := clampf(u, 0.0, 1.0) * (way.size() - 1)
	var i := mini(int(f), way.size() - 2)
	return way[i].lerp(way[i + 1], f - i) if way.size() > 1 else way[0]
