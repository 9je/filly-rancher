extends SceneTree
## YOUR TAIL AT A RUN, AT A TURN AND AT A JUMP (playtests 2026-10-25, 11-10, 12-24), on an empty floor and with the real keys. How far the
## end of it goes on her hips from one drawn frame to the next, and what she was at. Run at 30, 60 and 144 (--fixed-fps).
##   godot --headless --fixed-fps 60 --path game -s res://scenes/test/tail_run.gd [-- --trace]
##   TAIL {what, worst step in m/s, over how many frames past 6 m/s, highest over her hips}    TAIL_DONE

var _end := -1
var _hip := -1
var _was := Vector3.INF
var _steps: Array = []
var _high := -INF
var _sk: Skeleton3D
var _dt := 1.0 / 60.0
var _player: CharacterBody3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var floor := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	shape.shape = box
	shape.position.y = -0.5
	floor.add_child(shape)
	floor.collision_layer = 0xFFFF
	root.add_child(floor)
	_player = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	_player.global_position = Vector3(0, 0.1, 0)
	await create_timer(1.0).timeout
	_sk = _player.find_child("Skeleton3D", true, false)
	_hip = maxi(_sk.find_bone("Pelvis"), _sk.find_bone("DEF_Hip"))
	var tail: Array = preload("res://actors/pony/tail_carry.gd").tail_chain(_sk)
	var far := 0.0
	for t: Array in tail:
		var d := _sk.get_bone_global_rest(t[0]).origin.distance_to(_sk.get_bone_global_rest(tail[0][0]).origin)
		if d > far:
			far = d
			_end = t[0]
	print("TAIL_OF ", _sk.get_bone_name(_end), " far ", snappedf(far, 0.01), " size ", snappedf(_sk.global_basis.get_scale().y, 0.01))
	_sk.skeleton_updated.connect(_look)
	await _part("stand", 1.5)
	RealInput.key(KEY_W, true)
	await _part("start to run", 1.0)
	await _part("run", 3.0)
	RealInput.key(KEY_SHIFT, true)
	await _part("shift", 3.0)
	RealInput.key(KEY_W, false)
	RealInput.key(KEY_S, true)
	await _part("turn about", 1.5)
	RealInput.key(KEY_D, true)
	RealInput.key(KEY_S, false)
	await _part("turn a quarter", 1.5)
	for i in 4:
		RealInput.key(KEY_SPACE, true)
		await _part("jump", 0.12)
		RealInput.key(KEY_SPACE, false)
		await _part("jump", 0.9)
	RealInput.key(KEY_D, false)
	RealInput.key(KEY_SHIFT, false)
	await _part("stop", 1.5)
	for i in 3:
		RealInput.key(KEY_SPACE, true)
		await _part("jump on the spot", 0.12)
		RealInput.key(KEY_SPACE, false)
		await _part("jump on the spot", 0.9)
	print("TAIL_DONE")
	quit()


var _sum := {}


func _part(what: String, secs: float) -> void:
	_steps = []
	_high = -INF
	await create_timer(secs).timeout
	var worst := 0.0
	var n := 0
	for s: float in _steps:
		worst = maxf(worst, s)
		n += int(s > 6.0)
	print("TAIL ", JSON.stringify({"what": what, "worst": snappedf(worst, 0.1), "fast": n, "of": _steps.size(), "high": snappedf(_high, 0.01), "v": snappedf(_player.velocity.length(), 0.1)}))


func _look() -> void:
	var d := root.get_process_delta_time()
	var on := _sk.get_bone_global_pose(_hip).orthonormalized().affine_inverse() * _sk.get_bone_global_pose(_end).origin
	if _was != Vector3.INF and d > 0.0:
		_steps.append(on.distance_to(_was) / d)
		if "--trace" in OS.get_cmdline_user_args() and on.distance_to(_was) / d > 6.0:
			print("T ", Engine.get_process_frames(), " ", (_player.get("_anim") as AnimationPlayer).current_animation, " ", snappedf(on.distance_to(_was) / d, 0.1), " ", on.snapped(Vector3.ONE * 0.01), " v ", snappedf(_player.velocity.length(), 0.1), " yaw ", snappedf((_player.get("visuals") as Node3D).rotation.y, 0.01), " floor ", _player.is_on_floor())
	_was = on
	var up := (_sk.global_basis * (_sk.get_bone_global_pose(_end).origin - _sk.get_bone_global_pose(_hip).origin)).y
	_high = maxf(_high, up)
