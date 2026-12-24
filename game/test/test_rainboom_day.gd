extends GutTest
## The day of the Sonic Rainboom (world/rainboom_day.gd, rainboom_play.gd) on a flat field with no Cloudsdale over it and
## everypony sent: what must hold whoever is in it.
const DayScript := preload("res://world/rainboom_day.gd")
const PlayScript := preload("res://world/rainboom_play.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const DT := 1.0 / 30.0


class Tale:
	var flags := {}
	func has_flag(f: String) -> bool:
		return flags.has(f)
	func set_flag(f: String) -> void:
		flags[f] = true


class State:
	var story := Tale.new()


class Home extends Node3D:
	var _game_state := State.new()
	var sent: Array = ["rainbowdash", "rarity", "sweetiebelle", "fluttershy", "spitfire", "soarin", "cloudchaser", "flitter", "lightningdust"]
	func _delivered_named_ids() -> Array:
		return sent


var home: Home
var you: CharacterBody3D
var s: Node3D
var p: Node3D


func before_each() -> void:
	home = Home.new()
	add_child_autofree(home)
	var floor_ := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_.add_child(shape)
	home.add_child(floor_)
	you = CharacterBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = SphereShape3D.new()
	c.position.y = 0.5
	you.add_child(c)
	home.add_child(you)
	s = DayScript.new()
	home.add_child(s)
	s.call("setup", home, you, func(_x: float, _z: float) -> float: return 0.0)
	p = s.get("play")


func after_each() -> void:
	for a: StringName in [&"move_left", &"move_right", &"move_forward", &"move_back", &"jump"]:
		Input.action_release(a)


func _settle(at: Vector3) -> void:
	you.global_position = at
	you.velocity = Vector3.DOWN
	you.move_and_slide()


func _ready_up() -> void:
	for i in 60:
		if bool(p.call("ready_up")):
			return
	fail_test("never ready")


## Seconds of a part till it is over, `drive` called before each step.
func _through(part: String, most: float, drive := Callable()) -> float:
	p.call(part)
	p.set_process(false)
	var t := 0.0
	while not bool(p.get("over")) and t < most:
		if drive.is_valid():
			drive.call()
		p.call("_process", DT)
		t += DT
		# (A key is only newly down in the frame it went down in.)
		await get_tree().process_frame
	return t


func _hold(to: Vector2) -> void:
	var d: Vector2 = to - (p.get("_off") as Vector2)
	for a: Array in [[&"move_right", d.x], [&"move_left", -d.x], [&"move_forward", d.y], [&"move_back", -d.y]]:
		if a[1] > 0.4:
			Input.action_press(a[0])
		else:
			Input.action_release(a[0])


func test_not_before_its_day_and_not_by_night() -> void:
	_settle(s.call("here"))
	s.call("tick", WorldStateScript.Phase.DAY, 15)
	assert_eq(s.get("state"), s.CLOSED)
	s.call("tick", WorldStateScript.Phase.NIGHT, 16)
	assert_eq(s.get("state"), s.CLOSED)
	s.call("tick", WorldStateScript.Phase.DAY, 16)
	assert_eq(s.get("state"), s.WAIT)
	s.call("tick", WorldStateScript.Phase.NIGHT, 16)
	assert_eq(s.get("state"), s.CLOSED)


func test_nopony_you_sent_is_in_it() -> void:
	assert_eq(s.call("cast"), {"dash": &"", "faller": &"", "shy": &"", "bolts": [] as Array[StringName]})
	home.sent = ["rarity", "soarin"]
	(s.get("_cast") as Dictionary).clear()
	assert_eq(s.call("cast"), {"dash": &"rainbowdash", "faller": &"sweetiebelle", "shy": &"fluttershy", "bolts": [&"spitfire", &"cloudchaser", &"flitter"] as Array[StringName]})


func test_the_whole_way_down_well_flown() -> void:
	_ready_up()
	var chase := await _through("chase", 60.0, func() -> void: _hold(p.call("line_here")))
	assert_between(chase, 12.0, 26.0, "the chase, flown well")
	var cone := await _through("cone", 60.0, func() -> void:
		_hold(p.call("light_at"))
		if absf(p.call("ring_in")) < 0.05:
			Input.action_press(&"jump")
		else:
			Input.action_release(&"jump"))
	assert_between(cone, 10.0, 24.0, "the cone, held well (%d good, %d late)" % [p.get("pushes"), p.get("late")])
	assert_gt(int(p.get("pushes")), 6)
	p.call("hush")
	p.call("boom")
	assert_true((p.get("ring") as Node3D).visible)
	var up := await _through("pull_up", 30.0)
	assert_lt(up, 12.0)
	assert_lt(you.global_position.distance_to(Vector3(PlayScript.UP.x, 1.5, PlayScript.UP.y)), 4.0, "over the grass where it ends")
	await wait_process_frames(3)
	assert_eq((s.get("ring") as Vector4).w, 1.0, "and the ring is on its way")


func test_hooves_off_it_ends_all_the_same() -> void:
	_ready_up()
	assert_lt(await _through("chase", 90.0), 45.0)
	assert_lt(await _through("cone", 90.0), 45.0)
	p.call("hush")
	p.call("boom")
	assert_lt(await _through("pull_up", 30.0), 12.0)
	assert_lte(float(p.get("_s")), PlayScript.DEEPEST)


func test_the_way_up_is_all_of_a_piece() -> void:
	var was: Vector3 = p.call("path", 0.0)[0]
	var m := 0.5
	while m < p.call("path_long"):
		var at: Array = p.call("path", m)
		assert_almost_eq((at[0] as Vector3).distance_to(was), 0.5, 0.06, "no jump at %.1f" % m)
		assert_gte((at[0] as Vector3).y, -0.01)
		was = at[0]
		m += 0.5


func test_left_early_it_is_left_right() -> void:
	var got := []
	s.set("pay", func(n: int) -> void: got.append(n))
	_settle(s.call("here"))
	s.call("tick", WorldStateScript.Phase.DAY, 16)
	s.call("tick", WorldStateScript.Phase.DAY, 16)
	assert_eq(s.call("offer", you.global_position), "take hold of it")
	assert_true(s.call("use"))
	await get_tree().process_frame
	Cinematic.shared(get_tree()).skip()
	for i in 600:
		if home._game_state.story.has_flag("boom_done"):
			break
		await get_tree().process_frame
	assert_true(home._game_state.story.has_flag("boom_done"))
	assert_eq(got, [DayScript.PAY])
	assert_eq(s.get("state"), s.GLOWS)
	assert_eq((s.get("ring") as Vector4).w, 1.0, "nothing is gray")
	assert_null(p.get("_set"))
	assert_lt(you.global_position.distance_to(Vector3(PlayScript.UP.x, 0, PlayScript.UP.y)), 3.0)
	# No pump here: the color goes by itself.
	s.set("_glow", 200.0)
	s.call("_process", DT)
	assert_true(home._game_state.story.has_flag("boom_drunk"))
	assert_eq(s.get("state"), s.HOME)
