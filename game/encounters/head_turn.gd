extends SkeletonModifier3D
## TURNS HER HEAD, over whatever clip plays: `pitch` tips it down (radians, + is down), `yaw`
## swings it round (+ is to her left), `roll` cocks it. Shared between neck and skull so the
## neck bends instead of the head coming off its line. Works on both rig families (skeleton
## space: she faces +Z, Y is up). On a stage actor or on a pony in the game alike.

@export var pitch := 0.0
@export var yaw := 0.0
@export var roll := 0.0
var _neck := -1
var _head := -1


static func attach(body: Node) -> SkeletonModifier3D:
	var sks := body.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	var sk := sks[0] as Skeleton3D
	var h: SkeletonModifier3D = (load("res://encounters/head_turn.gd") as GDScript).new()
	h.name = "HeadTurn"
	h.set("_neck", maxi(sk.find_bone("Neck"), sk.find_bone("DEF_Neck1")))
	h.set("_head", sk.find_bone("Head") if sk.find_bone("Head") >= 0 else sk.find_bone("DEF_Head"))
	sk.add_child(h)
	return h


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or (pitch == 0.0 and yaw == 0.0 and roll == 0.0):
		return
	_turn(sk, _neck, 0.5)
	_turn(sk, _head, 0.5)


func _turn(sk: Skeleton3D, bone: int, share: float) -> void:
	if bone < 0:
		return
	var gp := sk.get_bone_global_pose(bone)
	gp.basis = Basis(Vector3.UP, yaw * share) * Basis(Vector3.RIGHT, pitch * share) \
		* Basis(Vector3.BACK, roll * share) * gp.basis
	sk.set_bone_global_pose(bone, gp)


## Ease one of the three to `to` over `secs`, after `wait`.
func move(what: String, to: float, secs: float, wait := 0.0) -> Tween:
	var tw := create_tween()
	if wait > 0.0:
		tw.tween_interval(wait)
	tw.tween_property(self, what, to, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw
