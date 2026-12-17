extends SkeletonModifier3D
## THE JAW ON THE BONE RIGS (owner, take 5, Rainbow Dash: "her lips not moving also weird").
## The ReVAmped rigs (Rainbow Dash, Fluttershy) have no face shapes: their mouth opens with
## the DEF_Jaw bone. PonyActing writes the jaw as a JawOpen weight for the shape rigs; this
## reads that same weight each frame and opens the jaw bone by it.

## How far a full JawOpen swings the jaw down, radians.
@export var max_open := deg_to_rad(22.0)
var acting: Node = null
var _jaw := -1


static func attach(sk: Skeleton3D, acting_node: Node) -> SkeletonModifier3D:
	var jaw := sk.find_bone("DEF_Jaw")
	if jaw < 0:
		return null
	var m = (load("res://encounters/jaw_talk.gd") as GDScript).new()
	m.name = "JawTalk"
	m.acting = acting_node
	m._jaw = jaw
	sk.add_child(m)
	return m


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or _jaw < 0 or acting == null:
		return
	var now: Dictionary = acting.get("_now")
	var open := 1.0  # JAWTEST
	if Engine.get_process_frames() % 15 == 0:
		print("JAWDBG open=%.2f bone=%d" % [open, _jaw])
	if open <= 0.001:
		return
	var gp := sk.get_bone_global_pose(_jaw)
	gp.basis = Basis(Vector3.RIGHT, open * max_open) * gp.basis
	sk.set_bone_global_pose(_jaw, gp)
