extends Node3D
## THINGS THAT FLY (docs/IMPROVEMENTS.md). Boards, splinters, straw and whole walls thrown about, with no
## physics bodies and no hitch: small bits are one MultiMesh a kind (and color), a ring of them made once and
## used over and over; big pieces are the building's own parts, given a speed. All of it falls, bounces once or
## twice, lies down flat and stops costing anything. Dust is three clouds, taken in turn.

const GameProps := preload("res://world/game_props.gd")

const G := 17.0
const MANY := 72

## (x, z) -> how high the ground is.
var ground := Callable()

var _kinds := {}
var _big: Array[Dictionary] = []
var _dust: Array[GPUParticles3D] = []
var _next_dust := 0
var _rng := RandomNumberGenerator.new()


class Kind:
	var mm: MultiMesh
	var at := PackedVector3Array()
	var v := PackedVector3Array()
	var axis := PackedVector3Array()
	var turn := PackedFloat32Array()
	var spin := PackedFloat32Array()
	var size := PackedFloat32Array()
	var life := PackedFloat32Array()
	var foot := PackedFloat32Array()
	var next := 0
	var awake := 0


func setup(ground_: Callable) -> void:
	ground = ground_
	_rng.seed = 7
	_a_cloud()
	# (The other two a frame apart: 3 ms each.)
	if is_inside_tree() and not preload("res://systems/reader.gd").no_picture:
		for i in 2:
			get_tree().create_timer(0.05 * (i + 1)).timeout.connect(_a_cloud)
	else:
		for i in 2:
			_a_cloud()


func _a_cloud() -> void:
	var p := _cloud()
	add_child(p)
	_dust.append(p)


## Made ahead of time, so nothing is made while things break.
func kind(called: StringName, prop: StringName, c: Color, many := MANY) -> void:
	var n := GameProps.make(prop)
	GameProps.tint(n, c)
	var src := (n.find_children("*", "MeshInstance3D", true, false)[0]) as MeshInstance3D
	var k := Kind.new()
	k.mm = MultiMesh.new()
	k.mm.transform_format = MultiMesh.TRANSFORM_3D
	k.mm.mesh = src.mesh
	k.mm.instance_count = many
	var node := MultiMeshInstance3D.new()
	node.multimesh = k.mm
	node.material_override = src.get_active_material(0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (All the valley: with 60 m round its middle, what flew at the far side of Sunny Acres was never drawn.)
	node.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 80, 400))
	# (Its own say in how far: systems/render_budget.gd gives a small mesh 32 m from the middle of its box, and that is
	# the middle of the valley: none of it was drawn anywhere else. 2026-12-25)
	node.visibility_range_end = 1500.0
	add_child(node)
	n.free()
	for i in many:
		k.mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
	k.at.resize(many)
	k.v.resize(many)
	k.axis.resize(many)
	k.turn.resize(many)
	k.spin.resize(many)
	k.size.resize(many)
	k.life.resize(many)
	k.foot.resize(many)
	_kinds[called] = k


## `n` bits out of `from`, about `way` (its length is the speed), all over the place by `wild` m/s.
func burst(called: StringName, from: Vector3, n: int, way: Vector3, wild := 3.0, size := 1.0, wide := 0.5) -> void:
	var k: Kind = _kinds.get(called)
	if k == null:
		return
	# (Two looks at the ground for all of them: one each came to 3 ms.)
	var here := float(ground.call(from.x, from.z)) + 0.05
	var there := float(ground.call(from.x + way.x * 0.7, from.z + way.z * 0.7)) + 0.05
	for j in n:
		var i := k.next
		k.next = (k.next + 1) % k.at.size()
		if k.life[i] <= 0.0:
			k.awake += 1
		k.at[i] = from + Vector3(_rng.randf_range(-wide, wide), _rng.randf_range(-wide, wide), _rng.randf_range(-wide, wide))
		k.v[i] = way * _rng.randf_range(0.5, 1.1) + Vector3(_rng.randf_range(-wild, wild), _rng.randf_range(0.0, wild * 1.4), _rng.randf_range(-wild, wild))
		k.axis[i] = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()
		k.turn[i] = _rng.randf() * TAU
		k.spin[i] = _rng.randf_range(-14.0, 14.0)
		k.size[i] = size * _rng.randf_range(0.6, 1.35)
		k.life[i] = _rng.randf_range(3.0, 5.0)
		k.foot[i] = lerpf(here, there, _rng.randf())


## A cloud of it.
func dust(at: Vector3, size := 1.0, c := Color(0.93, 0.87, 0.74)) -> void:
	var p := _dust[_next_dust]
	_next_dust = (_next_dust + 1) % _dust.size()
	p.global_position = at
	p.scale = Vector3.ONE * size
	# (The light takes near half of it.)
	(p.process_material as ParticleProcessMaterial).color = Color(minf(c.r * 1.75, 1.32), minf(c.g * 1.75, 1.32), minf(c.b * 1.75, 1.32))
	p.restart()


## A whole piece of something. `n` is put under this node and is its business from here on.
func chuck(n: Node3D, v: Vector3, spin: Vector3, stays := false) -> void:
	var box := AABB()
	for m: MeshInstance3D in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
		var b := m.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	if n.get_parent() != self:
		n.reparent(self)
	# Which way it is thinnest: that way up it will lie.
	var s := box.size * n.global_basis.get_scale()
	var thin := Vector3.RIGHT if s.x < s.y and s.x < s.z else (Vector3.BACK if s.z < s.y else Vector3.UP)
	_big.append({"n": n, "v": v, "w": spin, "thin": thin, "half": minf(s.x, minf(s.y, s.z)) * 0.5, "hops": 0,
		"reach": maxf(s.x, maxf(s.y, s.z)) * 0.5, "t": 0.0, "stays": stays})


func still() -> bool:
	return _big.is_empty()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	for k: Kind in _kinds.values():
		if k.awake <= 0:
			continue
		for i in k.at.size():
			var left := k.life[i]
			if left <= 0.0:
				continue
			left -= dt
			k.life[i] = left
			if left <= 0.0:
				k.awake -= 1
				k.mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
				continue
			var v := k.v[i]
			if v != Vector3.ZERO:
				v.y -= G * dt
				var p := k.at[i] + v * dt
				if p.y < k.foot[i] and v.y < 0.0:
					p.y = k.foot[i]
					v = Vector3(v.x * 0.55, -v.y * 0.32, v.z * 0.55)
					k.spin[i] *= 0.5
					if v.y < 0.9:
						v = Vector3.ZERO
						k.spin[i] = 0.0
				k.v[i] = v
				k.at[i] = p
				k.turn[i] += k.spin[i] * dt
			elif left > 0.5:
				continue
			k.mm.set_instance_transform(i, Transform3D(Basis(k.axis[i], k.turn[i]).scaled(Vector3.ONE * k.size[i] * minf(1.0, left * 2.0)), k.at[i]))
	for j in range(_big.size() - 1, -1, -1):
		if _fly(_big[j], dt):
			_big.remove_at(j)


## True when it has come to rest.
func _fly(b: Dictionary, dt: float) -> bool:
	var n: Node3D = b.n
	if not is_instance_valid(n):
		return true
	b.t += dt
	var v: Vector3 = b.v
	v.y -= G * dt
	var p := n.global_position + v * dt
	var floor_y := float(ground.call(p.x, p.z))
	var up: Vector3 = (n.global_basis.orthonormalized() * (b.thin as Vector3))
	# How far down it reaches as it is turned now.
	var low := lerpf(float(b.reach) * 0.7, float(b.half), absf(up.y))
	if p.y - low < floor_y and v.y < 0.0:
		p.y = floor_y + low
		b.hops += 1
		if v.y < -4.0:
			dust(Vector3(p.x, floor_y + 0.1, p.z), clampf(float(b.reach) * 0.55, 0.35, 1.0))
		v = Vector3(v.x * 0.5, -v.y * 0.22, v.z * 0.5)
		b.w = (b.w as Vector3) * 0.35
	n.global_position = p
	b.v = v
	var w: Vector3 = b.w
	if w.length() > 0.01:
		n.global_basis = Basis(w.normalized(), w.length() * dt) * n.global_basis
	if b.hops > 0:
		# Down onto its flat side.
		var to := Vector3.UP * (1.0 if up.y >= 0.0 else -1.0)
		var off := up.angle_to(to)
		if off > 0.02:
			n.global_basis = Basis(up.cross(to).normalized(), minf(off, 5.0 * dt)) * n.global_basis
		elif b.hops > 1 and absf(v.y) < 1.2 and v.length() < 1.6:
			n.global_position.y = floor_y + float(b.half)
			if not b.stays:
				var tw := n.create_tween()
				tw.tween_interval(6.0)
				tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.5)
				tw.tween_callback(n.queue_free)
			return true
	return b.t > 9.0


## The same round lumps as the smoke behind Sunny Acres (world/sunny_back.gd), so nothing new is compiled.
func _cloud() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 22
	p.lifetime = 1.5
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.94
	p.visibility_aabb = AABB(Vector3(-6, -2, -6), Vector3(12, 9, 12))
	p.process_material = _puff()
	p.draw_pass_1 = lump()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Each cloud's own (it is colored by what broke), off one that is made as the game loads: its curve and its shader were 12 ms
## of the first game with anything to break in it.
const KEPT := &"smash_puff"


static func warm(root: Window) -> void:
	if not root.has_meta(KEPT):
		root.set_meta(KEPT, _new_puff())
	lump()


func _puff() -> ParticleProcessMaterial:
	var root := get_tree().root if is_inside_tree() else null
	return (root.get_meta(KEPT) as Resource).duplicate() if root != null and root.has_meta(KEPT) else _new_puff()


static func _new_puff() -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.7
	m.direction = Vector3.UP
	m.spread = 82.0
	m.initial_velocity_min = 1.6
	m.initial_velocity_max = 4.6
	m.damping_min = 3.0
	m.damping_max = 5.0
	m.gravity = Vector3(0, 0.7, 0)
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.scale_min = 0.7
	m.scale_max = 1.7
	var c := Curve.new()
	for q: Vector2 in [Vector2(0, 0.35), Vector2(0.18, 1.0), Vector2(0.55, 0.85), Vector2(1, 0.0)]:
		c.add_point(q)
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	return m


static var _lump: Mesh = null


static func lump() -> Mesh:
	if _lump == null:
		var n := GameProps.make(&"puff")
		# White, so that a cloud is the color it is told.
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var a := mi.mesh.surface_get_arrays(0)
			var white := PackedColorArray()
			white.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
			white.fill(Color.WHITE)
			a[Mesh.ARRAY_COLOR] = white
			_lump = ArrayMesh.new()
			(_lump as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		n.free()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 1.0
		mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		_lump.surface_set_material(0, mat)
	return _lump
