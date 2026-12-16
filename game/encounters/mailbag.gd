extends BoneAttachment3D
## DERPY'S MAILBAG: a pair of leather saddlebags on her middle (bone Chest1), joined by a strap
## over her back, flaps buckled. burst() throws both flaps open, the moment her letters fly
## (the owner's take-4 note: the letters came out of nothing).

const LEATHER := Color(0.55, 0.33, 0.17)
const FLAP := Color(0.45, 0.26, 0.13)
const BRASS := Color(0.93, 0.76, 0.3)

var flaps: Array[Node3D] = []


static func attach(sk: Skeleton3D) -> Node3D:
	var bag: Node3D = (load("res://encounters/mailbag.gd") as GDScript).new()
	bag.name = "Mailbag"
	var b := sk.find_bone("Chest1")
	bag.bone_name = "Chest1"
	sk.add_child(bag)
	# Laid out in skeleton space from her rest pose, then carried by Chest1.
	var rest := sk.get_bone_global_rest(b)
	var fwd := sk.get_bone_global_rest(sk.find_bone("Chest2")).origin \
		- sk.get_bone_global_rest(sk.find_bone("Pelvis")).origin
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := fwd.cross(Vector3.UP).normalized()
	var top := rest.origin + Vector3(0, 0.17, 0)
	var inv := rest.affine_inverse()
	var mats := {}
	for k: String in ["leather", "flap", "brass"]:
		var m := StandardMaterial3D.new()
		m.albedo_color = {"leather": LEATHER, "flap": FLAP, "brass": BRASS}[k]
		m.roughness = 0.8
		mats[k] = m
	for s: float in [-1.0, 1.0]:
		var p := rest.origin + side * s * 0.215 + Vector3(0, -0.06, 0)
		var holder := Node3D.new()
		bag.add_child(holder)
		# Square to her body: x along her, y up, z out of her side.
		holder.transform = inv * Transform3D(Basis(fwd * s, Vector3.UP, side * s), p)
		holder.add_child(_box(Vector3(0.26, 0.21, 0.09), Vector3.ZERO, mats["leather"]))
		# The flap hinges along the top outer edge.
		var hinge := Node3D.new()
		holder.add_child(hinge)
		hinge.position = Vector3(0, 0.105, 0.045)
		hinge.add_child(_box(Vector3(0.27, 0.13, 0.02), Vector3(0, -0.065, 0.01), mats["flap"]))
		hinge.add_child(_box(Vector3(0.04, 0.03, 0.015), Vector3(0, -0.11, 0.025), mats["brass"]))
		bag.flaps.append(hinge)
		# The strap from the bag's top over her back.
		var mid := (p + Vector3(0, 0.1, 0)).lerp(top, 0.5)
		var strap := Node3D.new()
		bag.add_child(strap)
		var up := (top - (p + Vector3(0, 0.1, 0))).normalized()
		strap.transform = inv * Transform3D(Basis(fwd, up, fwd.cross(up)), mid)
		strap.add_child(_box(Vector3(0.07, (top - p).length() + 0.04, 0.02), Vector3.ZERO, mats["flap"]))
	ToonStyler.style(bag, &"prop", {})
	return bag


static func _box(size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	return mi


## Both flaps fly open past upright and settle hanging open.
func burst() -> void:
	for h: Node3D in flaps:
		var tw := h.create_tween()
		tw.tween_property(h, "rotation:x", -2.6, 0.12).set_ease(Tween.EASE_OUT)
		tw.tween_property(h, "rotation:x", -1.9, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
