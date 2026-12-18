extends SkeletonModifier3D
## A FOREHOOF HELD OUT (the later visits: Maud offering Pinkie a rock). One foreleg swung
## forward and up from the shoulder, the knee a little bent, blended by `influence`; a scene
## tweens it 0 -> 1 to offer and back. Skeleton space faces +Z (splat_pose.gd's measure): a
## hanging leg turned about +X by a negative angle swings forward. Both rig families' names.

@export var lift := deg_to_rad(-78.0)
@export var bend := deg_to_rad(28.0)
## Which leg: true is her right (-X side).
@export var right := true

var _shoulder := -1
var _knee := -1


static func attach(sk: Skeleton3D, right_leg := true) -> SkeletonModifier3D:
	var s = (load("res://encounters/visits/hoof_offer.gd") as GDScript).new()
	s.name = "HoofOffer"
	s.influence = 0.0
	s.right = right_leg
	sk.add_child(s)
	s._find(sk)
	return s


func _find(sk: Skeleton3D) -> void:
	var side := "Right" if right else "Left"
	var lr := ".R" if right else ".L"
	for n: String in [side + "Shoulder", "DEF_Shoulder" + lr, "DEF_FrontUpperLeg" + lr]:
		if _shoulder < 0:
			_shoulder = sk.find_bone(n)
	# The knee: the shoulder's child that leads down the leg.
	if _shoulder >= 0:
		for c in sk.get_bone_children(_shoulder):
			_knee = c
			break


## The lowest bone of the leg (where the hoof is), for a BoneAttachment3D.
func hoof_bone() -> String:
	var sk := get_skeleton()
	if sk == null or _shoulder < 0:
		return ""
	var b := _shoulder
	for i in 8:
		var cs := sk.get_bone_children(b)
		if cs.is_empty():
			break
		b = cs[0]
	return sk.get_bone_name(b)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or _shoulder < 0:
		return
	var gp := sk.get_bone_global_pose(_shoulder)
	gp.basis = Basis(Vector3.RIGHT, lift) * gp.basis
	sk.set_bone_global_pose(_shoulder, gp)
	if _knee >= 0:
		# The knee follows the shoulder (its pose is the parent's); bend it back a little.
		var kp := sk.get_bone_global_pose(_knee)
		kp.basis = Basis(Vector3.RIGHT, bend) * kp.basis
		sk.set_bone_global_pose(_knee, kp)
