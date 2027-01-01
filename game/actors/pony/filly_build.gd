extends SkeletonModifier3D
## A FILLY IS NOT A SMALL MARE: beside a grown pony of the show she is mostly head, on a short neck and short legs
## (Apple Bloom, Sweetie Belle and Scootaloo by their sisters). The filly bodies come in a mare's proportions and were
## only made smaller. Her head, and the mane that hangs on it, is this much bigger for the rest of her.
const HEAD := 1.2
const NECK := 0.94
const HEADS := ["DEF_Head", "Head", "head", "DEF-head"]

var _of: Skeleton3D
var _head := -1
var _neck := -1


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if sk != _of:
		_of = sk
		_head = -1
		for n: String in HEADS:
			if _head < 0:
				_head = sk.find_bone(n)
		_neck = sk.get_bone_parent(_head) if _head >= 0 else -1
	if _head < 0:
		return
	sk.set_bone_pose_scale(_head, Vector3.ONE * HEAD)
	if _neck >= 0:
		sk.set_bone_pose_position(_head, sk.get_bone_pose_position(_head) * NECK)


## On `body` if she is one, off if not.
static func fit(body: Node3D, on: bool) -> void:
	# (Every body that is painted comes by here: it is somepony else's now, not its donor's (PonyVisuals._known writes a name after this).)
	if body.has_meta(&"whose_body"):
		body.set_meta(&"whose_body", &"")
	for sk: Skeleton3D in body.find_children("*", "Skeleton3D", true, false):
		var had := sk.get_node_or_null(^"FillyBuild")
		if on and had == null:
			var m: SkeletonModifier3D = load("res://actors/pony/filly_build.gd").new()
			m.name = "FillyBuild"
			sk.add_child(m)
			sk.move_child(m, 0)
		elif not on and had != null:
			had.free()
		return
