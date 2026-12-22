extends SceneTree
## WHY THE FIRST CUTSCENE OF A SESSION FREEZES (lag 1A, 2026-12-22). In a ready valley, turns on
## one thing a cutscene turns on at a time, and prints the worst frame and the render pipelines
## built in the 40 frames after (temporal AA was the one: 27 s cold, so scenes no longer use it);
## then plays a real scene of three shots, twice.
##   --real-first   the scene first, so its own cost is seen whole.      CINE_COST_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const KINDS := [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
	Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]
var _worst := 0.0
var _over := 0.0
var _t0 := 0
var _last := 0
var _was: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _counts() -> Array:
	return KINDS.map(func(k: int) -> int: return int(Performance.get_monitor(k)))


func _begin() -> void:
	_was = _counts()
	_worst = 0.0
	_over = 0.0
	_t0 = Time.get_ticks_usec()
	_last = _t0


func _tick() -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_worst = maxf(_worst, ms)
	if ms > 50.0:
		_over += ms
	_last = now


func _end(what: String) -> void:
	var now := _counts()
	print("CINE_COST %-22s worst %6.0f ms, frozen %6.0f ms, built %s" % [what, _worst, _over,
		range(4).map(func(i: int) -> int: return now[i] - _was[i])])


func _try(what: String, change: Callable) -> void:
	_begin()
	change.call()
	for i in 40:
		await process_frame
		_tick()
	_end(what)


func _run() -> void:
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	(ranch.get("_world") as Object).call("set_elapsed", 300.0)
	process_frame.connect(_tick)
	for i in 120:
		await process_frame
	var vp := root.get_viewport()
	print("CINE_COST at scale=%.2f msaa=%d pipelines=%s" % [vp.scaling_3d_scale, vp.msaa_3d, _counts()])
	await _try("nothing", func() -> void: pass)
	var cam := Camera3D.new()
	ranch.add_child(cam)
	cam.global_transform = vp.get_camera_3d().global_transform
	if not OS.get_cmdline_user_args().has("--real-first"):
		await _try("another camera", func() -> void: cam.make_current())
		await _try("depth of field", func() -> void:
			var a := CameraAttributesPractical.new()
			a.dof_blur_far_enabled = true
			a.dof_blur_far_distance = 14.0
			a.dof_blur_far_transition = 10.0
			a.dof_blur_amount = 0.07
			cam.attributes = a)
		await _try("near blur too", func() -> void:
			var a := cam.attributes as CameraAttributesPractical
			a.dof_blur_near_enabled = true
			a.dof_blur_near_distance = 2.0
			a.dof_blur_near_transition = 1.0)
		await _try("sun drawn in to 24 m", func() -> void:
			(ranch.get_node("Sun") as DirectionalLight3D).directional_shadow_max_distance = 24.0)
		await _try("temporal AA", func() -> void: vp.use_taa = true)
		await _try("temporal AA off", func() -> void: vp.use_taa = false)
		await _try("temporal AA again", func() -> void: vp.use_taa = true)
		vp.use_taa = false
	var p: Vector3 = (ranch.get("player") as Node3D).global_position
	for turn in 2:
		_begin()
		var shots: Array[Dictionary] = []
		for k in 4:
			var a := k * TAU / 4.0
			shots.append({"from": p + Vector3(cos(a) * 5.0, 2.2, sin(a) * 5.0), "to": p + Vector3(cos(a) * 4.0, 2.2, sin(a) * 4.0),
				"look": p + Vector3(0, 1, 0), "time": 0.8, "caption": "Hello.", "dof": "look" if k % 2 == 1 else null})
		await Cinematic.shared(self).play(shots)
		_end("a scene, turn %d" % (turn + 1))
	print("CINE_COST_DONE")
	quit()
