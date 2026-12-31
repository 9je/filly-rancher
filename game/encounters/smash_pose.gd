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


## FOR EVERY GAME THAT KICKS (player.gd play_once): no body of hers has a clip for these, so the pose does them over whatever she is doing.
## name -> how long it takes.
const DOES := {&"buck": 0.52, &"kick": 0.52, &"dig": 0.62}
## The hooves are there this long after the key: the thing gives then, and not before.
const HIT := 0.25
var _what: StringName = &""
var _t := 0.0
var _of: Node3D
var _on: AnimationPlayer
var _was_carried := false
## What she was doing when it began.
var _over: StringName = &""
var _was_film := false
## kick_at(): where her rump goes, and how near she has to come.
var _aims := false
var _yaw_from := 0.0
var _yaw := 0.0
var _at := Vector3.ZERO
var _near := 0.0
## 0 to 1: her nose to the ground and a foreleg going, and then the other.
var dig := 0.0
var _paw := 0.0


static func has_pose(c: StringName) -> bool:
	return DOES.has(c)


## True if there is a pose for it, and she does it.
static func once(player: Node3D, clip: StringName) -> bool:
	var p := attach(player) if DOES.has(clip) else null
	if p == null:
		return false
	# (Pressed again before the hooves are there: it is the same kick.)
	if p._what != &"" and p._t < HIT:
		return true
	p.done()
	p._what = clip
	p._t = 0.0
	p._told = false
	p._of = player
	p._on = player.call("get_animation_player") if player.has_method("get_animation_player") else null
	p._was_carried = p._carried()
	p._over = StringName(p._on.current_animation) if p._on != null else &""
	p._was_film = Cinematic.is_playing()
	p.look = 1.0 if randf() < 0.5 else -1.0
	p.begin()
	p._what = clip
	# (A film stops her, and all that is on her: this one is in it.)
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.set_process(true)
	p.set_physics_process(true)
	return true


## A kick AT something: her rump comes round to it, and she backs up to it if it is out of reach (`near`: from her middle to its).
## The blow is HIT seconds off; whoever asks waits for it.
static func kick_at(player: Node3D, at: Vector3, near := 1.2) -> void:
	if not player.has_method("play_once") or not bool(player.call("play_once", &"buck")):
		return
	var p := attach(player)
	var way := (at - player.global_position) * Vector3(1, 0, 1)
	if p == null or p._aims or way.length() < 0.05:
		return
	p._aims = true
	p._yaw_from = (player.get("visuals") as Node3D).rotation.y
	p._yaw = atan2(way.x, way.z)
	p._at = at
	p._near = near


## Something else has her now.
static func stop(player: Node3D) -> void:
	for sk: Skeleton3D in player.find_children("*", "Skeleton3D", true, false):
		var p := sk.get_node_or_null(^"SmashPose")
		if p != null and p._what != &"":
			p.done()


func _carried() -> bool:
	return is_instance_valid(_of) and _of.get("carried") is Vector3 and _of.get("carried") != Vector3.INF


func _ready() -> void:
	set_process(_what != &"")
	set_physics_process(_what != &"")


func _process(delta: float) -> void:
	if _what == &"":
		return
	var clip := StringName(_on.current_animation) if is_instance_valid(_on) else &""
	if get_tree().paused or _carried() and not _was_carried or Cinematic.is_playing() and not _was_film \
			or clip != &"" and clip != _over and not clip in HERS:
		done()
		return
	_t += delta
	if TELLS and _t >= HIT and not _told:
		_told = true
		get_skeleton().skeleton_updated.connect(_tell, CONNECT_ONE_SHOT)
	if _t >= DOES[_what]:
		done()
		return
	if _what == &"dig":
		dig = smoothstep(0.0, 0.12, _t) * (1.0 - smoothstep(0.48, 0.62, _t))
		_paw = _t / 0.2
		return
	coil = smoothstep(0.0, 0.13, _t) * (1.0 - smoothstep(0.16, HIT, _t))
	kick = pow(clampf((_t - 0.16) / (HIT - 0.16), 0.0, 1.0), 1.6) * (1.0 - smoothstep(HIT + 0.09, DOES[_what], _t))


## For probes (-- --kicks): where her hooves are at the blow, and how far that is from the middle of what she kicks.
var _told := false
static var TELLS := OS.get_cmdline_user_args().has("--kicks")


func _tell() -> void:
	var sk := get_skeleton()
	var hoof := sk.global_transform * ((sk.get_bone_global_pose(_bone("LeftFoot")).origin + sk.get_bone_global_pose(_bone("RightFoot")).origin) * 0.5)
	var flat := func(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
	var from: Vector2 = flat.call(_of.global_position)
	var out: float = rad_to_deg((flat.call(hoof) - from).angle_to(flat.call(_at) - from)) if _aims else 0.0
	print("KICK %s aimed %s: hooves %.2f m up, %.2f m behind her; off by %.0f deg; %.2f m short of its middle" % [_what, _aims, hoof.y - _of.global_position.y,
		(flat.call(hoof) - from).length(), out, (flat.call(_at) - flat.call(hoof)).length() if _aims else 0.0])


## (Her own legs: pulling up from a run is "halt", and a kick right after a run was given up for it.)
const HERS: Array[StringName] = [&"idle", &"halt", &"amble", &"walk", &"trot", &"fast_trot", &"gallop", &"sprint"]


func _physics_process(_delta: float) -> void:
	if not _aims or not is_instance_valid(_of):
		return
	var yaw := lerp_angle(_yaw_from, _yaw, smoothstep(0.0, 0.13, _t))
	if absf(angle_difference((_of.get("visuals") as Node3D).rotation.y, yaw)) > 0.02:
		_of.call("face", yaw)
	# Till the hooves are there she is not going anywhere but to it. (The walls are still walls: she goes on her own legs.)
	if _t < HIT and not _carried() and not Cinematic.is_playing() and _of is CharacterBody3D:
		var to := (_at - _of.global_position) * Vector3(1, 0, 1)
		var far := clampf(to.length() - _near, 0.0, 1.8)
		var v := to.normalized() * minf(far / maxf(0.03, HIT - 0.05 - _t), 11.0)
		(_of as CharacterBody3D).velocity.x = v.x
		(_of as CharacterBody3D).velocity.z = v.z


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
	# (A barrel's own kick over one of these: hers to move from here.)
	_rest()
	active = true
	for m in get_skeleton().get_children():
		if m is SkeletonModifier3D and m.name == &"HoofPlanter" and (m as SkeletonModifier3D).active:
			(m as SkeletonModifier3D).active = false
			_planting.append(m)


func _rest() -> void:
	_what = &""
	_aims = false
	dig = 0.0
	process_mode = Node.PROCESS_MODE_INHERIT
	set_process(false)
	set_physics_process(false)


func done() -> void:
	_rest()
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
	if dig > 0.001:
		if root >= 0:
			var hind := Vector3(0, 0, -0.37)
			var turn := Basis(SIDE, deg_to_rad(11.0 * dig))
			var was := sk.get_bone_global_pose(root)
			sk.set_bone_global_pose(root, Transform3D(turn * was.basis, hind + turn * (was.origin - hind)))
		_turn("Neck", SIDE, 30.0 * dig)
		_turn("Head", SIDE, 12.0 * dig)
		for s: String in ["Left", "Right"]:
			# Out ahead, down, and back under her; the other one half a turn behind.
			var a := TAU * (_paw + (0.0 if s == "Left" else 0.5))
			_turn(s + "Shoulder", SIDE, dig * (-26.0 + 38.0 * sin(a)))
			_turn(s + "Forearm", SIDE, dig * (-22.0 - 30.0 * maxf(0.0, cos(a))))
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
