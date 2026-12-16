class_name FlyingLetters
extends Node3D
## A BURST OF LETTERS (Derpy's mailbag): envelopes thrown out from a point, fluttering down
## (drag, a side-to-side flutter, a lazy spin) and lying where they land. Cheap: one small
## quad each, simple integration, no physics bodies.

const ENVELOPE_SIZE := Vector2(0.36, 0.24)
var _items: Array[Dictionary] = []
var _height_at: Callable
static var _mat: StandardMaterial3D


## Throw `count` letters out of `at`, mostly along `dir` and up. `height_at(x, z)` gives the
## ground they land on.
static func burst(parent: Node, at: Vector3, dir: Vector3, count: int, height_at: Callable,
		seed: int = 7) -> FlyingLetters:
	var fl := FlyingLetters.new()
	parent.add_child(fl)
	fl._height_at = height_at
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in count:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = ENVELOPE_SIZE
		mi.mesh = q
		mi.material_override = _envelope_material()
		fl.add_child(mi)
		mi.global_position = at + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.1, 0.2), rng.randf_range(-0.2, 0.2))
		var v := dir.normalized() * rng.randf_range(2.0, 6.5) + Vector3(rng.randf_range(-2.6, 2.6), rng.randf_range(2.0, 5.0), rng.randf_range(-2.6, 2.6))
		fl._items.append({"mi": mi, "v": v, "spin": Vector3(rng.randf_range(-6, 6), rng.randf_range(-6, 6), rng.randf_range(-6, 6)),
			"phase": rng.randf() * TAU, "rest": false})
	return fl


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	for it in _items:
		if it.rest:
			continue
		var mi: MeshInstance3D = it.mi
		var v: Vector3 = it.v
		v.y -= 6.5 * delta
		# Paper: heavy drag, a falling leaf's sideways flutter.
		v *= pow(0.32, delta)
		it.phase += delta * 7.0
		var flutter := Vector3(sin(it.phase), 0, cos(it.phase * 0.7)) * 0.9
		mi.global_position += (v + flutter) * delta
		mi.rotation += (it.spin as Vector3) * delta
		it.v = v
		var gy: float = _height_at.call(mi.global_position.x, mi.global_position.z) if _height_at.is_valid() else 0.0
		if mi.global_position.y <= gy + 0.01:
			mi.global_position.y = gy + 0.01
			mi.rotation = Vector3(-PI / 2.0, mi.rotation.y, 0)
			it.rest = true


static func _envelope_material() -> StandardMaterial3D:
	if _mat != null:
		return _mat
	# A cream envelope with its flap lines and a red stamp, drawn once.
	var img := Image.create(64, 42, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.98, 0.95, 0.86))
	var ink := Color(0.72, 0.62, 0.5)
	for x in 64:
		var y := int(abs(x - 32) * 0.7)
		img.set_pixel(x, clampi(20 - y, 0, 41), ink)
	for x in range(46, 58):
		for y in range(4, 14):
			img.set_pixel(x, y, Color(0.85, 0.2, 0.25))
	for x in 64:
		img.set_pixel(x, 0, ink)
		img.set_pixel(x, 41, ink)
	for y in 42:
		img.set_pixel(0, y, ink)
		img.set_pixel(63, y, ink)
	_mat = StandardMaterial3D.new()
	_mat.albedo_texture = ImageTexture.create_from_image(img)
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _mat
