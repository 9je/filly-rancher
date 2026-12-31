extends SkeletonModifier3D
## HOW THE PLAYER SMASHES A BARREL, on each of her bodies (world/barrels.gd; no body of hers has a clip for it). Laid over
## whatever she does, on the bones PonyFlight uses. From the show's pictures (mlp.fandom.com, looked at 2026-12-31):
##   buck    "Fall Weather Friends", the bell: forelegs planted, head low and looking round at it, both hind legs straight out.
##   gust    no picture of one on the ground; "Hurricane Fluttershy": wings up and back, then all of them at once, forward.
##   toss    a unicorn's head goes up with what she lifts, and down after what she throws.
## Skeleton space faces +Z with +X her side: a positive turn about +X swings a hanging leg back and puts her nose down.

const Me := preload("res://encounters/smash_pose.gd")
## 0 to 1, set by whoever plays it.
var coil := 0.0
var kick := 0.0
## Where she looks while she bucks: -1 over her right side, 1 over her left.
var look := 1.0
## Wings: -1 up and back, 0 as they are, 1 right through and forward; and how far out they are at all.
var wings := 0.0
var spread := 0.0
## Her head: up (over 0) and down.
var toss := 0.0
var _bones := {}
var _planting: Array[SkeletonModifier3D] = []


static func attach(player: Node3D) -> SkeletonModifier3D:
	var all := player.find_children("*", "Skeleton3D", true, false)
	for sk: Skeleton3D in all:
		if sk.is_queued_for_deletion():
			continue
		var had := sk.get_node_or_null(^"SmashPose") as SkeletonModifier3D
		if had != null:
			return had
		var p := Me.new()
		p.name = "SmashPose"
		p.active = false
		sk.add_child(p)
		return p
	return null


## Her hooves are hers: the planter would pull a leg that is kicked out back to the ground.
func begin() -> void:
	active = true
	for m in get_skeleton().get_children():
		if m is SkeletonModifier3D and m.name == &"HoofPlanter" and (m as SkeletonModifier3D).active:
			(m as SkeletonModifier3D).active = false
			_planting.append(m)


func done() -> void:
	coil = 0.0
	kick = 0.0
	wings = 0.0
	spread = 0.0
	toss = 0.0
	active = false
	for m in _planting:
		if is_instance_valid(m):
			m.active = true
	_planting.clear()


func _bone(n: String) -> int:
	if not _bones.has(n):
		_bones[n] = get_skeleton().find_bone(n)
	return _bones[n]


func _turn(n: String, axis: Vector3, deg: float) -> void:
	PonyFlight._turn(get_skeleton(), _bone(n), axis, deg_to_rad(deg))


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	const SIDE := Vector3(1, 0, 0)
	var root := _bone("CON_Root")
	if coil > 0.001 or kick > 0.001:
		# (About her front hooves: they stay where they are, and her rump goes up.)
		var fore := Vector3(0, 0, 0.21)
		if root >= 0:
			var turn := Basis(SIDE, deg_to_rad(24.0 * kick - 9.0 * coil))
			var was := sk.get_bone_global_pose(root)
			sk.set_bone_global_pose(root, Transform3D(turn * was.basis, fore + turn * (was.origin - fore) + Vector3(0, -0.05 * coil, 0)))
		for s: String in ["Left", "Right"]:
			var own := 0.94 if s == "Left" else 1.0
			_turn(s + "Thigh", SIDE, 66.0 * kick * own - 30.0 * coil)
			_turn(s + "Leg1", SIDE, -46.0 * kick - 14.0 * coil)
			_turn(s + "Leg2", SIDE, 44.0 * kick * own + 40.0 * coil)
			_turn(s + "Foot", SIDE, 34.0 * kick)
			_turn(s + "Shoulder", SIDE, -10.0 * kick)
			_turn(s + "Forearm", SIDE, -6.0 * kick)
		_turn("Neck", SIDE, -8.0 * kick)
		var back := maxf(coil, kick)
		_turn("Neck", Vector3.UP, 26.0 * look * back)
		_turn("Head", Vector3.UP, 34.0 * look * back)
	if spread > 0.001:
		var up := maxf(0.0, -wings)
		var down := maxf(0.0, wings)
		if root >= 0:
			var hind := Vector3(0, 0, -0.37)
			var turn := Basis(SIDE, deg_to_rad(-13.0 * up + 9.0 * down))
			var was := sk.get_bone_global_pose(root)
			sk.set_bone_global_pose(root, Transform3D(turn * was.basis, hind + turn * (was.origin - hind)))
		_turn("Neck", SIDE, 10.0 * up - 8.0 * down)
		for s: String in ["Left", "Right"]:
			var w := _bone(s + "Wing1")
			if w < 0:
				continue
			var hand := signf(sk.get_bone_global_rest(w).origin.x)
			# Out to the side, up behind her; then down and forward past her chest.
			_turn(s + "Wing1", Vector3(0, 0, 1), hand * (34.0 * up - 62.0 * down))
			_turn(s + "Wing1", Vector3.UP, hand * (24.0 * up - 58.0 * down))
			_turn(s + "Wing2", Vector3(0, 0, 1), hand * (10.0 * up - 16.0 * down))
			_turn(s + "Wing3", Vector3(0, 0, 1), hand * (12.0 * up + 14.0 * down))
			_turn(s + "Shoulder", SIDE, -8.0 * up)
	if absf(toss) > 0.001:
		_turn("Neck", SIDE, -13.0 * toss)
		_turn("Head", SIDE, -9.0 * toss)
