extends SkeletonModifier3D
## DOWN ON A CHAIR (world/recital.gd): her rump on the seat, her back up, her hind legs over the front of
## it and her forehooves on its edge between them. The "sit" clip is for the grass: on a chair it left
## her standing on the cushion. Runs last, so it holds whatever clip or hoof planting is under it.
##   var s := ChairSit.sit(player, seat_height)      s.rise()

const Kit := preload("res://world/pose_kit.gd")
## Her hips over the seat, and how far she sits forward of the chair's middle.
const HIPS := 0.2
const FORWARD := 0.02
const EDGE := 0.29

var seat := 0.55
var _frame := {}
var _planters: Array[SkeletonModifier3D] = []
var _was_mode := Node.PROCESS_MODE_INHERIT


## `body`: her, standing on the floor in the chair's middle and facing its front. Null if she has some
## other kind of body.
static func sit(body: Node3D, seat_height: float) -> SkeletonModifier3D:
	var sk := Kit.skeleton(body)
	if sk == null:
		return null
	var s := (load("res://world/chair_sit.gd") as GDScript).new() as SkeletonModifier3D
	s.name = "ChairSit"
	s.set("seat", seat_height)
	s.set("_frame", Kit.frame_of(sk, Kit.animation(body, &"sit"), 0.8))
	for m: Node in sk.get_children():
		if m is HoofPlanter and (m as HoofPlanter).active:
			(m as HoofPlanter).active = false
			(s.get("_planters") as Array).append(m)
	sk.add_child(s)
	# (A scene stops the body it is given; she is still to be posed.)
	s.set("_was_mode", sk.process_mode)
	sk.process_mode = Node.PROCESS_MODE_ALWAYS
	return s


func rise() -> void:
	for m in _planters:
		if is_instance_valid(m):
			m.active = true
	var sk := get_skeleton()
	if sk != null:
		sk.process_mode = _was_mode
	queue_free()


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var size := absf(sk.global_basis.get_scale().y)
	var up := seat / maxf(size, 0.01)
	Kit.lay(sk, _frame, 1.0)
	var b := sk.find_bone("CON_Belly")
	var gp := sk.get_bone_global_pose(b)
	gp.origin = Vector3(0, up + HIPS, FORWARD)
	gp.basis = Basis(Vector3.RIGHT, -0.62) * gp.basis
	sk.set_bone_global_pose(b, gp)
	Kit.turn(sk, &"Neck", Vector3.RIGHT, 0.3)
	Kit.turn(sk, &"Head", Vector3.RIGHT, 0.36)
	for s: float in [-1.0, 1.0]:
		Kit.reach(sk, &"hind_r" if s < 0.0 else &"hind_l", Vector3(0.15 * s, maxf(0.02, up - 0.46), EDGE + 0.17), Vector3(0.25 * s, 1.0, 1.0))
		Kit.reach(sk, &"fore_r" if s < 0.0 else &"fore_l", Vector3(0.06 * s, up + 0.02, EDGE - 0.04), Vector3(0.9 * s, 0.1, -0.6))
