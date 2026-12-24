extends GutTest
## Where Fluttershy went (world/everfree_story.gd): what decides that she is there, and that a heap
## of sticks hears a gallop and not a soft step (world/timber_wolf.gd).

const WolfScript := preload("res://world/timber_wolf.gd")
const StoryScript := preload("res://world/everfree_story.gd")
const DeepScript := preload("res://world/deep_everfree.gd")


class You:
	extends CharacterBody3D
	var soft := false
	func is_sneaking() -> bool: return soft
	func is_sprinting() -> bool: return not soft and velocity.length() > 6.0


func _pair(soft: bool) -> Array:
	var you := You.new()
	you.soft = soft
	add_child_autofree(you)
	you.global_position = Vector3(4, 0, 0)
	var w: Node3D = WolfScript.new()
	add_child_autofree(w)
	w.call("setup", you, func(_x: float, _z: float) -> float: return 0.0, Vector3.ZERO, 3)
	return [you, w]


func _hear(you: You, w: Node3D, speed: float, ticks: int) -> void:
	for i in ticks:
		you.velocity = Vector3(speed, 0, 0)
		w.call("_physics_process", 1.0 / 60.0)


## One tick with her really going somewhere: `v` is metres a second.
func _go(you: You, wolves: Array, v: Vector3) -> void:
	you.velocity = v
	you.global_position += v / 60.0
	for w: Node3D in wolves:
		w.call("_physics_process", 1.0 / 60.0)


func _up(w: Node3D) -> void:
	w.set("wake", 1.0)
	w.call("_rise")


func before_each() -> void:
	WolfScript.chaser = null
	WolfScript.underhoof = 0.0


func test_a_gallop_round_it_wakes_it() -> void:
	var p := _pair(false)
	watch_signals(p[1])
	_hear(p[0], p[1], 7.8, 240)
	assert_signal_emitted(p[1], "stirred")
	assert_signal_emitted(p[1], "rose")


## At a run or a sprint, close by one: it stirs, and that is all.
func test_running_past_once_is_a_warning() -> void:
	for v: float in [5.2, 7.8]:
		for off: float in [1.0, 2.5]:
			WolfScript.chaser = null
			var p := _pair(false)
			watch_signals(p[1])
			p[0].global_position = Vector3(off, 0, -14)
			var top := 0.0
			for i in int(28.0 / v * 60.0):
				_go(p[0], [p[1]], Vector3(0, 0, v))
				top = maxf(top, float(p[1].get("wake")))
			assert_signal_not_emitted(p[1], "rose")
			assert_signal_emitted(p[1], "stirred")
			gut.p("past at %.1f m/s, %.1f m off: wake %.2f" % [v, off, top])


func test_a_soft_step_does_not() -> void:
	var p := _pair(true)
	_hear(p[0], p[1], 3.0, 600)
	assert_eq(float(p[1].get("wake")), 0.0)


class Grounded:
	extends "res://world/timber_wolf.gd"
	func _on_floor() -> bool: return true


## The whole way through at a soft walk, straight over the leaves and through the water: none get up.
func test_softly_past_every_heap() -> void:
	var you := You.new()
	you.soft = true
	add_child_autofree(you)
	var heaps := []
	for at: Vector2 in StoryScript.WOLVES:
		var w := Grounded.new()
		add_child_autofree(w)
		w.setup(you, func(_x: float, _z: float) -> float: return 0.0, Vector3(at.x, 0, at.y), heaps.size())
		heaps.append(w)
	var top := 0.0
	for i in DeepScript.WAY.size() - 1:
		var a := Vector3(DeepScript.WAY[i].x, 0, DeepScript.WAY[i].y)
		var b := Vector3(DeepScript.WAY[i + 1].x, 0, DeepScript.WAY[i + 1].y)
		if a.z > 100.0:
			break
		you.global_position = a
		for k in int(a.distance_to(b) / 1.32 * 60.0):
			var q := Vector2(you.global_position.x, you.global_position.z)
			WolfScript.underhoof = StoryScript.LOUD if StoryScript.on_leaves(q) or q.distance_to(Vector2(10, 77)) < 9.0 else 0.0
			_go(you, heaps, (b - a).normalized() * 1.32)
			for w: Node3D in heaps:
				top = maxf(top, float(w.get("wake")))
				if int(w.get("state")) != WolfScript.HEAP:
					fail_test("one got up at %s" % q)
					return
	WolfScript.underhoof = 0.0
	gut.p("softly all the way: the most any woke %.2f" % top)
	assert_lt(top, 0.6)


## It is up in front of her and she runs: straight away from it, at a plain run and at a sprint.
func test_running_away_works() -> void:
	for v: float in [5.2, 7.8]:
		var p := _pair(false)
		watch_signals(p[1])
		p[0].global_position = Vector3(3.0, 0, 0)
		_up(p[1])
		var near := 99.0
		for i in 60 * 9:
			_go(p[0], [p[1]], Vector3(v, 0, 0) if i > 45 else Vector3.ZERO)
			near = minf(near, p[0].global_position.distance_to(p[1].global_position))
		assert_signal_not_emitted(p[1], "caught")
		assert_eq(int(p[1].get("state")), WolfScript.HEAP, "and it has given up")
		gut.p("away at %.1f: nearest %.1f" % [v, near])


## It is coming at full tilt and she stops dead.
func test_standing_still_in_front_of_it_works() -> void:
	for off: float in [2.8, 3.5, 5.0, 8.0]:
		var p := _pair(false)
		watch_signals(p[1])
		p[0].global_position = Vector3(12, 0, 0)
		_up(p[1])
		for i in 600:
			var d: float = p[0].global_position.distance_to(p[1].global_position)
			if d < off:
				break
			_go(p[0], [p[1]], Vector3(0.6, 0, 0))
		var near := 99.0
		for i in 400:
			_go(p[0], [p[1]], Vector3.ZERO)
			near = minf(near, p[0].global_position.distance_to(p[1].global_position))
		assert_signal_not_emitted(p[1], "caught")
		assert_gt(near, 1.8)
		assert_eq(int(p[1].get("state")), WolfScript.HEAP)


func test_it_catches_whoever_dawdles() -> void:
	var p := _pair(false)
	watch_signals(p[1])
	p[0].global_position = Vector3(5, 0, 0)
	_up(p[1])
	for i in 60 * 5:
		_go(p[0], [p[1]], Vector3(1.0, 0, 0))
	assert_signal_emitted(p[1], "caught")


func test_it_rests_after() -> void:
	var p := _pair(false)
	p[1].call("reset")
	_hear(p[0], p[1], 7.8, int(60 * (WolfScript.RESTS - 0.5)))
	assert_eq(float(p[1].get("wake")), 0.0)
	_hear(p[0], p[1], 7.8, 60 * 2)
	assert_gt(float(p[1].get("wake")), 0.0)


func test_one_comes_at_a_time() -> void:
	var p := _pair(false)
	var w2: Node3D = WolfScript.new()
	add_child_autofree(w2)
	w2.call("setup", p[0], func(_x: float, _z: float) -> float: return 0.0, Vector3(5, 0, 2), 4)
	var both := [p[1], w2]
	var ups := {}
	for i in 60 * 20:
		# Round and round between them.
		_go(p[0], both, Vector3(sin(i * 0.05), 0, cos(i * 0.05)) * 5.2)
		var n := 0
		for w: Node3D in both:
			if int(w.get("state")) in [WolfScript.UP, WolfScript.SEEK]:
				n += 1
				ups[w] = true
		if n > 1:
			fail_test("two at once")
			return
	assert_gt(ups.size(), 0, "one did come")


## Everything the bridge (everfree_turn.gd) asks of the wood round it, flat.
class Tale:
	extends Node3D
	var _busy := false
	var _s := 0.0
	var _trail := PackedVector3Array()
	var wolves := []
	var tune: StringName = &""
	var angel: Node3D = null
	var caught := 0
	var o := Vector3.ZERO
	func floor_at(_x: float, _z: float) -> float: return 0.0
	func at(x: float, z: float, up := 0.0) -> Vector3: return Vector3(x, up, z)
	func _snd(_a: String, _b: Vector3, _c := 0.0) -> void: pass
	func _teach(_i: int, _w: String) -> void: pass


class Turn:
	extends "res://world/everfree_turn.gd"
	var over := false
	var took := 0
	func _by_the_scruff() -> void:
		took += 1
		seen = 0.0
	func _over() -> void:
		over = true


## `how`: "bold" never stops; "careful" stops when a light is near and goes on when it has gone by.
func _cross(how: String) -> Dictionary:
	var you := You.new()
	add_child_autofree(you)
	you.global_position = Vector3(-2, 0, 106.6)
	var tale := Tale.new()
	add_child_autofree(tale)
	var t := Turn.new()
	add_child_autofree(t)
	t.tale = tale
	t.deep = tale
	t.player = you
	t._rng.seed = 23
	for i in 3:
		var w: Node3D = WolfScript.new()
		add_child_autofree(w)
		w.call("setup", you, tale.floor_at, Vector3(i * 2.0 - 2.0, 0, 95), i)
		w.set_physics_process(false)
		t.wolves.append(w)
	for i in t.LAMPS.size():
		t.lamps.append(t._lamp(i))
		t._light_up(i)
	t._put_beam(0, 127.0, -1.0)
	t._put_beam(1, 112.0, 1.0)
	t.state = 3
	t.set_process(false)
	var secs := 0.0
	var lit := 0.0
	while not t.over and secs < 90.0:
		secs += 1.0 / 30.0
		var z := you.global_position.z
		var near: bool = t.beams.any(func(b: Dictionary) -> bool: return absf(float(b.z) - z) < 2.6)
		you.velocity = Vector3.ZERO if how == "careful" and near else Vector3(0, 0, 5.2)
		you.global_position += you.velocity / 30.0
		# (Nopony here has a floor to stand on: what counts as moving is her speed.)
		t._on_boards = true
		t._cross(1.0 / 30.0)
		lit += 1.0 / 30.0 if t.in_light else 0.0
	return {"secs": secs, "caught": t.took, "lit": lit, "over": t.over}


func test_the_bridge_sees_who_never_stops() -> void:
	var r := _cross("bold")
	gut.p("bold: %s" % r)
	assert_gt(int(r.caught), 0)


func test_the_bridge_lets_by_who_stands_still() -> void:
	var r := _cross("careful")
	gut.p("careful: %s" % r)
	assert_true(r.over)
	assert_eq(int(r.caught), 0)
	assert_gt(float(r.lit), 0.5, "and the light was on her")
	assert_between(float(r.secs), 8.0, 45.0)


## The caps in the bog: every one a step from the next, and no heap in hearing of any.
func test_the_kits_are_a_walk_over_the_caps() -> void:
	var src := FileAccess.get_file_as_string("res://world/deep_everfree.gd")
	var line := src.substr(src.find("# The bog: caps to cross on."))
	line = line.substr(0, line.find("]:"))
	var big: Array[Vector2] = []
	for m in RegEx.create_from_string("Vector2\\(([\\d.]+), ([\\d.]+)\\)").search_all(line):
		big.append(Vector2(float(m.get_string(1)), float(m.get_string(2))))
	assert_eq(big.size(), 6)
	var caps := []
	for q in big + StoryScript.KITS.slice(0, StoryScript.ON_CAPS):
		caps.append([q, 0.97])
	for q in StoryScript.STEPS:
		caps.append([q, 0.97 * StoryScript.STEP_SIZE])
	# Out from the first, over the least gaps: the widest that has to be taken.
	var reached := [0]
	var widest := 0.0
	while reached.size() < caps.size():
		var best := 99.0
		var who := -1
		for a: int in reached:
			for b in caps.size():
				if b in reached:
					continue
				var gap: float = (caps[a][0] as Vector2).distance_to(caps[b][0]) - float(caps[a][1]) - float(caps[b][1])
				if gap < best:
					best = gap
					who = b
		reached.append(who)
		widest = maxf(widest, best)
	gut.p("widest gap between caps: %.2f m" % widest)
	assert_lt(widest, 0.6)
	for w: Vector2 in StoryScript.WOLVES:
		for c: Array in caps:
			assert_gt(w.distance_to(c[0]), WolfScript.HEARS, "heap %s hears cap %s" % [w, c[0]])


const AfterScript := preload("res://world/everfree_after.gd")


func _hold(after: Node3D, looks: Callable) -> float:
	var secs := 0.0
	while after.pulls < AfterScript.PULLS and secs < 60.0:
		secs += 1.0 / 60.0
		after.hold_step(0.0 if looks.call(secs) else 40.0, 1.0 / 60.0)
	return secs


## Hold a wolf's eyes: all the time, most of the time, hardly at all.
func test_the_splinter_comes_out_while_you_look() -> void:
	var a: Node3D = AfterScript.new()
	autofree(a)
	assert_between(_hold(a, func(_t: float) -> bool: return true), 7.0, 10.0)
	var b: Node3D = AfterScript.new()
	autofree(b)
	var secs := _hold(b, func(t: float) -> bool: return fmod(t, 3.0) < 2.3)
	gut.p("looking away now and then: %.1f s, slips %d" % [secs, b.slips])
	assert_between(secs, 10.0, 30.0)
	var c: Node3D = AfterScript.new()
	autofree(c)
	assert_gt(_hold(c, func(t: float) -> bool: return fmod(t, 3.0) < 1.2), 59.0, "a glance is not enough")


func test_a_pull_can_be_lost() -> void:
	var a: Node3D = AfterScript.new()
	autofree(a)
	a.pulls = 2
	var got := ""
	for i in 240:
		var r: String = a.hold_step(40.0, 1.0 / 60.0)
		got = r if r != "" else got
	assert_eq(got, "slip")
	assert_lt(int(a.pulls), 2)


class Kept:
	extends Node3D
	var flags := {}
	var vars := {}
	func _story() -> Object: return self
	func _flag(id: String) -> bool: return flags.has(id)
	func get_var(id: String, or_else: Variant) -> Variant: return vars.get(id, or_else)


## What Angel comes out for: nothing till the Mayor has had her answer, nothing ever if you took the bits,
## the splinter on a later day, the count on a later night, and then he is done.
func test_when_he_comes_for_you() -> void:
	var t := Kept.new()
	autofree(t)
	var a: Node3D = AfterScript.new()
	autofree(a)
	a.tale = t
	t.vars["wood_day"] = 3
	a._day = 4
	a._phase = 1
	assert_eq(a.calls(), "")
	t.flags["wood_sold"] = true
	assert_eq(a.calls(), "")
	t.flags = {"wood_kept": true}
	assert_eq(a.calls(), "wood_splinter")
	a._day = 3
	assert_eq(a.calls(), "", "not the same day")
	a._day = 4
	t.flags["wood_splinter"] = true
	assert_eq(a.calls(), "", "the count is at night")
	a._phase = 3
	assert_eq(a.calls(), "wood_counted")
	t.flags["wood_counted"] = true
	assert_eq(a.calls(), "")


## A pony you sent never comes back, and the hall is one of the places she could have.
func test_the_hall_without_her() -> void:
	var src := FileAccess.get_file_as_string("res://world/everfree_story.gd")
	var film := src.substr(src.find("func _find_her()"))
	assert_true(film.find("she_is_here") > 0 and film.find("she_is_here") < film.find("StageActor.spawn(self, HER"),
		"nopony is spawned before it is asked whether she was sent")
	assert_eq(src.count("StageActor.spawn(self, HER"), 1)
