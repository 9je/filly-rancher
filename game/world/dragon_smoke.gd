extends MultiMeshInstance3D
## HIS SMOKE: round puffs, a curl in each (shaders/smoke_puff.gdshader). As something that comes out of his nose (puff()), and as
## the lid that lies over all of the valley (lid()). One draw call each, nothing alive in it but this.

const SHADER := preload("res://shaders/smoke_puff.gdshader")
const MANY := 260

static var _mat: ShaderMaterial
static var _ball: SphereMesh

var _p: Array[Dictionary] = []
var _next := 0
var _t := 0.0
var _lies: PackedVector3Array
var _wide: PackedFloat32Array
var _turn := 0
var _dull: StandardMaterial3D
## 1 it lies there, 0 it has blown away (to +x).
var there := 1.0


static func look() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
	return _mat


static func ball() -> SphereMesh:
	if _ball == null:
		_ball = SphereMesh.new()
		_ball.radius = 1.0
		_ball.height = 2.0
		_ball.radial_segments = 24
		_ball.rings = 11
	return _ball


func _start(many: int) -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = look()
	# (systems/render_budget.gd counts from the middle of a node, and this one's is not where its puffs are: he had no smoke at all.)
	set_meta(&"budget_skip", true)
	# (Each puff is set anew every drawn frame: between two ticks of the clock there is nothing to make up, and it drew none of them.)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var m := MultiMesh.new()
	m.physics_interpolation_quality = MultiMesh.INTERP_QUALITY_FAST
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = ball()
	m.instance_count = many
	multimesh = m
	custom_aabb = AABB(Vector3(-6000, -600, -6000), Vector3(12000, 1800, 12000))
	for i in many:
		m.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))


static func breath() -> MultiMeshInstance3D:
	var s := (load("res://world/dragon_smoke.gd") as GDScript).new() as MultiMeshInstance3D
	s.name = "Smoke"
	s.top_level = true
	s.call("_start", MANY)
	return s


## A lid of it, `half` wide to each side, at y 0 of this node. Its under side hangs in lumps, as the show's does.
static func lid(half: float, gap := 24.0, open := Vector2.INF, hole := 0.0) -> MultiMeshInstance3D:
	var s := (load("res://world/dragon_smoke.gd") as GDScript).new() as MultiMeshInstance3D
	s.name = "SmokeLid"
	var at := PackedVector3Array()
	var wide := PackedFloat32Array()
	var dice := RandomNumberGenerator.new()
	dice.seed = 77
	var n := int(half / gap)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var p := Vector3((i + 0.5 * (j % 2)) * gap + dice.randf_range(-0.3, 0.3) * gap, dice.randf_range(-3.0, 5.0), j * gap * 0.9 + dice.randf_range(-0.3, 0.3) * gap)
			if Vector2(p.x, p.z).length() > half or open != Vector2.INF and Vector2(p.x, p.z).distance_to(open) < hole:
				continue
			at.append(p)
			wide.append(gap * dice.randf_range(0.72, 1.12))
	s.call("_start", at.size())
	# (What the sky would show through between them.)
	var top := MeshInstance3D.new()
	top.name = "Top"
	var flat := PlaneMesh.new()
	flat.size = Vector2(half, half) * 2.0
	flat.flip_faces = true
	top.mesh = flat
	var dull := StandardMaterial3D.new()
	dull.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dull.disable_fog = true
	dull.albedo_color = Color(0.225, 0.228, 0.242)
	s.set("_dull", dull)
	top.material_override = dull
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(top)
	top.position.y = 3.0
	s.set("_lies", at)
	s.set("_wide", wide)
	for i in at.size():
		s.call("_lay", i)
	return s


func _lay(i: int) -> void:
	var away := 1.0 - there
	var p := _lies[i] + Vector3(5.0 * sin(_t * 0.045 + i * 0.7) + away * (260.0 + 3.0 * (i % 40)), 1.6 * sin(_t * 0.11 + i * 1.9) + away * 30.0, 4.0 * cos(_t * 0.038 + i * 1.3))
	var w := _wide[i] * maxf(0.001, 1.0 - away * away)
	multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(w, w * 0.42, w * 0.9)), p))


## Out of him: from there, that way, that big at its biggest, for so long.
func puff(at: Vector3, way: Vector3, size := 1.2, secs := 2.2, rise := 1.4) -> void:
	if _p.size() < multimesh.instance_count:
		_p.append({})
		_next = _p.size() - 1
	else:
		_next = (_next + 1) % _p.size()
	_p[_next] = {"at": at, "v": way, "s": size, "t": 0.0, "long": secs, "rise": rise, "sq": 0.62 + 0.3 * fposmod(_next * 0.618, 1.0)}
	set_process(true)


## The thin line over a pipe: the next lump of it (one each LINE seconds), and all of it at once as if it had long stood there.
const LINE := 0.15

func thread(at: Vector3) -> void:
	puff(at + Vector3(0.09 * sin(_next * 0.9), 0, 0.09 * cos(_next * 1.3)), Vector3(0, 2.0, 0), 1.0, 10.0, 3.2)


func stood(at: Vector3) -> void:
	for k in range(64, -1, -1):
		thread(at + Vector3(0, k * LINE * 2.1, 0))
		_p[_next].t = k * LINE


func none() -> void:
	for i in _p.size():
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
	_p.clear()


func _process(delta: float) -> void:
	_t += delta
	if not _lies.is_empty():
		# (It comes last and goes first, behind the puffs, never in one frame.)
		var k_ := smoothstep(0.55, 1.0, there)
		(get_node(^"Top") as Node3D).visible = k_ > 0.0
		if (_dull.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA) != (k_ < 1.0):
			_dull.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if k_ < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
		_dull.albedo_color.a = k_
		# (It moves so slowly that a tenth of it a frame is all of it.)
		var n := _lies.size() if there < 1.0 else ceili(_lies.size() * 0.1)
		for k in n:
			_turn = (_turn + 1) % _lies.size()
			_lay(_turn)
		return
	var eye := get_viewport().get_camera_3d()
	var lens := eye.global_position if eye != null else Vector3.INF
	for i in _p.size():
		var q := _p[i]
		if q.t < 0.0:
			continue
		q.t += delta
		var k: float = q.t / q.long
		if k >= 1.0:
			q.t = -1.0
			multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
			continue
		q.v = (q.v as Vector3) * exp(-1.5 * delta) + Vector3(0, float(q.rise) * delta, 0)
		q.at = (q.at as Vector3) + (q.v as Vector3) * delta
		var s: float = q.s * (0.18 + 0.82 * smoothstep(0.0, 0.8, k)) * (1.0 - smoothstep(0.86, 1.0, k))
		# (Never through the lens.)
		s = minf(s, maxf(0.0, lens.distance_to(q.at) - 2.0) * 0.3)
		multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0, i * 1.7, 0.5 * sin(i * 2.4) + 0.4 * k)) * Basis.from_scale(Vector3(s * 1.12, s * float(q.sq), s * 0.9) + Vector3.ONE * 0.0001), q.at))
