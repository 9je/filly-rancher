extends SkeletonModifier3D
## HOW FLUTTERBAT HOLDS HERSELF (world/flutterbat.gd; "Bats!"). `hang` 1: upright on her tail, which is wound round a branch below
## her (stood on her head by whoever hangs her up), forelegs and hind legs drawn up, her mane straight out from the crown of her head,
## which is straight down once she hangs. `hang` 0: on her wings, looking at you, and her mane is left to its springs.
## Only bones are turned: the pony is the one she always is. Goes after everything else on the skeleton.

## Turned about her side-to-side axis, degrees, nose up; what is not named goes with what it grows on. [hanging, on the wing]
const TURN := {
	"DEF_Chest1": [82, 38], "DEF_Chest2": [66, 34], "DEF_Hip": [86, 40],
	"DEF_Neck1": [22, 18], "DEF_Neck2": [2, 6], "DEF_Head": [8, -4],
	"DEF_Shoulder.L": [35, 40], "DEF_Shoulder.R": [35, 40],
	"DEF_FrontUpperLeg.L": [8, 62], "DEF_FrontUpperLeg.R": [8, 50],
	"DEF_LowerFrontLeg.L": [168, -28], "DEF_LowerFrontLeg.R": [168, -40],
	"DEF_FrontHoof.L": [176, -48], "DEF_FrontHoof.R": [176, -60],
	"DEF_Thigh.L": [122, 24], "DEF_Thigh.R": [122, 34],
	"DEF_RearUpperLeg.L": [62, 0], "DEF_RearUpperLeg.R": [62, 8],
	"DEF_RearLowerLeg.L": [172, -16], "DEF_RearLowerLeg.R": [172, -6],
	"DEF_RearHoof.L": [176, -40], "DEF_RearHoof.R": [176, -30],
}
## Which way each bone of a lock points (x, y, z; she faces -z, and up is down).
const LOCKS := {
	"DEF_Mane1-": [Vector3(-0.1, 0.7, 0.7), Vector3(0.0, 1, -0.15), Vector3(0.05, 1, -0.45), Vector3(0.12, 1, -0.5), Vector3(0.1, 1, -0.35),
		Vector3(-0.1, 1, -0.05), Vector3(-0.2, 1, 0.1), Vector3(0.2, 1, 0.1)],
	"DEF_Hair": [Vector3(0.55, 0.85, 0.0), Vector3(-0.3, 1, 0.15), Vector3(-0.35, 1, 0.3), Vector3(-0.22, 1, 0.3), Vector3(-0.05, 1, 0.15),
		Vector3(0.05, 1, 0.05), Vector3(0.2, 1, 0.0), Vector3(-0.1, 1, 0.0)],
}
## Her tail, thinner than it is, or it does not go round; and her ears a size larger: a bat's.
const TAIL := 0.62
const EARS := 1.22
const LOCK_FULL := 1.25
const LOCK_END := 0.74

var hang := 1.0
## The branch, where she is: its middle, how thick with her tail on it, and which way it runs.
var branch := Vector3(0, 0.2, 0.05)
var round_it := 0.17
var along := Vector3.RIGHT

## [bone, hanging: turn, place, size, on the wing: turn or null (it is left as it was)]
var _turns: Array = []


func ready_for(sk: Skeleton3D) -> void:
	_turns.clear()
	# (The rig faces the other way than she does.)
	var out: Basis = (sk.get_parent() as Node3D).transform.basis.orthonormalized() * sk.transform.basis.orthonormalized() \
		if not sk.is_inside_tree() else _holder(sk).global_basis.orthonormalized().inverse() * sk.global_basis.orthonormalized()
	var hung := _pose(sk, out, 0)
	var fly := _pose(sk, out, 1)
	for b in sk.get_bone_count():
		var n := sk.get_bone_name(b)
		var hair := n.begins_with("DEF_Mane") or n.begins_with("DEF_Hair") or n.begins_with("DEF_Tail")
		if hair or n == "DEF_Ear1.L" or n == "DEF_Ear1.R":
			_turns.append([b, hung[b][0], hung[b][1], null])
		elif TURN.has(n):
			_turns.append([b, hung[b][0], hung[b][1], fly[b][0]])


func _holder(sk: Node) -> Node3D:
	var n := sk
	while n != null and not n is StageActor:
		n = n.get_parent()
	return n as Node3D if n != null else sk.get_parent() as Node3D


## Every bone's own turn and size for one of the two, from her at rest.
func _pose(sk: Skeleton3D, out: Basis, which: int) -> Array:
	var whole: Array[Transform3D] = []
	var own := []
	var size := PackedFloat32Array()
	var tail := _round_the_branch
	var on := 0.0
	for b in sk.get_bone_count():
		var n := sk.get_bone_name(b)
		var p := sk.get_bone_parent(b)
		var rest := out * sk.get_bone_global_rest(b).basis.orthonormalized()
		var was_p := out * sk.get_bone_global_rest(p).basis.orthonormalized() if p >= 0 else Basis()
		var at_p := whole[p] if p >= 0 else Transform3D()
		var k := size[p] if p >= 0 else 1.0
		# (Where it is: it stays at the same place on what it grows on.)
		var apart := out * (sk.get_bone_global_rest(b).origin - (sk.get_bone_global_rest(p).origin if p >= 0 else Vector3.ZERO))
		var with_p := at_p.basis * was_p.inverse()
		var at := at_p.origin + with_p * apart * k
		var turn := with_p
		if TURN.has(n):
			turn = Basis(Vector3.RIGHT, deg_to_rad(TURN[n][which]))
		elif which == 0:
			for lock: String in LOCKS:
				if n.begins_with(lock):
					var i := int(n.trim_prefix(lock)) - 1
					turn = whole_head(whole, sk, out) * _swung(rest, LOCKS[lock][mini(i, 7)])
					# (Full where it grows, and to a point.)
					if i == 0:
						k *= LOCK_FULL
					elif i >= 3 and i <= 6:
						k *= LOCK_END
			if n.begins_with("DEF_Tail1-"):
				if n == "DEF_Tail1-1":
					k = TAIL
					on = 0.0
				var next := sk.find_bone("DEF_Tail1-%d" % (int(n.trim_prefix("DEF_Tail1-")) + 1))
				var long := (sk.get_bone_global_rest(next).origin - sk.get_bone_global_rest(b).origin).length() * k if next >= 0 else 0.1
				on += long
				turn = _swung(rest, (tail.call(on) - at).normalized())
		if n.begins_with("DEF_Ear1"):
			k = EARS
		size.append(k)
		whole.append(Transform3D(turn * rest, at))
		var local := (at_p.basis.inverse() * (turn * rest)).orthonormalized()
		own.append([local.get_rotation_quaternion(), k / (size[p] if p >= 0 else 1.0)])
	return own


func whole_head(whole: Array[Transform3D], sk: Skeleton3D, out: Basis) -> Basis:
	var h := sk.find_bone("DEF_Head")
	return whole[h].basis * (out * sk.get_bone_global_rest(h).basis.orthonormalized()).inverse()


## The turn that brings a bone (it lies along its y) to point `to`: first in the plane she is the same on both sides of, then the rest.
static func _swung(rest: Basis, to: Vector3) -> Basis:
	var from := rest.y.normalized()
	to = to.normalized()
	var a := atan2(from.z, from.y)
	var b := atan2(to.z, to.y)
	var first := Basis(Vector3.RIGHT, angle_difference(a, b))
	return Basis(Quaternion((first * from).normalized(), to)) * first


## How her tail goes, `s` on from its root: down behind the branch, under it and round, and a little along it.
func _round_the_branch(s: float) -> Vector3:
	const DROP := 0.4
	var across := along.cross(Vector3.UP).normalized()
	if across.z < 0.0:
		across = -across
	var start := branch + across * round_it
	if s < DROP:
		var root := Vector3(0, 0.71, 0.25)
		return root.lerp(start, s / DROP)
	var a := (s - DROP) / round_it
	return branch + (across * cos(a) - Vector3.UP * sin(a)) * round_it + along * 0.05 * a


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if _turns.is_empty():
		ready_for(sk)
	for e: Array in _turns:
		var from: Quaternion = e[3] if e[3] != null else sk.get_bone_pose_rotation(e[0])
		# (Mane and tail let go first: what hangs down on her head stands straight up once she is the right way round.)
		var hair: bool = e[3] == null and not sk.get_bone_name(e[0]).begins_with("DEF_Ear")
		sk.set_bone_pose_rotation(e[0], from.slerp(e[1], smoothstep(0.7, 1.0, hang) if hair else hang))
		sk.set_bone_pose_scale(e[0], Vector3.ONE * lerpf(1.0 if e[3] != null or not sk.get_bone_name(e[0]).begins_with("DEF_Ear") else e[2], e[2], hang))
		if e[3] != null:
			sk.set_bone_pose_position(e[0], sk.get_bone_rest(e[0]).origin)
