extends SkeletonModifier3D
## FACE DIALS. A FACE FROM HER RIG'S OWN CONTROL BONES, for a pony with no facial flexes (the Mane Six's
## tier-a rig: PonyActing.has_face() is false, so express() does nothing on her). Fluttershy's
## bunny pyramid (encounters/visits/fluttershy_bunnies.gd) needs THE STARE: lids wide, inner
## brows down, a level mouth. Runs after the AnimationPlayer and PonyFace, so idle and blinks
## still play under it.
##
## `dials`: bone name -> [rotation offset (Euler degrees, bone space), position offset (bone
## space)], each at full strength; `weight` (0..1) scales them all, `blend()` eases it.

var dials := {}
var weight := 0.0
var _idx := {}
## A move between two sets of dials (pose()): from, to, and how far along (0..1).
var _from := {}
var _k := 1.0


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or weight <= 0.0001:
		return
	var names := dials.keys()
	for b: String in _from:
		if not dials.has(b):
			names.append(b)
	for b: String in names:
		var i: int = _idx.get(b, -2)
		if i == -2:
			i = sk.find_bone(b)
			_idx[b] = i
		if i < 0:
			continue
		var zero := [Vector3.ZERO, Vector3.ZERO]
		var d0: Array = _from.get(b, zero)
		var d1: Array = dials.get(b, zero)
		var r: Vector3 = (d0[0] as Vector3).lerp(d1[0], _k)
		var p: Vector3 = (d0[1] as Vector3).lerp(d1[1], _k)
		if r != Vector3.ZERO:
			var e := Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z)) * weight
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion.from_euler(e))
		if p != Vector3.ZERO:
			sk.set_bone_pose_position(i, sk.get_bone_pose_position(i) + p * weight)


## Move to a new set of dials over `secs` (eased; 0 snaps).
func pose(to: Dictionary, secs: float) -> void:
	weight = 1.0
	# Where the last move had got to is where this one starts.
	var now := {}
	for b: String in _from:
		now[b] = _from[b]
	for b: String in dials:
		var zero := [Vector3.ZERO, Vector3.ZERO]
		var d0: Array = _from.get(b, zero)
		var d1: Array = dials[b]
		now[b] = [(d0[0] as Vector3).lerp(d1[0], _k), (d0[1] as Vector3).lerp(d1[1], _k)]
	_from = now
	dials = to
	if secs <= 0.0:
		_k = 1.0
		return
	_k = 0.0
	create_tween().tween_property(self, "_k", 1.0, secs).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Fit one to a body's skeleton (after its Face, so it has the last word).
static func attach(body: Node) -> SkeletonModifier3D:
	var sks := body.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	var f: SkeletonModifier3D = (load("res://encounters/visits/face_dials.gd") as GDScript).new()
	f.name = "FaceDials"
	(sks[0] as Skeleton3D).add_child(f)
	return f


## Ease the weight to `to` over `secs` (0 snaps).
func blend(to: float, secs: float) -> void:
	if secs <= 0.0:
		weight = to
		return
	create_tween().tween_property(self, "weight", to, secs).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## THE STARE'S EYES, for a tier-a rig (her irises are their own meshes, Base_Iris_*, on bone
## attachments; her face mesh is weighted to the head alone, so lids and brows cannot move).
## `k` < 1 draws each iris that many times its size about the pupil's centre (a pinprick in a
## wide white eye); 1 gives her own material back. The highlights go with `shine`.
const IRIS_SHADER := """shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float k = 1.0;
uniform vec2 centre = vec2(0.478, 0.523);
void fragment() {
	vec2 uv = centre + (UV - centre) / k;
	vec4 t = texture(tex, uv);
	if (t.a < 0.5 || uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) { discard; }
	ALBEDO = t.rgb;
}
"""
static var _iris_shader: Shader


static func iris(body: Node, k: float, shine := true) -> void:
	for mi: MeshInstance3D in body.find_children("Base_Iris*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		if not mi.has_meta(&"iris_own"):
			mi.set_meta(&"iris_own", mi.get_surface_override_material(0))
		if is_equal_approx(k, 1.0):
			mi.set_surface_override_material(0, mi.get_meta(&"iris_own"))
			continue
		var m := mi.get_meta(&"iris_stare", null) as ShaderMaterial
		if m == null:
			if _iris_shader == null:
				_iris_shader = Shader.new()
				_iris_shader.code = IRIS_SHADER
			m = ShaderMaterial.new()
			m.shader = _iris_shader
			var src := mi.mesh.surface_get_material(0) as StandardMaterial3D
			m.set_shader_parameter(&"tex", src.albedo_texture if src != null else null)
			mi.set_meta(&"iris_stare", m)
		m.set_shader_parameter(&"k", k)
		mi.set_surface_override_material(0, m)
	for mi: MeshInstance3D in body.find_children("Base_EyeHighlight*", "MeshInstance3D", true, false):
		mi.visible = shine


## THE STARE'S BROWS: two dark strokes over her eyes, slanted down to the middle, on her head
## bone (her model has no brows of its own to lower). Hidden until shown.
const BROW_LIFT := 0.2
const BROW_SLANT := 26.0


static func brows(body: Node, color: Color) -> Node3D:
	var sks := body.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	var sk := sks[0] as Skeleton3D
	var head := sk.find_bone("DEF_Head")
	if head < 0:
		return null
	var at := BoneAttachment3D.new()
	at.name = "StareBrows"
	at.bone_name = "DEF_Head"
	sk.add_child(at)
	at.visible = false
	var hx := sk.global_transform * sk.get_bone_global_pose(head)
	var boxes: Array[AABB] = []
	for mi: MeshInstance3D in body.find_children("Base_Iris*", "MeshInstance3D", true, false):
		boxes.append(mi.global_transform * mi.get_aabb())
	if boxes.size() < 2:
		return at
	var mid := (boxes[0].get_center() + boxes[1].get_center()) * 0.5
	var fwd := mid - hx.origin
	fwd.y = 0.0
	fwd = fwd.normalized()
	# Over each iris: its front-most point along her facing, lifted to just over the eye.
	var eyes: Array[Vector3] = []
	for bx in boxes:
		var c := bx.get_center()
		var reach := 0.0
		for k in 8:
			reach = maxf(reach, (bx.get_endpoint(k) - c).dot(fwd))
		eyes.append(c + fwd * reach + Vector3(0, BROW_LIFT, 0))
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 2:
		var e := eyes[i]
		var side := signf((e - mid).dot(fwd.cross(Vector3.UP)))
		var mi := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.017
		cm.height = 0.2
		mi.mesh = cm
		mi.material_override = m
		at.add_child(mi)
		# World placement: over the eye's top, a touch forward, the inner end low.
		var p := e
		var across := fwd.cross(Vector3.UP).normalized() * side
		# The capsule's long axis is its local Y: lay it along `across`, tipped.
		var axis := across.rotated(fwd, side * deg_to_rad(-BROW_SLANT))
		var b2 := Basis(axis.cross(fwd).normalized(), axis, fwd).orthonormalized()
		# In the head bone's frame (the attachment follows that bone).
		mi.transform = hx.affine_inverse() * Transform3D(b2, p)
	return at
