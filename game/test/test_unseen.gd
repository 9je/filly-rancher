extends GutTest
## NOPONY IS POSED WHERE NOBODY CAN SEE HER, AND THE LENS NEVER FINDS OUT (systems/unseen.gd, lag 1A). Two of the same pony, in
## the same clip on the same hill: one is minded, the other is posed in every frame. Turned round fast, the first frame
## the minded one is in, she is as the other is.
const UnseenScript := preload("res://systems/unseen.gd")
const LEGS := ["LeftHand", "RightHand", "LeftFoot", "RightFoot"]

var stage: Node3D
var cam: Camera3D
var mind: Node
var hers: Node3D
var twin: Node3D
var _had: Callable
var _poses := {}
var _passes := {}


func before_each() -> void:
	_had = HoofPlanter.default_ground
	HoofPlanter.default_ground = func(_x: float, z: float) -> float: return z * 0.12
	stage = Node3D.new()
	add_child_autofree(stage)
	cam = Camera3D.new()
	stage.add_child(cam)
	cam.position = Vector3(0, 1.4, 0)
	cam.make_current()
	UnseenScript.even_unseen = true
	mind = UnseenScript.new()
	stage.add_child(mind)
	hers = _body(Vector3(0, 0, -6))
	UnseenScript.on = false
	twin = _body(Vector3(1.5, 0, -6))
	UnseenScript.on = true


func after_each() -> void:
	UnseenScript.even_unseen = false
	HoofPlanter.default_ground = _had


func _body(at: Vector3) -> Node3D:
	var who := Node3D.new()
	stage.add_child(who)
	who.position = at
	var b := PonyVisuals.build(load("res://data/ponies/lyra.tres"))
	who.add_child(b)
	(b.find_child("Face", true, false) as PonyFace).mood = PonyFace.Mood.BLANK
	_clip(b).play(&"walk")
	_clip(b).seek(0.0, true)
	var sk := _sk(b)
	sk.skeleton_updated.connect(func() -> void:
		var all: Array[Transform3D] = []
		for i in sk.get_bone_count():
			all.append(sk.get_bone_global_pose(i))
		_poses[b] = all
		_passes[b] = Engine.get_process_frames())
	return b


func _sk(b: Node3D) -> Skeleton3D:
	return b.find_children("*", "Skeleton3D", true, false)[0]


func _clip(b: Node3D) -> AnimationPlayer:
	return b.find_children("*", "AnimationPlayer", true, false)[0]


## `n` sixtieths of a second, however fast this PC goes.
func _frames(n: int, move := Vector3.ZERO) -> void:
	var t := 0.0
	var a := (hers.get_parent() as Node3D).position
	var b := (twin.get_parent() as Node3D).position
	while t < n / 60.0:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 1.0 / 30.0)
		if move != Vector3.ZERO:
			var k := minf(1.0, t / (n / 60.0))
			(hers.get_parent() as Node3D).position = a + move * k
			(twin.get_parent() as Node3D).position = b + move * k


## The furthest any bone of hers is from her twin's, in meters: [legs and body, everything].
func _apart() -> Array[float]:
	var sk := _sk(hers)
	var out: Array[float] = [0.0, 0.0]
	for i in sk.get_bone_count():
		var d: float = (_poses[hers][i] as Transform3D).origin.distance_to((_poses[twin][i] as Transform3D).origin)
		out[1] = maxf(out[1], d)
		if sk.get_bone_name(i) in LEGS:
			out[0] = maxf(out[0], d)
	return out


func _turn_away_and_back(move: Vector3) -> Array[float]:
	await _frames(20)
	assert_lt(_apart()[1], 0.02, "both the same to begin with")
	cam.rotation.y = PI
	await _frames(60)
	assert_eq(mind.get("resting"), 1, "she rests behind your back")
	var was: int = _passes[hers]
	await _frames(60, move)
	# (Somepony else's shape of a mane in the wind of her walk: she has stood a moment.)
	await _frames(60)
	assert_eq(int(_passes[twin]), Engine.get_process_frames() - 1, "her twin is posed all the time")
	if was == int(_passes[hers]):
		pass_test("nothing laid over her clip is worked out")
	cam.rotation.y = 0.0
	# The frame that begins now is the first she is in: what is drawn at its end.
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(mind.get("resting"), 0, "she is up")
	return _apart()


## The PC is never even: the frame she lies down in is short and the one she is seen again in is long, and the other way round.
func test_uneven_frames_lose_her_no_time() -> void:
	for slow_at_the_end: bool in [true, false]:
		await _frames(20)
		cam.rotation.y = PI
		while mind.get("resting") == 0:
			if not slow_at_the_end:
				OS.delay_msec(90)
			await get_tree().process_frame
		await _frames(40)
		if slow_at_the_end:
			OS.delay_msec(120)
			await get_tree().process_frame
			OS.delay_msec(120)
		cam.rotation.y = 0.0
		await get_tree().process_frame
		await get_tree().process_frame
		gut.p("legs %.3f, all of her %.3f m from her twin" % _apart())
		assert_lt(_apart()[0], 0.02, "a long frame %s: her legs are where the clip has them" % ("at the end" if slow_at_the_end else "at the start"))


func test_turned_round_fast_she_stands_right_in_the_first_frame() -> void:
	var off := await _turn_away_and_back(Vector3.ZERO)
	gut.p("legs %.3f, all of her %.3f m from her twin" % off)
	assert_lt(off[0], 0.02, "hooves on the hill, legs where the clip has them by now")
	assert_lt(off[1], 0.06, "and her mane hangs as it did")


func test_she_has_walked_on_meanwhile() -> void:
	var off := await _turn_away_and_back(Vector3(0.6, 0, -1.0))
	gut.p("legs %.3f, all of her %.3f m from her twin" % off)
	assert_lt(off[0], 0.03)
	assert_lt(off[1], 0.12, "her mane does not fly to where she was")


func test_a_clip_ends_when_it_would_have() -> void:
	var done := [0.0]
	var anim := _clip(hers)
	var long := anim.get_animation(&"walk").length
	anim.get_animation(&"walk").loop_mode = Animation.LOOP_NONE
	cam.rotation.y = PI
	await _frames(40)
	anim.play(&"walk")
	anim.seek(0.0)
	anim.animation_finished.connect(func(_n: StringName) -> void: done[0] = 1.0, CONNECT_ONE_SHOT)
	var t := 0.0
	while done[0] == 0.0 and t < long + 1.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	anim.get_animation(&"walk").loop_mode = Animation.LOOP_LINEAR
	assert_eq(done[0], 1.0, "whoever waits for it is told")
	assert_almost_eq(t, long, 0.3)


func test_her_shadow_in_the_picture_counts_as_her() -> void:
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	stage.add_child(sun)
	# (Low, from behind you: her shadow falls ahead, into the picture.)
	sun.rotation = Vector3(-0.17, 0.0, 0.0)
	(hers.get_parent() as Node3D).position = Vector3(0, 0, 5.0)
	await _frames(50)
	assert_eq(mind.get("resting"), 1, "behind you, and no shadow looked for yet")
	mind.set("sun", sun)
	await _frames(3)
	assert_eq(mind.get("resting"), 0, "her shadow lies before you")


func test_hidden_she_rests_and_shown_she_is_there() -> void:
	(hers.get_parent() as Node3D).hide()
	await _frames(50)
	assert_eq(mind.get("resting"), 1)
	(hers.get_parent() as Node3D).show()
	await _frames(2)
	assert_eq(mind.get("resting"), 0)
	assert_lt(_apart()[0], 0.02)


func test_a_film_sees_everypony_shown() -> void:
	cam.rotation.y = PI
	await _frames(50)
	assert_eq(mind.get("resting"), 1)
	var cin := Cinematic.shared(get_tree())
	cin.playing = true
	await _frames(2)
	assert_eq(mind.get("resting"), 0)
	cin.playing = false


## A scene's ponies shed their ink line far off (systems/render_budget.gd), and have it again in the frame of the cut to them.
func test_cut_to_a_scenes_pony_has_her_line_at_once() -> void:
	const ReaderScript := preload("res://systems/reader.gd")
	var had: bool = ReaderScript.no_picture
	ReaderScript.no_picture = false
	var a := StageActor.new()
	stage.add_child(a)
	a.body = Node3D.new()
	a.add_child(a.body)
	a.add_to_group(StageActor.CAST)
	a.global_position = Vector3(200, 0, 0)
	var rb: Node = preload("res://systems/render_budget.gd").new()
	stage.add_child(rb)
	rb._process(0.016)
	assert_true(rb._plain_folk.has(a.get_instance_id()), "far off she is plain")
	rb._process(0.016)
	cam.global_position = Vector3(198, 1, 3)
	rb._process(0.016)
	assert_false(rb._plain_folk.has(a.get_instance_id()), "cut to, she has her line in that very frame")
	ReaderScript.no_picture = had
