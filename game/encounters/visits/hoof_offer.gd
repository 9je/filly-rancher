extends SkeletonModifier3D
## A FOREHOOF HELD UP (the later visits: Maud offering Pinkie a rock). Not a reach: the upper
## leg comes forward a little, the forearm folds up in front of her chest and the hoof turns
## sole-up, a little tray at chest height with the rock on it. Blended by `influence`; a scene
## tweens it 0 -> 1 to offer and back. Skeleton space faces +Z (splat_pose.gd's measure): a
## hanging bone turned about +X by a negative angle swings forward, then up. Both rig families.

## Upper leg forward from hanging.
@export var lift := deg_to_rad(-40.0)
## Forearm folded on up from the upper leg (forward-up, in front of the chest).
@export var fold := deg_to_rad(-88.0)
## Hoof turned on up so its sole faces the sky.
@export var tip := deg_to_rad(-58.0)
## Which leg: true is her right (-X side).
@export var right := true

var _upper := -1
var _lower := -1
var _hoof := -1
## The hoof bone's skeleton-space pose as last posed (what a prop on the hoof rides on).
var hoof_pose := Transform3D.IDENTITY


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
	# The same three bones as hoof_planter.gd's leg chains.
	for n: String in [side + "Shoulder", "DEF_FrontUpperLeg" + lr]:
		if _upper < 0:
			_upper = sk.find_bone(n)
	for n: String in [side + "Forearm", "DEF_LowerFrontLeg" + lr]:
		if _lower < 0:
			_lower = sk.find_bone(n)
	for n: String in [side + "Hand", "DEF_FrontHoof" + lr]:
		if _hoof < 0:
			_hoof = sk.find_bone(n)
	# A rig without the names: walk down from the upper leg.
	if _upper >= 0 and _lower < 0:
		var cs := sk.get_bone_children(_upper)
		_lower = cs[0] if not cs.is_empty() else -1
	if _lower >= 0 and _hoof < 0:
		var cs := sk.get_bone_children(_lower)
		_hoof = cs[0] if not cs.is_empty() else -1
	if _hoof >= 0:
		hoof_pose = sk.get_bone_global_rest(_hoof)


## The hoof bone's name, for anything that needs it.
func hoof_bone() -> String:
	var sk := get_skeleton()
	if sk == null or _hoof < 0:
		return ""
	return sk.get_bone_name(_hoof)


func _turn(sk: Skeleton3D, bone: int, angle: float) -> void:
	if bone < 0:
		return
	var gp := sk.get_bone_global_pose(bone)
	gp.basis = Basis(Vector3.RIGHT, angle) * gp.basis
	sk.set_bone_global_pose(bone, gp)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or _upper < 0:
		return
	# influence blends the whole result; the angles are full here.
	var before := sk.get_bone_global_pose(_hoof) if _hoof >= 0 else Transform3D.IDENTITY
	_turn(sk, _upper, lift)
	_turn(sk, _lower, fold)
	_turn(sk, _hoof, tip)
	if _hoof >= 0:
		var full := sk.get_bone_global_pose(_hoof)
		hoof_pose = before.interpolate_with(full, influence)
