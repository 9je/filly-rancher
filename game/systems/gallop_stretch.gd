extends RefCounted
## A GALLOP THAT REACHES (2026-12-22). The authored clip (tools/author_anims.py) keeps every hoof
## inside the 0.275 m a planted hoof may travel without skating, so for the whole cycle the legs
## only shuffled under her: at a run, and six abreast in a race, she looked to be gliding. But
## 42% of the cycle has nothing on the ground, and a leg in the air may go where it likes. So at
## load each leg gets a kick out behind as it leaves the ground and a long reach forward before
## it lands, and she rises a little through the two airborne spells. The planted frames are not
## touched: her footing is what it was.

## [bone on the PonySFM rig, on the Mane Six rig, when its hoof touches down (author_anims.py's
## GALLOP_FEET), kick back, reach forward]. Radians. Upper joints swing the leg; the lower ones
## straighten into the kick and the reach.
const LEGS := [
	["RightLeg1", "DEF_RearUpperLeg.R", 0.0 / 12.0, 0.72, 0.42],
	["LeftLeg1", "DEF_RearUpperLeg.L", 1.0 / 12.0, 0.72, 0.42],
	["RightShoulder", "DEF_FrontUpperLeg.R", 4.0 / 12.0, 0.5, 0.78],
	["LeftShoulder", "DEF_FrontUpperLeg.L", 5.0 / 12.0, 0.5, 0.78],
	["RightLeg2", "DEF_RearLowerLeg.R", 0.0 / 12.0, 0.3, 0.0],
	["LeftLeg2", "DEF_RearLowerLeg.L", 1.0 / 12.0, 0.3, 0.0],
	["RightForearm", "DEF_LowerFrontLeg.R", 4.0 / 12.0, 0.45, 0.25],
	["LeftForearm", "DEF_LowerFrontLeg.L", 5.0 / 12.0, 0.45, 0.25],
]
const STANCE := 1.0 / 6.0
const BODY := "CON_Belly"
const RISE := 0.075
const Retarget := preload("res://systems/retarget.gd")

static var enabled := true


## `ready` is a plan() made ahead; without one it is made here.
static func apply(pony: Node3D, ready := {}) -> void:
	var clip := _clip_of(pony)
	if clip == null:
		return
	var todo := ready if not ready.is_empty() else plan(pony)
	clip.set_meta(&"stretched", true)
	for ti: int in todo.get("turns", {}):
		_rekey(clip, ti, todo["turns"][ti])
	for k: int in todo.get("rises", {}):
		clip.track_set_key_value(todo["belly"], k, todo["rises"][k])


## Her gallop if it is still the authored one, or null. The clip is shared by every copy of this
## model: once is enough.
static func _clip_of(pony: Node3D) -> Animation:
	var anim := pony.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if not enabled or anim == null or not anim.has_animation(&"gallop"):
		return null
	var clip := anim.get_animation(&"gallop")
	return null if clip.has_meta(&"stretched") else clip


## The keys the longer gallop needs: {turns: {track: keys}, belly: track, rises: {key: value}}.
## The sums are the slow part (5 to 12 ms a model) and only read, so a worker may do them
## (PonyVisuals.order); apply() then writes them into the shared clip on the main thread.
static func plan(pony: Node3D) -> Dictionary:
	var clip := _clip_of(pony)
	if clip == null:
		return {}
	var out := {"turns": {}, "belly": -1, "rises": {}}
	var found := pony.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return out
	var sk := found[0] as Skeleton3D
	var frames := 24
	var poses: Array = []
	for f in frames + 1:
		poses.append(Retarget._globals(sk, clip, clip.length * f / frames))
	for leg: Array in LEGS:
		var bone: String = leg[0] if sk.find_bone(leg[0]) >= 0 else leg[1]
		var b := sk.find_bone(bone)
		var ti := _track(clip, bone, Animation.TYPE_ROTATION_3D)
		if b < 0 or ti < 0:
			continue
		var up := sk.get_bone_parent(b)
		var keys: Array[Quaternion] = []
		for f in frames + 1:
			var u := fposmod(float(f % frames) / frames - float(leg[2]), 1.0)
			var swing := (u - STANCE) / (1.0 - STANCE)
			var a := float(leg[3]) * _bump(swing, 0.0, 0.42) - float(leg[4]) * _bump(swing, 0.36, 1.0)
			var parent := ((poses[f] as Array)[up] as Transform3D).basis.get_rotation_quaternion()
			var here := ((poses[f] as Array)[b] as Transform3D).basis.get_rotation_quaternion()
			# Round her own side to side axis, whatever way this rig's bone is turned.
			keys.append((parent.inverse() * Quaternion(Vector3.RIGHT, a) * here).normalized())
		out["turns"][ti] = keys
	var bt := _track(clip, BODY, Animation.TYPE_POSITION_3D)
	out["belly"] = bt
	if bt >= 0:
		for k in clip.track_get_key_count(bt):
			var t := clip.track_get_key_time(bt, k) / clip.length
			var lift := RISE * _bump(t, 7.0 / 12.0, 1.0) + RISE * 0.4 * _bump(t, 0.25, 4.0 / 12.0)
			out["rises"][k] = (clip.track_get_key_value(bt, k) as Vector3) + _up_for(sk) * lift
	return out


## 0 at `a` and `b`, 1 half way, flat at both ends.
static func _bump(x: float, a: float, b: float) -> float:
	if x <= a or x >= b:
		return 0.0
	return pow(sin(PI * (x - a) / (b - a)), 2.0)


static func _track(clip: Animation, bone: String, type: int) -> int:
	for i in clip.get_track_count():
		if clip.track_get_type(i) == type and String(clip.track_get_path(i)).get_slice(":", 1) == bone:
			return i
	return -1


static func _rekey(clip: Animation, ti: int, keys: Array[Quaternion]) -> void:
	for k in range(clip.track_get_key_count(ti) - 1, -1, -1):
		clip.track_remove_key(ti, k)
	for k in keys.size():
		clip.rotation_track_insert_key(ti, clip.length * k / (keys.size() - 1), keys[k])


## Up, in the frame the body bone's position is keyed in (its parent's).
static func _up_for(sk: Skeleton3D) -> Vector3:
	var p := sk.get_bone_parent(sk.find_bone(BODY))
	var q := sk.get_bone_global_rest(p).basis.get_rotation_quaternion() if p >= 0 else Quaternion.IDENTITY
	return q.inverse() * Vector3.UP
