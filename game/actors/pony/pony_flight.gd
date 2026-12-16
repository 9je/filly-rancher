class_name PonyFlight
extends SkeletonModifier3D
## A PEGASUS IN THE AIR, the show's way (playtest/refs/derpy_flying): spread wings held high in
## a V beating fast and small, the body level and bobbing with each downstroke, hind legs tucked
## up and back, forelegs reaching forward. Layered over whatever clip plays (idle is fine), so
## no flight clip is exported; `amount` blends it in and out for take-off and landing.
##
## Rotations are made in her BODY's frame (the donor rigs face -Z, +X is her left... measured
## per side from the bones' rest positions), so the mirrored wing bones flap together.

## 0 grounded, 1 flying. Ease it yourself (or call take_off/land, which tween it).
@export_range(0.0, 1.0) var amount := 0.0
## Wing beats per second; the show's pegasi flutter fast when hovering.
@export var beat_hz := 3.4
## Degrees: the wings' rest angle above level, and the beat either side of it.
@export var wing_lift := 40.0
@export var wing_flap := 30.0
## How far the body rises and falls with each beat, metres (in her model space).
@export var bob := 0.035
## Degrees nose-down: she leans into the flight (the show draws her body near level).
@export var lean := 8.0
## The wind of flight on her mane and tail (the HairSpring's external force, in m/s): it
## streams them back and a little up, clear of the spread wings, instead of letting them
## drape through the wing roots as they hang when she stands (owner, 2026-12-15).
@export var wind := 2.0
@export var wind_lift := 2.6
## Freeze the cycle at a phase (radians) for stills; NAN runs it.
var hold_phase := NAN

## Leg tuck in degrees about her side-to-side axis; signs measured on the donor rig
## (scenes/test/face_closeup.gd flight sheet).
## Measured (scratchpad/fly_b1): negative reach swings a foreleg forward, positive bend folds
## the knee the natural way, positive tuck and fold trail the hind legs back.
@export var fore_reach := -58.0
@export var fore_bend := 38.0
@export var hind_tuck := 62.0
@export var hind_fold := 8.0
## Left and right differ a little, as drawn poses do (the show never mirrors a pose).
const SIDE_SPLIT := {"Left": [-10.0, 14.0, 6.0, -6.0], "Right": [8.0, -10.0, -5.0, 8.0]}

var _t := 0.0
var _side := {}  # wing root bone -> +1 / -1 (which side of her body it is on)
var _bones := {}


static func attach(body: Node) -> PonyFlight:
	var sks := body.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	var sk := sks[0] as Skeleton3D
	var have := sk.get_node_or_null(^"Flight") as PonyFlight
	if have != null:
		return have
	var f := PonyFlight.new()
	f.name = "Flight"
	sk.add_child(f)
	return f


## Spread the wings and ease into the air over `seconds` (or fold and come down).
func take_off(seconds: float = 0.35) -> void:
	PonyWings.set_spread(_body(), true)
	_planter(false)
	create_tween().tween_property(self, "amount", 1.0, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## `plant` hands her hooves back to the HoofPlanter; a scene that seats her (a sit clip) says no.
func land(seconds: float = 0.35, plant: bool = true) -> void:
	var tw := create_tween()
	tw.tween_property(self, "amount", 0.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		PonyWings.set_spread(_body(), false)
		_planter(plant))


func _body() -> Node:
	var sk := get_skeleton()
	return sk.get_parent() if sk != null else null


## The hoof planter pins hooves to the ground: off while she flies.
func _planter(on: bool) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for m in sk.find_children("*", "SkeletonModifier3D", false, false):
		if m.name == &"HoofPlanter":
			(m as SkeletonModifier3D).active = on


func _blow(sk: Skeleton3D) -> void:
	var spring := sk.get_node_or_null(^"HairSpring") as SpringBoneSimulator3D
	if spring == null:
		return
	var back := sk.global_basis.z.normalized()
	# Gusty, not a fixed blow: a held force sets the mane like a banner. Two sines a little
	# out of step make it ripple and lift with the wingbeats.
	var t := _t
	var gust := 1.0 + 0.35 * sin(t * 9.0) + 0.2 * sin(t * 23.0 + 1.3)
	var side := sk.global_basis.x.normalized() * (0.5 * sin(t * 6.0)) * wind
	spring.external_force = (back * wind * gust + side + Vector3.UP * wind_lift * (0.8 + 0.4 * sin(t * 11.0))) * amount


func _bone(n: String) -> int:
	if not _bones.has(n):
		var sk := get_skeleton()
		_bones[n] = sk.find_bone(n) if sk != null else -1
	return _bones[n]


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	_blow(sk)
	if amount <= 0.001:
		return
	# The frame's own delta, so a fixed-fps movie capture beats at the right speed.
	_t += clampf(get_process_delta_time(), 0.0, 0.1)
	var p := hold_phase if not is_nan(hold_phase) else _t * beat_hz * TAU
	var w := amount
	# Her body frame in skeleton space: forward -Z, up +Y, side +X.
	var fwd := Vector3(0, 0, -1)
	var side := Vector3(1, 0, 0)
	# Wings: shoulder, then elbow and hand lagging behind it, so the tip whips.
	for s in ["Left", "Right"]:
		var root := _bone(s + "Wing1")
		if root < 0:
			continue
		if not _side.has(root):
			_side[root] = signf(sk.get_bone_global_rest(root).origin.x)
		var sgn: float = _side[root]
		_turn(sk, root, fwd, -sgn * deg_to_rad(w * (wing_lift + wing_flap * sin(p))))
		_turn(sk, _bone(s + "Wing2"), fwd, -sgn * deg_to_rad(w * 0.45 * wing_flap * sin(p - 0.7)))
		_turn(sk, _bone(s + "Wing3"), fwd, -sgn * deg_to_rad(w * 0.35 * wing_flap * sin(p - 1.3)))
	# Legs: forelegs reach, hind legs tuck; a little swing with the beat keeps them alive.
	var swing := sin(p + 0.8) * 6.0
	for s in ["Left", "Right"]:
		var d: Array = SIDE_SPLIT[s]
		# The SFM rig: Shoulder is the blade, Forearm the upper leg, Hand the cannon.
		_turn(sk, _bone(s + "Shoulder"), side, deg_to_rad(w * 0.3 * fore_reach))
		_turn(sk, _bone(s + "Forearm"), side, deg_to_rad(w * (fore_reach + d[0] + swing)))
		_turn(sk, _bone(s + "Hand"), side, deg_to_rad(w * (fore_bend + d[1])))
		_turn(sk, _bone(s + "Thigh"), side, deg_to_rad(w * (hind_tuck + d[2] - swing)))
		_turn(sk, _bone(s + "Leg1"), side, deg_to_rad(w * (hind_fold + d[3])))
	# The body rides each downstroke up (the downstroke is the falling half of sin(p)),
	# leaning nose-down into the flight.
	var root_b := _bone("CON_Root")
	if root_b >= 0:
		var pos := sk.get_bone_pose_position(root_b)
		sk.set_bone_pose_position(root_b, pos + Vector3(0, w * bob * -cos(p), 0))
		_turn(sk, root_b, side, deg_to_rad(w * lean))


## Turn a bone about an axis given in skeleton space, after whatever pose it already has.
static func _turn(sk: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
	if bone < 0 or absf(angle) < 0.0001:
		return
	var parent := sk.get_bone_parent(bone)
	var pg := sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis()
	var a := (pg.inverse() * axis).normalized()
	var q := sk.get_bone_pose_rotation(bone)
	sk.set_bone_pose_rotation(bone, Quaternion(a, angle) * q)
