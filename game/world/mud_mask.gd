extends Node3D
## A MUD MASK, and two slices of cucumber, on whoever has a head ("Look Before You Sleep" 86 to 114: mint green, the eyes and mouth left free,
## its edge scalloped). Painted over her own mesh, so it fits every one of them and moves with her face.

const GameProps := preload("res://world/game_props.gd")
const SHADER := preload("res://shaders/mud_mask.gdshader")
var who: Node3D
var slices: Array[Node3D] = []
var _sk: Skeleton3D
var _eyes: Array = [[], []]
var _head := -1
var _tilt := 0.0
var _mats: Array = []
var _on := 0.0


## On `p` (anypony with a body), over `secs`; null if she has no face to find.
static func put(p: Node3D, secs := 0.5) -> Node3D:
	var m: Node3D = (load("res://world/mud_mask.gd") as GDScript).new()
	if not bool(m.call("_find", p)):
		m.free()
		return null
	p.add_child(m)
	m.create_tween().tween_method(func(k: float) -> void: m.set("_on", k), 0.25, 1.0, secs)
	return m


## Where her face is to be found: [skeleton, the bones of her right eye and her left, her head, how far the line from poll to eyes goes up]. Empty: none.
static func seek(p: Node3D) -> Array:
	for sk: Skeleton3D in p.find_children("*", "Skeleton3D", true, false):
		var eyes: Array = []
		var tilt := 0.0
		if sk.find_bone("LeftEye") >= 0:
			eyes = [[sk.find_bone("RightEye")], [sk.find_bone("LeftEye")]]
			tilt = 0.72
		elif sk.find_bone("CON_UpperEyelid.L") >= 0:
			eyes = [[sk.find_bone("CON_UpperEyelid.R"), sk.find_bone("CON_LowerEyelid.R")], [sk.find_bone("CON_UpperEyelid.L"), sk.find_bone("CON_LowerEyelid.L")]]
			tilt = 0.38
		var head := maxi(sk.find_bone("DEF_Head"), sk.find_bone("Head"))
		if not eyes.is_empty() and head >= 0:
			return [sk, eyes, head, tilt]
	return []


func _find(p: Node3D) -> bool:
	who = p
	var found := seek(p)
	if found.is_empty():
		return false
	_sk = found[0]
	_eyes = found[1]
	_head = found[2]
	_tilt = found[3]
	for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name).to_lower()
		if n.contains("heads_") or n == "base_body":
			var mat := ShaderMaterial.new()
			mat.shader = SHADER
			mi.material_overlay = mat
			_mats.append([mi, mat])
	return not _mats.is_empty()


## Her face in the world: x to her left, y up, z out of it, its middle between her eyes.
func face() -> Transform3D:
	return frame(_sk, _eyes, _head, _tilt)


static func frame(sk: Skeleton3D, eyes: Array, head: int, tilt: float) -> Transform3D:
	var e: Array[Vector3] = []
	for side: Array in eyes:
		var sum := Vector3.ZERO
		var n := 0
		for b: int in side:
			if b >= 0:
				sum += sk.get_bone_global_pose(b).origin
				n += 1
		e.append(sk.global_transform * (sum / maxf(n, 1)))
	var mid := (e[0] + e[1]) * 0.5
	var right := (e[1] - e[0]).normalized()
	var fro := (mid - sk.global_transform * sk.get_bone_global_pose(head).origin).normalized()
	# (The line from the poll to the eyes goes up as well as out.)
	fro = fro.rotated(right, tilt)
	fro = (fro - right * fro.dot(right)).normalized()
	return Transform3D(Basis(right, fro.cross(right), fro), mid)


func cucumber() -> void:
	for i in 2:
		var n := GameProps.make(&"sl_slice")
		add_child(n)
		slices.append(n)
	_follow()


func eaten() -> void:
	for n: Variant in slices:
		if is_instance_valid(n):
			(n as Node).queue_free()
	slices.clear()


func _process(_delta: float) -> void:
	_follow()


func _follow() -> void:
	if not is_instance_valid(_sk) or not _sk.is_inside_tree():
		return
	var f := face()
	var apart := 0.21
	for i in slices.size():
		var s := -1.0 if i == 0 else 1.0
		slices[i].global_transform = Transform3D(f.basis * Basis(Vector3.UP, s * 0.42) * Basis.from_scale(Vector3.ONE * 1.25), f * Vector3(s * (apart - 0.01), 0.0, 0.10))
	var inv := f.affine_inverse()
	for row: Array in _mats:
		if is_instance_valid(row[0]):
			var mi: MeshInstance3D = row[0]
			(row[1] as ShaderMaterial).set_shader_parameter(&"head", Projection(inv * mi.global_transform))
			(row[1] as ShaderMaterial).set_shader_parameter(&"on", _on)


func _exit_tree() -> void:
	for row: Array in _mats:
		if is_instance_valid(row[0]) and (row[0] as MeshInstance3D).material_overlay == row[1]:
			(row[0] as MeshInstance3D).material_overlay = null
