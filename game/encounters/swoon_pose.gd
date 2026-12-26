extends "res://encounters/splat_pose.gd"
## ON HER SIDE ON A COUCH (world/odd_more.gd): the legs over the edge of it, her head thrown back, and the upper foreleg
## flung to the ceiling as Rarity flings hers ("Lesson Zero"). `amount` 0 is whatever clip plays, 1 all of this.

const FRONT := deg_to_rad(-12.0)
const HIND := deg_to_rad(-30.0)
const PILLOW := deg_to_rad(24.0)
## Which foreleg is the upper one: 0 her left, 1 her right.
var upper := 1
var amount := 0.0
## How far the upper one is up, 0 to 1.
var fling := 0.0
var back := 0.0


static func on(sk: Skeleton3D) -> SkeletonModifier3D:
	var made = (load("res://encounters/splat_pose.gd") as GDScript).attach(sk)
	var s = (load("res://encounters/swoon_pose.gd") as GDScript).new()
	s.name = "SwoonPose"
	for k: String in ["_front_bones", "_hind_bones", "_neck", "_tail"]:
		s.set(k, made.get(k))
	made.free()
	sk.add_child(s)
	return s


func _process_modification() -> void:
	front = FRONT * amount
	hind = HIND * amount
	splay = 0.0
	tail = deg_to_rad(18.0) * amount
	neck = back
	super()
	if _neck >= 0:
		# Her head up on the scroll, not in the air beside it: bent toward the side that is up.
		var gp := get_skeleton().get_bone_global_pose(_neck)
		gp.basis = Basis(Vector3.UP, PILLOW * amount * (1.0 if upper == 0 else -1.0)) * gp.basis
		get_skeleton().set_bone_global_pose(_neck, gp)
	if upper < _front_bones.size():
		# (Out from her side: lying on the other one, that is straight up.)
		splay = deg_to_rad(82.0) * fling
		_swing(get_skeleton(), _front_bones[upper], deg_to_rad(-14.0) * fling, 1.0 if upper == 0 else -1.0)
