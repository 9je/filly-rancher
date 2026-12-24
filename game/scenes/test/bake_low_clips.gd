extends SceneTree
## Bakes data/low_clips.json (systems/low_clips.gd): how far each leg folds, and how each tail and
## long mane lies, in the clips that take a pony down.
## godot --headless --path game -s res://scenes/test/bake_low_clips.gd   ->   LOWCLIPS_BAKE_DONE

const LowClips := preload("res://systems/low_clips.gd")
const SkinFloor := preload("res://scenes/test/skin_floor.gd")
const Retarget := preload("res://systems/retarget.gd")
const Rig := preload("res://scripts/pony_rig.gd")

## The joints that fold, by rig; one pony stands for each (every body of a kind is the same).
const LEGS := {
	"cast": ["lyra", [["LeftShoulder", "LeftForearm", "LeftHand"], ["RightShoulder", "RightForearm", "RightHand"],
		["LeftLeg1", "LeftLeg2", "LeftFoot"], ["RightLeg1", "RightLeg2", "RightFoot"]]],
	"tall": ["mane_allgood", [["LeftShoulder", "LeftForearm", "LeftHand"], ["RightShoulder", "RightForearm", "RightHand"],
		["LeftLeg1", "LeftLeg2", "LeftFoot"], ["RightLeg1", "RightLeg2", "RightFoot"]]],
	"mane_six": ["fluttershy", [["DEF_FrontUpperLeg.L", "DEF_LowerFrontLeg.L", "DEF_FrontHoof.L"],
		["DEF_FrontUpperLeg.R", "DEF_LowerFrontLeg.R", "DEF_FrontHoof.R"],
		["DEF_RearUpperLeg.L", "DEF_RearLowerLeg.L", "DEF_RearHoof.L"],
		["DEF_RearUpperLeg.R", "DEF_RearLowerLeg.R", "DEF_RearHoof.R"]]],
}
## Where the body goes up a little as well (m): its own belly, or legs with no room to fold.
const LIFT := {
	"cast": {"cower": 0.12, "sit": 0.0, "lie": 0.03, "sleep": 0.04},
	"tall": {"cower": 0.31, "sit": 0.245, "lie": 0.03, "sleep": 0.04},
	"mane_six": {"cower": 0.0, "sit": 0.0, "lie": 0.05, "sleep": 0.03},
}
## The long-legged body on the cast's clips stood 24 cm deep in all of them: it goes up in the rest.
const RISE := {"tall": 0.245}
## A tail comes down in a curve: each joint may lose this much of its height over the floor. The
## first that keeps all of it off the floor is taken: a thick tail has to come down more slowly.
const FALLS: Array[float] = [0.8, 0.75, 0.7, 0.65, 0.6, 0.55, 0.5, 0.45, 0.4, 0.35, 0.3, 0.25, 0.2]
const THROUGH := 0.005
## Along the floor it bends a little to one side, a joint at a time (degrees).
const CURL := {"cower": 3.0, "sit": 5.0, "lie": 8.0, "sleep": 9.0}
const CLEAR := 0.012
## A tail's springs let it hang this much lower than it is keyed.
const HANGS := 0.02

var _side := Vector3.RIGHT
## How far round each tail joint has bent along the floor: the next keeps to it.
var _yaw := {}
var _fall := FALLS[0]


func _initialize() -> void:
	LowClips.enabled = false
	var out := {"legs": {}, "hair": {}}
	for fam: String in LEGS:
		var pony := _pony("res://assets/converted/ponies/%s.glb" % LEGS[fam][0])
		out["legs"][fam] = _legs(pony, fam)
		pony.free()
	for f in ResourceLoader.list_directory("res://assets/converted/ponies/"):
		if f.ends_with(".glb"):
			_hair_of("res://assets/converted/ponies/" + f, out)
	for id in DonorTable.HAIR_ONLY:
		_hair_of(DonorTable.part_path(id), out)
	var file := FileAccess.open(LowClips.PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(out, "", true))
	file.close()
	print("LOWCLIPS_BAKE_DONE models=%d" % out["hair"].size())
	quit(0)


func _pony(path: String) -> Node3D:
	var pony: Node3D = (load(path) as PackedScene).instantiate()
	if pony.get_node_or_null(^"AnimationPlayer") != null:
		Retarget.dress(pony, path)
	return pony


## The clip's pose, half way through its breath.
func _pose(sk: Skeleton3D, clip: Animation) -> Array:
	return Retarget._globals(sk, clip, clip.length * 0.25)


func _under(sk: Skeleton3D, bone: int) -> Array[int]:
	var out: Array[int] = [bone]
	var i := 0
	while i < out.size():
		out.append_array(sk.get_bone_children(out[i]))
		i += 1
	return out


func _turn(pose: Array, bones: Array[int], pivot: Vector3, q: Quaternion) -> void:
	for b in bones:
		var g: Transform3D = pose[b]
		pose[b] = Transform3D(Basis(q) * g.basis, pivot + q * (g.origin - pivot))


func _local(sk: Skeleton3D, pose: Array, b: int) -> Quaternion:
	var p := sk.get_bone_parent(b)
	var parent := (pose[p] as Transform3D).basis.get_rotation_quaternion() if p >= 0 else Quaternion.IDENTITY
	return (parent.inverse() * (pose[b] as Transform3D).basis.get_rotation_quaternion()).normalized()


func _legs(pony: Node3D, fam: String) -> Dictionary:
	var anim: AnimationPlayer = pony.get_node(^"AnimationPlayer")
	var skin := SkinFloor.new(pony)
	var sk := skin.sk
	var out := {}
	var idle := _pose(sk, anim.get_animation(&"idle"))
	for clip in LowClips.CLIPS:
		var pose := _pose(sk, anim.get_animation(clip))
		var before := pose.duplicate()
		var belly := sk.find_bone(LowClips.BODY)
		var up: Vector3 = skin.space.basis.inverse() * Vector3(0, LIFT[fam][String(clip)], 0)
		for b in _under(sk, belly):
			pose[b] = (pose[b] as Transform3D).translated(up)
		var p := sk.get_bone_parent(belly)
		if p >= 0:
			up = (pose[p] as Transform3D).basis.inverse() * up
		var row := {"lift": _arr3(up)}
		for leg: Array in LEGS[fam][1]:
			_fold(skin, pose, leg, idle if clip in [&"cower", &"sit"] else [])
			for bone: String in leg:
				var b := sk.find_bone(bone)
				row[bone] = _arr(_local(sk, pose, b) * _local(sk, before, b).inverse())
		out[String(clip)] = row
	if RISE.has(fam):
		var p := sk.get_bone_parent(sk.find_bone(LowClips.BODY))
		var up: Vector3 = skin.space.basis.inverse() * Vector3(0, RISE[fam], 0)
		out["rise"] = _arr3((idle[p] as Transform3D).basis.inverse() * up if p >= 0 else up)
	return out


## The least turning of three joints that lays the leg on the floor and leaves its hoof about
## where it was.
func _fold(skin: SkinFloor, pose: Array, leg: Array, stands: Array) -> void:
	var sk := skin.sk
	var ids: Array[int] = []
	var under: Array = []
	for n: String in leg:
		ids.append(sk.find_bone(n))
		under.append(_under(sk, ids[-1]))
	var mine: Array = []
	for v: Array in skin.verts:
		if v[0] in under[0]:
			mine.append(v)
	var hoof: Vector3 = (pose[ids[2]] as Transform3D).origin
	var lies := INF
	for v: Array in mine:
		lies = minf(lies, (skin.space * SkinFloor.point(v, pose)).y)
	if absf(lies) < 0.02:
		return
	# A hoof she stands on (`stands`: her standing pose) goes back to its sole.
	var tipped := 0.0
	if not stands.is_empty():
		var off := ((pose[ids[2]] as Transform3D).basis * (stands[ids[2]] as Transform3D).basis.inverse()).get_rotation_quaternion()
		tipped = wrapf(2.0 * atan2(off.x, off.w), -PI, PI)
	var cost := func(turns: Array) -> float:
		var now := pose.duplicate()
		for j in 3:
			_turn(now, under[j], (now[ids[j]] as Transform3D).origin, Quaternion(_side, turns[j]))
		var low := INF
		for v: Array in mine:
			low = minf(low, (skin.space * SkinFloor.point(v, now)).y)
		var slid := ((now[ids[2]] as Transform3D).origin - hoof)
		slid.y = 0.0
		var c := pow(maxf(0.0, 0.004 - low), 2.0) * 2000.0 + pow(maxf(0.0, low - 0.01), 2.0) * 300.0 + slid.length_squared() * 1.5
		for t: float in turns:
			c += t * t * 0.12
		if not stands.is_empty():
			c += pow(tipped + float(turns[0]) + float(turns[1]) + float(turns[2]), 2.0) * 0.6
		return c
	var best: Array = [0.0, 0.0, 0.0]
	var least: float = cost.call(best)
	for a in [-0.6, 0.0, 0.6]:
		for b in [-0.8, 0.0, 0.8]:
			var at: Array = [a, b, 0.0]
			var c: float = cost.call(at)
			var step := 0.3
			while step > 0.004:
				var moved := false
				for j in 3:
					for way in [-step, step]:
						var to := at.duplicate()
						to[j] = clampf(to[j] + way, -1.7, 1.7)
						var d: float = cost.call(to)
						if d < c:
							c = d
							at = to
							moved = true
				if not moved:
					step *= 0.5
			if c < least:
				least = c
				best = at
	for j in 3:
		_turn(pose, under[j], (pose[ids[j]] as Transform3D).origin, Quaternion(_side, best[j]))
	print("LEG %s %s cost %.3f" % [leg[0], best.map(func(x: float) -> float: return snappedf(x, 0.01)), least])


func _hair_of(path: String, out: Dictionary) -> void:
	# Hair with no body of its own is laid on the cast's, grafted as the game does.
	var tag := ""
	var pony: Node3D
	if path.begins_with(DonorTable.HAIR_DIR):
		var id := path.get_file().get_basename()
		tag = "@" + id
		pony = _pony("res://assets/converted/ponies/%s.glb" % LEGS["cast"][0])
		for kind in [&"mane", &"tail"]:
			PartGraft.graft(pony, kind, StringName(id))
	else:
		pony = _pony(path)
	var skin := SkinFloor.new(pony)
	var sk := skin.sk
	var fam := LowClips.family(sk, path)
	var anim: AnimationPlayer = pony.get_node(^"AnimationPlayer")
	var idle := _pose(sk, anim.get_animation(&"idle"))
	var rows := {}
	var line := ""
	for clip in LowClips.CLIPS:
		var stood := _pose(sk, anim.get_animation(clip))
		for b in _under(sk, sk.find_bone(LowClips.BODY)):
			stood[b] = (stood[b] as Transform3D).translated(Vector3(0, LIFT[fam][String(clip)], 0))
		var own := func(tail: bool) -> Callable:
			return func(n: String) -> bool: return Rig.is_hair_bone(n) and n.ends_with(tag) and n.to_lower().contains("tail") == tail
		var was: float = skin.lowest(stood, own.call(true))
		var pose: Array = []
		var row := {}
		var best := -INF
		for fall in FALLS:
			_fall = fall
			_yaw.clear()
			var now := stood.duplicate()
			var moved := {}
			for b in sk.get_bone_count():
				var n := sk.get_bone_name(b)
				if not Rig.is_hair_bone(n) or Rig.is_control_bone(n) or not n.ends_with(tag):
					continue
				var tail := n.to_lower().contains("tail")
				if _lay(skin, now, idle, b, tail, float(CURL[String(clip)])) or tail:
					moved[n] = true
			var low := skin.lowest(now, own.call(true))
			var score := (low - 0.005) * 3.0 if low < 0.005 else -maxf(0.0, low - 0.045)
			if score > best + 0.003:
				best = score
				pose = now
				row = moved
			if low > THROUGH:
				break
		if clip != &"cower":
			_let_down(skin, pose, own.call(true), tag)
		var kept := {}
		for n: String in row:
			kept[n.trim_suffix(tag)] = _arr(_local(sk, pose, sk.find_bone(n)))
		rows[String(clip)] = kept
		line += " | %s tail %.2f -> %.2f mane %.2f" % [clip, was, skin.lowest(pose, own.call(true)), skin.lowest(pose, own.call(false))]
	out["hair"][path] = rows
	print("HAIR %s%s" % [path.trim_prefix("res://assets/"), line])
	pony.free()


## A tail held off the floor by its thickest part comes down whole, from the root, a few degrees at most.
func _let_down(skin: SkinFloor, pose: Array, tail: Callable, tag: String) -> void:
	var sk := skin.sk
	var top := -1
	for b in sk.get_bone_count():
		var n := sk.get_bone_name(b)
		if top < 0 and tail.call(n) and not Rig.is_control_bone(n) and n.ends_with(tag):
			top = b
	if top < 0:
		return
	var axis := skin.space.basis.inverse() * Vector3(1, 0, 0)
	for i in 14:
		if skin.lowest(pose, tail) < 0.045:
			return
		_turn(pose, _under(sk, top), (pose[top] as Transform3D).origin, Quaternion(axis.normalized(), deg_to_rad(1.0)))


## Joint `b` turned up just enough that its own hair clears the floor and, in a tail, that it comes
## down in a curve. True if it moved.
func _lay(skin: SkinFloor, pose: Array, idle: Array, b: int, tail: bool, curl: float) -> bool:
	var sk := skin.sk
	var parent := sk.get_bone_parent(b)
	var under := _under(sk, b)
	var head: Vector3 = (pose[b] as Transform3D).origin
	var inner := parent >= 0 and sk.get_bone_name(parent).to_lower().contains("tail")
	if tail and inner:
		# She sat down; her tail still arches as it does when she stands.
		var here := (pose[b] as Transform3D).basis.get_rotation_quaternion()
		var there := (idle[b] as Transform3D).basis.get_rotation_quaternion()
		var bend := Quaternion(Vector3.UP, float(_yaw.get(parent, 0.0)))
		_turn(pose, under, head, here.slerp((bend * there).normalized(), 0.8) * here.inverse())
	var mine: Array = []
	for v: Array in skin.verts:
		if v[0] == b:
			mine.append(v)
	# Where this joint ends: the next one, or its farthest hair.
	var next := -1
	var most := 0
	for c in sk.get_bone_children(b):
		var size := _under(sk, c).size()
		if size > most:
			most = size
			next = c
	var end := Vector3.ZERO
	if next >= 0:
		end = (pose[next] as Transform3D).origin
	else:
		var far := -1.0
		for v: Array in mine:
			var p := SkinFloor.point(v, pose)
			if p.distance_to(head) > far:
				far = p.distance_to(head)
				end = p
		if far < 0.0:
			return false
	var dir := (end - head).normalized()
	var axis := dir.cross(Vector3.UP)
	if tail:
		# Always out behind her, never back in under her, however the arch hangs.
		axis = Quaternion(Vector3.UP, float(_yaw.get(parent, 0.0))) * (skin.space.basis.inverse() * Vector3(-1, 0, 0))
	elif axis.length() < 0.2:
		axis = _side
	axis = axis.normalized()
	var good := func(turn: float) -> float:
		var q := Quaternion(axis, turn)
		var low := INF
		for v: Array in mine:
			var p := Vector3.ZERO
			var w := 0.0
			for pull: Array in v[1]:
				var at: Vector3 = (pose[pull[0]] as Transform3D) * (pull[2] as Vector3)
				if pull[0] in under:
					at = head + q * (at - head)
				p += at * float(pull[1])
				w += pull[1]
			low = minf(low, (p / w).y - CLEAR - (HANGS if tail else 0.0))
		if tail and head.y > 0.04:
			var e := head + q * (end - head)
			low = minf(low, e.y - head.y * (1.0 - _fall))
		return low
	var best := 0.0
	var most_clear := -INF
	for i in 61:
		var a := deg_to_rad(i * 2.0)
		var c: float = good.call(a)
		if c > most_clear + 0.0005:
			most_clear = c
			best = a
		if c >= 0.0:
			best = a
			break
	var q := Quaternion(axis, best)
	if tail:
		var more := deg_to_rad(curl) if head.y < 0.2 else 0.0
		q = Quaternion(Vector3.UP, more) * q
		_yaw[b] = float(_yaw.get(parent, 0.0)) + more
	_turn(pose, under, head, q)
	return best > 0.001


func _arr(q: Quaternion) -> Array:
	return [snappedf(q.x, 0.0001), snappedf(q.y, 0.0001), snappedf(q.z, 0.0001), snappedf(q.w, 0.0001)]


func _arr3(v: Vector3) -> Array:
	return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)]
