extends Node3D
## RAINBOW DASH'S TRAIL: six bands of the show's rainbow streaming behind her, laid down as
## she flies and fading out over a second and a half. Unshaded, no shadows, so it reads as
## the show's flat painted streak, not a lit object. Follows `target` while `on`.

const BANDS := [Color(0.93, 0.2, 0.22), Color(0.98, 0.55, 0.2), Color(0.99, 0.91, 0.33),
	Color(0.4, 0.82, 0.33), Color(0.2, 0.62, 0.92), Color(0.48, 0.32, 0.72)]
const BAND_H := 0.055
const LIFE := 1.5

var target: Node3D
var on := true
var _last := Vector3.INF
var _mats: Array[StandardMaterial3D] = []
var _bits: Array = []  # [MeshInstance3D, age]


func _ready() -> void:
	for c: Color in BANDS:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats.append(m)


func _process(delta: float) -> void:
	if on and is_instance_valid(target):
		var p := target.global_position + Vector3(0, 0.75, 0)
		if _last != Vector3.INF and _last.distance_to(p) > 0.04:
			_segment(_last, p)
		if _last == Vector3.INF or _last.distance_to(p) > 0.04:
			_last = p
	for b: Array in _bits.duplicate():
		b[1] = float(b[1]) + delta
		var mi := b[0] as MeshInstance3D
		var k := float(b[1]) / LIFE
		if k >= 1.0:
			mi.queue_free()
			_bits.erase(b)
		else:
			mi.transparency = k * k


func _segment(a: Vector3, b: Vector3) -> void:
	var d := b - a
	var len := d.length()
	var fwd := d / len
	var side := fwd.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := side.cross(fwd).normalized()
	for i in BANDS.size():
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(len + 0.02, BAND_H)
		mi.mesh = q
		mi.material_override = _mats[i]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var mid := (a + b) * 0.5 + up * (float(BANDS.size() - 1) * 0.5 - i) * BAND_H
		# The quad lies in its XY plane: X along the flight, Y the band's height, facing side.
		mi.global_transform = Transform3D(Basis(fwd, up, -side), mid)
		_bits.append([mi, 0.0])
