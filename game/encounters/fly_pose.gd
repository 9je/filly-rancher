extends SkeletonModifier3D
## A FLYING POSE FOR THE RIGS WITH NO FLIGHT RIG (the ReVAmped family: Rainbow Dash,
## Fluttershy): forelegs reaching forward, hind legs trailing back, like the show's pegasi at
## speed (Derpy's PonyFlight does this for her rig family; these bones have other names).
## Blended by `influence`. Skeleton space faces +Z with +X her side, so a turn about +X by a
## negative angle swings a hanging leg forward.

@export var fore_reach := deg_to_rad(-62.0)
@export var fore_bend := deg_to_rad(48.0)
@export var hind_trail := deg_to_rad(58.0)
@export var hind_fold := deg_to_rad(20.0)

var _legs := {}
var _t := 0.0


static func attach(sk: Skeleton3D) -> SkeletonModifier3D:
	var s = (load("res://encounters/fly_pose.gd") as GDScript).new()
	s.name = "FlyPose"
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
	_t += get_process_delta_time()
	# A little swing with the wingbeat keeps the legs alive; left and right a touch apart.
	var w := sin(_t * TAU * 3.2) * deg_to_rad(5.0)
	for s: String in [".L", ".R"]:
		var k := 1.0 if s == ".L" else 0.85
		_turn(sk, "DEF_FrontUpperLeg" + s, fore_reach * k + w)
		_turn(sk, "DEF_LowerFrontLeg" + s, fore_bend * k)
		_turn(sk, "DEF_RearUpperLeg" + s, hind_trail * k - w)
		_turn(sk, "DEF_RearLowerLeg" + s, hind_fold)
