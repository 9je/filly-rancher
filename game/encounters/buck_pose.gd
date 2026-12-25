extends SkeletonModifier3D
## THE BUCK (applejack_hi): hind legs thrown back and up, forelegs braced, for the tier-a rigs
## (DEF_ leg bones, as FlyPose). Blended by `influence`; the scene tweens it 0 -> 1 -> 0 for a
## kick and tips her body forward itself. Skeleton space faces +Z with +X her side: a turn
## about +X by a positive angle swings a hanging leg back.

@export var hind_kick := deg_to_rad(78.0)
@export var hind_straight := deg_to_rad(-12.0)
@export var fore_brace := deg_to_rad(-10.0)

var _legs := {}


static func attach(sk: Skeleton3D) -> SkeletonModifier3D:
	var s = (load("res://encounters/buck_pose.gd") as GDScript).new()
	s.name = "BuckPose"
	s.influence = 0.0
	sk.add_child(s)
	return s


func _bone(n: String) -> int:
	if not _legs.has(n):
		_legs[n] = get_skeleton().find_bone(n)
	return _legs[n]


func _turn(sk: Skeleton3D, n: String, a: float) -> void:
	var b := _bone(n)
	if b < 0:
		return
	var gp := sk.get_bone_global_pose(b)
	gp.basis = Basis(Vector3.RIGHT, a) * gp.basis
	sk.set_bone_global_pose(b, gp)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for s: String in [".L", ".R"]:
		var k := 1.0 if s == ".L" else 0.92
		_turn(sk, "DEF_RearUpperLeg" + s, hind_kick * k)
		# (The town's rig, and yours: another name for the same leg.)
		_turn(sk, "LeftThigh" if s == ".L" else "RightThigh", hind_kick * k)
		_turn(sk, "DEF_RearLowerLeg" + s, hind_straight)
		_turn(sk, "DEF_FrontUpperLeg" + s, fore_brace)
