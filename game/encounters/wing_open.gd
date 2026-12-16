extends SkeletonModifier3D
## WINGS OPEN, FOR THE RIGS WITH NO SPREAD-WING MESH (the ReVAmped family: Rainbow Dash,
## Fluttershy). Their rest pose holds the wings out flat (tips 0.9 m out, measured); the clips
## fold them. This puts every wing bone back to rest and flaps the whole wing at its base.
## Blended by `influence`, so a scene tweens the wings open and shut. Skeleton space faces
## +Z, so a turn about +Z lifts the left (+X) wing and a turn about -Z the right.

## Beats a second and how far up and down each beat goes (radians).
@export var rate := 3.2
@export var swing := deg_to_rad(32.0)
## Held up a little through the beat, like the show's pegasi in flight.
@export var lift := deg_to_rad(12.0)

var _bones: Array[int] = []
var _bases: Array[int] = []
var _t := 0.0


static func attach(sk: Skeleton3D) -> SkeletonModifier3D:
	var s = (load("res://encounters/wing_open.gd") as GDScript).new()
	s.name = "WingOpen"
	s.influence = 0.0
	sk.add_child(s)
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if "Wing" in n:
			s._bones.append(i)
			if n.begins_with("DEF_WingBase"):
				s._bases.append(i)
	return s


func _process_modification() -> void:
	_t += get_process_delta_time()
	var sk := get_skeleton()
	if sk == null:
		return
	for b in _bones:
		sk.set_bone_pose(b, sk.get_bone_rest(b))
	var a := lift + swing * sin(_t * TAU * rate)
	for b in _bases:
		var left := sk.get_bone_name(b).ends_with(".L")
		var gp := sk.get_bone_global_pose(b)
		gp.basis = Basis(Vector3.BACK, a if left else -a) * gp.basis
		sk.set_bone_global_pose(b, gp)
