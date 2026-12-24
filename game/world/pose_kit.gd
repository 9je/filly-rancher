extends RefCounted
## Posing the canon ponies' skeleton by hand, over whatever clip is playing (world/cello_play.gd,
## world/chair_sit.gd): a frame of another clip laid over her body, and a leg put exactly on a point.

## The end of each hoof: its last bone, and where the bottom of the hoof is from there when she stands
## (skeleton space, which faces +Z).
const LEGS := {
	&"fore_r": [&"RightShoulder", &"RightForearm", &"RightBall", Vector3(0, -0.12, 0.03)],
	&"fore_l": [&"LeftShoulder", &"LeftForearm", &"LeftBall", Vector3(0, -0.12, 0.03)],
	&"hind_r": [&"RightThigh", &"RightLeg2", &"RightFoot", Vector3(0, -0.13, 0.03)],
	&"hind_l": [&"LeftThigh", &"LeftLeg2", &"LeftFoot", Vector3(0, -0.13, 0.03)]}


## The skeleton under `root` that has a pony's legs, or null (some other kind of body).
static func skeleton(root: Node) -> Skeleton3D:
	if root == null:
		return null
	for sk: Skeleton3D in root.find_children("*", "Skeleton3D", true, false):
		if sk.find_bone("RightShoulder") >= 0 and sk.find_bone("RightThigh") >= 0:
			return sk
	return null


static func animation(root: Node, clip: StringName) -> Animation:
	for a: AnimationPlayer in root.find_children("*", "AnimationPlayer", true, false):
		if a.has_animation(clip):
			# A chair is posed from the clip as it was made, not as it is laid on a floor (systems/low_clips.gd).
			var c := a.get_animation(clip)
			return c.get_meta(&"as_made", c)
	return null


## {bone: [position, rotation]} of a clip at `t`, without her face (she has her own), hair or tail.
static func frame_of(sk: Skeleton3D, clip: Animation, t: float) -> Dictionary:
	var out := {}
	var head := sk.find_bone("Head")
	for b in sk.get_bone_count():
		var up := sk.get_bone_parent(b)
		while up >= 0 and up != head:
			up = sk.get_bone_parent(up)
		if up < 0 and not String(sk.get_bone_name(b)).begins_with("Tail"):
			var rest := sk.get_bone_rest(b)
			out[b] = [rest.origin, rest.basis.get_rotation_quaternion()]
	if clip == null:
		return out
	for i in clip.get_track_count():
		var b := sk.find_bone(clip.track_get_path(i).get_concatenated_subnames())
		if not out.has(b):
			continue
		if clip.track_get_type(i) == Animation.TYPE_POSITION_3D:
			out[b][0] = clip.position_track_interpolate(i, t)
		elif clip.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			out[b][1] = clip.rotation_track_interpolate(i, t)
	return out


## Lay it over her, `k` of the way.
static func lay(sk: Skeleton3D, frame: Dictionary, k: float) -> void:
	for b: int in frame:
		sk.set_bone_pose_position(b, sk.get_bone_pose_position(b).lerp(frame[b][0], k))
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(frame[b][1], k))


## Turn a bone, and all that hangs on it, about an axis of the skeleton's own.
static func turn(sk: Skeleton3D, bone: StringName, axis: Vector3, a: float) -> void:
	var b := sk.find_bone(bone)
	if b < 0 or absf(a) < 0.0001:
		return
	var gp := sk.get_bone_global_pose(b)
	gp.basis = Basis(axis, a) * gp.basis
	sk.set_bone_global_pose(b, gp)


## Where the bottom of that hoof is (skeleton space).
static func hoof(sk: Skeleton3D, leg: StringName) -> Vector3:
	var b := sk.find_bone(LEGS[leg][2])
	return sk.get_bone_global_pose(b) * _sole(sk, leg, b)


static func _sole(sk: Skeleton3D, leg: StringName, b: int) -> Vector3:
	return sk.get_bone_global_rest(b).basis.inverse() * (LEGS[leg][3] as Vector3)


## Put the bottom of a hoof on `goal` (skeleton space), its knee toward `pole`: exactly, if she can reach.
static func reach(sk: Skeleton3D, leg: StringName, goal: Vector3, pole: Vector3) -> void:
	var top := sk.find_bone(LEGS[leg][0])
	var mid := sk.find_bone(LEGS[leg][1])
	var s := sk.get_bone_global_pose(top).origin
	var m := sk.get_bone_global_pose(mid).origin
	var tip := hoof(sk, leg)
	var a := s.distance_to(m)
	var b := m.distance_to(tip)
	var way := goal - s
	var d := clampf(way.length(), absf(a - b) + 0.002, a + b - 0.002)
	way = way.normalized()
	var side := (pole - way * pole.dot(way)).normalized()
	var along := (a * a - b * b + d * d) / (2.0 * d)
	var knee := s + way * along + side * sqrt(maxf(0.0, a * a - along * along))
	_swing(sk, top, m - s, knee - s)
	var m2 := sk.get_bone_global_pose(mid).origin
	_swing(sk, mid, hoof(sk, leg) - m2, s + way * d - m2)


static func _swing(sk: Skeleton3D, b: int, from: Vector3, to: Vector3) -> void:
	var gp := sk.get_bone_global_pose(b)
	gp.basis = Basis(Quaternion(from.normalized(), to.normalized())) * gp.basis
	sk.set_bone_global_pose(b, gp)
