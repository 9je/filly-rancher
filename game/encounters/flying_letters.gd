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
		# Small and paper-thin: their shadows only shimmer.
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
		var gy := _floor_at(mi.global_position)
		# Rest a few centimetres up: flush with the path they z-fight with it and flicker.
		# Each letter at its own height: two at the same height fight over the same pixels
		# and their stamps blink (review r3).
		var lift := 0.03 + 0.004 * float(_items.find(it) % 12)
		# Stacked, a clear 2 cm over every letter it lands on (owner, take 5: "still clipping
		# on stamps": 4 mm apart, a lower letter's stamp blinked through the one on top).
		for o in _items:
			if o != it and o.rest and Vector2(o.mi.global_position.x - mi.global_position.x,
					o.mi.global_position.z - mi.global_position.z).length() < 0.32:
				lift = maxf(lift, o.mi.global_position.y - gy + 0.02)
		if mi.global_position.y <= gy + lift:
			mi.global_position.y = gy + lift
			mi.rotation = Vector3(-PI / 2.0, mi.rotation.y, 0)
			it.rest = true


## The ground under a letter: what a ray down actually hits (paths and pads sit above the
## terrain's own height), falling back to the height function.
func _floor_at(p: Vector3) -> float:
	var gy: float = _height_at.call(p.x, p.z) if _height_at.is_valid() else 0.0
	if not is_inside_tree():
		return gy
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 1.5, p.z), Vector3(p.x, gy - 1.0, p.z))
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return maxf(gy, (hit.position as Vector3).y) if not hit.is_empty() else gy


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
	# Mipmapped and filtered (owner, cinema take 4: "still stamp flickering": unfiltered, the
	# little red stamp aliased in and out on far letters as the camera moved).
	img.generate_mipmaps()
	_mat = StandardMaterial3D.new()
	_mat.albedo_texture = ImageTexture.create_from_image(img)
	_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _mat
