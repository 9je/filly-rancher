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


## The run over the bridge: a plain run (never the sprint), off half a second late, and stopped dead
## for most of a second half way. All three behind her, none has her, and none is left far behind.
func test_the_bridge_can_be_run() -> void:
	for v: float in [5.2, 7.8]:
		var you := You.new()
		add_child_autofree(you)
		you.global_position = Vector3(-2, 0, 104.6)
		var pack := []
		for i in 3:
			var w: Node3D = WolfScript.new()
			add_child_autofree(w)
			var at: Vector2 = StoryScript.PACK[i]
			w.call("setup", you, func(_x: float, _z: float) -> float: return 0.0, Vector3(at.x, 0, at.y), i)
			w.set("hears", false)
			watch_signals(w)
			w.call("hunt", StoryScript.PACES[i])
			pack.append(w)
		var near := 99.0
		var t := 0
		var stop := 0
		while you.global_position.z < 133.5 and t < 1200:
			t += 1
			if you.global_position.z > 118.0:
				stop += 1
			_go(you, pack, Vector3.ZERO if t < 30 or (stop > 0 and stop < 42) else Vector3(0, 0, v))
			for w: Node3D in pack:
				near = minf(near, you.global_position.distance_to(w.global_position))
		for w: Node3D in pack:
			assert_signal_not_emitted(w, "caught")
		gut.p("bridge at %.1f: %.1f s, nearest %.1f" % [v, t / 60.0, near])
		assert_gt(near, WolfScript.MOUTH + WolfScript.REACH + 0.3, "a clear margin")
		assert_lt(near, 9.0, "and close enough to hear")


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
	for q in big + StoryScript.KITS:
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
