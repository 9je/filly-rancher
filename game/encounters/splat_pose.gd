extends SkeletonModifier3D
## THE CARTOON SPLAT (owner, 2026-12-15: "id love to see her splat on the ground and get up"):
## front legs flung forward, hind legs back, flat on her belly like a dropped pancake. Applied
## on top of whatever clip plays, blended by `influence` (0 off, 1 full splat), so a scene can
## tween her into it and back out as she scrambles up. Skeleton space: the rig faces +Z there
## (measured: eyes at z +0.66, pelvis at -0.17), so a downward leg swung about +X by -90
## degrees points forward, and a neck tipped by + lowers the head.

## How far the legs swing (radians): front forward, hind back, and how far they splay out.
## Not straight out: down a little too, so the hooves reach the ground from her lowered
## joints (owner, take 4: "not flush to the floor... legs are floating"). Shoulders sit 0.28 m
## up and hips 0.39 m once she is dropped 0.58 m; legs about 0.85 m long.
@export var front := deg_to_rad(-70.0)
@export var hind := deg_to_rad(64.0)
@export var splay := deg_to_rad(38.0)
## The neck tips down so her chin is on the ground (r5: head stayed up in the close-up).
@export var neck := deg_to_rad(32.0)
## The tail lies out flat behind her instead of hanging like a post (r5).
@export var tail := deg_to_rad(75.0)

var _front_bones: Array[int] = []
var _hind_bones: Array[int] = []
var _neck := -1
var _tail := -1


static func attach(sk: Skeleton3D) -> SkeletonModifier3D:
	var s = (load("res://encounters/splat_pose.gd") as GDScript).new()
	s.name = "SplatPose"
	s.influence = 0.0
	sk.add_child(s)
	for pair in [["LeftShoulder", "RightShoulder", "LeftThigh", "RightThigh"],
			["DEF_Shoulder.L", "DEF_Shoulder.R", "DEF_Thigh.L", "DEF_Thigh.R"]]:
		var f: Array[int] = [sk.find_bone(pair[0]), sk.find_bone(pair[1])]
		var h: Array[int] = [sk.find_bone(pair[2]), sk.find_bone(pair[3])]
		if f[0] >= 0 and h[0] >= 0:
			s._neck = maxi(sk.find_bone("Neck"), sk.find_bone("DEF_Neck"))
			# Tier-a rigs (Rarity) number theirs: DEF_Neck1 is the root (take 8).
			if s._neck < 0:
				s._neck = sk.find_bone("DEF_Neck1")
			# The tail's root: the first bone named like a tail.
			for i in sk.get_bone_count():
				if "tail" in sk.get_bone_name(i).to_lower():
					s._tail = i
					break
			s._front_bones = f
			s._hind_bones = h
			break
	return s


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if _neck >= 0:
		var gp := sk.get_bone_global_pose(_neck)
		gp.basis = Basis(Vector3.RIGHT, neck) * gp.basis
		sk.set_bone_global_pose(_neck, gp)
	if _tail >= 0:
		var tp := sk.get_bone_global_pose(_tail)
		tp.basis = Basis(Vector3.RIGHT, tail) * tp.basis
		sk.set_bone_global_pose(_tail, tp)
	for k in 2:
		# k 0 is the left leg (+X side), 1 the right: splay each outward.
		var out_sign := 1.0 if k == 0 else -1.0
		_swing(sk, _front_bones[k] if k < _front_bones.size() else -1, front, out_sign)
		_swing(sk, _hind_bones[k] if k < _hind_bones.size() else -1, hind, out_sign)


func _swing(sk: Skeleton3D, bone: int, angle: float, out_sign: float) -> void:
	if bone < 0:
		return
	var gp := sk.get_bone_global_pose(bone)
	var r := Basis(Vector3.RIGHT, angle) * Basis(Vector3.BACK, splay * out_sign)
	gp.basis = r * gp.basis
	sk.set_bone_global_pose(bone, gp)
