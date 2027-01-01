extends GutTest
## THE KNOTTED RAIL and LAMPS OUT (world/home_knots.gd, world/home_lamps.gd), with real ponies in a real pen.

const Base := preload("res://test/test_pen_moments.gd")
const Moments := preload("res://world/pen_moments.gd")
const Knots := preload("res://world/home_knots.gd")
const Lamps := preload("res://world/home_lamps.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")
const Yard := preload("res://world/home_yard.gd")
const Pass := preload("res://world/home_pass.gd")
const STEP := 1.0 / 30.0


class HomeRanch extends "res://test/test_pen_moments.gd".FakeRanch:
	var moments: Node3D
	var lamps: Node3D
	func pen_moments() -> Node3D: return moments
	func home_lamps() -> Node3D: return lamps


var ranch: HomeRanch
var pen: Pen
var you: Node3D
var cam: Camera3D
var m: Node3D
var knots: Node3D
var lamps: Node3D


func before_each() -> void:
	PonyTraits.quirks_enabled = false
	(preload("res://ui/bark.gd") as GDScript).call("nopony_talks")
	ranch = add_child_autofree(HomeRanch.new())
	pen = Pen.new()
	pen.capacity = 8
	pen.slot_id = &"slot_1"
	ranch.add_child(pen)
	pen.set_physics_process(false)
	ranch.slot.pen = pen
	you = Node3D.new()
	ranch.add_child(you)
	you.global_position = Vector3(0, 0, 7)
	cam = Camera3D.new()
	ranch.add_child(cam)
	cam.current = true
	m = Moments.new()
	ranch.moments = m
	ranch.add_child(m)
	m.call("setup", ranch, you)
	m.set_physics_process(false)
	knots = Knots.new()
	ranch.add_child(knots)
	knots.call("setup", ranch, you)
	knots.set_process(false)
	lamps = Lamps.new()
	ranch.lamps = lamps
	ranch.add_child(lamps)
	lamps.call("setup", ranch, you)
	lamps.set_process(false)
	_tick(1, 3)


func after_each() -> void:
	PonyTraits.quirks_enabled = true


func _tick(phase: int, day: int) -> void:
	for n: Node3D in [m, knots, lamps]:
		n.call("tick", phase, day)


## Something was on at the pen this evening, and then she turns the lamp down.
func _turn_down() -> bool:
	lamps.call("stirred", pen)
	return lamps.call("use")


func _put(ids: Array) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for id: StringName in ids:
		var inst := PonyInstanceScript.create(id)
		pen.add_pony(inst)
		var p := pen.body_for(inst.uid)
		p.set_physics_process(false)
		out.append(p)
	return out


func _run(secs: float) -> void:
	for i in int(secs / STEP):
		m.call("_physics_process", STEP)
		knots.call("_process", STEP)
		lamps.call("_process", STEP)


func _look(at: Vector3) -> void:
	cam.global_position = you.global_position + Vector3(0, 1.6, 0)
	cam.look_at(at + Vector3(0, 0.4, 0.01))


func test_each_ties_one_a_day_and_you_see_it() -> void:
	_put([&"applejack", &"berrypunch"])
	var seen := false
	for i in 40:
		_run(0.5)
		seen = seen or not (m.get("now") as Dictionary).is_empty() and m.get("now").kind == &"knot"
	assert_true(seen, "one of them ties hers while you stand there")
	_run(90.0)
	assert_eq((knots.call("strips", pen) as Array).size(), 2)
	_run(30.0)
	assert_eq((knots.call("strips", pen) as Array).size(), 2, "one a day")
	_tick(1, 4)
	_run(120.0)
	assert_eq((knots.call("strips", pen) as Array).size(), 4)


func test_done_by_evening_without_you() -> void:
	_put([&"applejack", &"berrypunch", &"cheerilee"])
	you.global_position = Vector3(0, 0, 90)
	_tick(2, 3)
	_run(6.0)
	assert_eq((knots.call("strips", pen) as Array).size(), 3)


func test_nopony_ties_beside_one_who_was_sent() -> void:
	_put([&"applejack", &"berrypunch"])
	var story: Object = ranch.get_story()
	story.call("set_var", Knots.VAR, {"slot_1": [["ffaa88", "rarity", 22], ["88aaff", "applejack", 30]]})
	for i in 300:
		assert_false(int(knots.call("free_place", pen)) in [21, 22, 23, 30])
	_run(1.0)
	var rows: Array = knots.call("strips", pen)
	assert_eq(knots.call("stands_out", pen, rows[0]), 1.0, "hers stands out")
	assert_eq(knots.call("stands_out", pen, rows[1]), 0.0)


func test_strips_never_hang_in_the_gateway() -> void:
	var n := 0
	for k in Knots.ON_SIDE * 4:
		n += int((knots.call("place", pen, k) as Vector3) != Vector3.INF)
	assert_between(n, 34, 38)


func test_lamp_down_and_they_sleep_and_dawn_gives_them_back() -> void:
	var ps := _put([&"applejack", &"berrypunch", &"cheerilee"])
	assert_eq(lamps.call("offer", you.global_position), "", "by day there is none")
	_tick(2, 3)
	_run(3.0)
	you.global_position = lamps.call("hook", pen) * Vector3(1, 0, 1)
	assert_eq(lamps.call("offer", you.global_position), "", "at dusk it is not the first thing there is")
	lamps.call("stirred", pen)
	assert_eq(lamps.call("offer", you.global_position), "turn it down", "but the last")
	assert_true(_turn_down())
	_look(pen.global_position)
	_run(9.0)
	assert_eq(lamps.call("offer", you.global_position), "")
	for p in ps:
		assert_eq(p.get("scene_pose"), &"sleep")
	lamps.call("let_go", ps[0])
	assert_false(bool(ps[0].get("scene_hold")), "whoever is wanted gets up")
	_tick(0, 4)
	# (The lamps alone: a moment later they are up and saying hello to you, and held for that.)
	lamps.call("_process", STEP)
	for p in ps:
		assert_false(bool(p.get("scene_hold")))
		assert_false(bool(p.get("posed")))
	assert_true((lamps.get("lamps") as Dictionary).is_empty())


func _down(kind: StringName) -> Dictionary:
	_tick(3, 3)
	_run(3.0)
	var l: Dictionary = (lamps.get("lamps") as Dictionary).values()[0]
	l.kind = kind
	you.global_position = lamps.call("hook", pen) * Vector3(1, 0, 1)
	assert_true(_turn_down())
	_look(pen.global_position)
	_run(9.0)
	return l


func test_somepony_lights_it_behind_your_back() -> void:
	_put([&"applejack", &"berrypunch"])
	var l := _down(&"again")
	assert_false(l.lit, "not while you look")
	for n in Lamps.AGAIN:
		you.global_position = lamps.call("hook", pen) * Vector3(1, 0, 1) + Vector3(9, 0, 0)
		_look(you.global_position + Vector3(20, 0, 0))
		_run(3.0)
		assert_true(l.lit)
		assert_not_null(l.who, "somepony is up")
		_look(l.root.global_position)
		_run(1.5)
		assert_null(l.who, "and fast asleep")
		you.global_position = lamps.call("hook", pen) * Vector3(1, 0, 1)
		assert_true(_turn_down())
	you.global_position += Vector3(9, 0, 0)
	_look(you.global_position + Vector3(20, 0, 0))
	_run(8.0)
	assert_false(l.lit, "then it is enough")


func test_after_one_is_sent_it_lights_itself_and_nopony_is_up() -> void:
	var ps := _put([&"applejack", &"berrypunch"])
	ranch.get_story().call("set_var", "pen_sent", {"slot_1": {"day": 0, "id": "rarity", "x": 0, "z": 0, "road": true, "half": true}})
	_tick(3, 3)
	assert_eq(lamps.call("kind_for", pen), &"itself")
	var l := _down(&"itself")
	for n in 4:
		you.global_position = lamps.call("hook", pen) * Vector3(1, 0, 1) + Vector3(8, 0, 0)
		_run(5.0)
		assert_true(l.lit)
		for p in ps:
			assert_eq(p.get("scene_pose"), &"sleep")
		you.global_position = lamps.call("hook", pen) * Vector3(1, 0, 1)
		assert_true(_turn_down())


func test_every_evening_kind_runs() -> void:
	_put([&"applejack", &"berrypunch", &"cheerilee"])
	for d in range(3, 8):
		_tick(3, d)
		assert_true(lamps.has_method("_do_" + String(lamps.call("kind_for", pen))))
	var l := _down(&"peek")
	you.global_position += Vector3(9, 0, 0)
	_look(you.global_position + Vector3(20, 0, 0))
	_run(1.0)
	assert_not_null(l.who)


func test_gems_lie_there_and_are_picked_up() -> void:
	_put([&"applejack"])
	var y := Yard.new()
	ranch.add_child(y)
	y.call("setup", ranch, you)
	y.set_process(false)
	pen.set("_gems_by_rarity", {0: 6, 2: 30})
	you.global_position = Vector3(0, 0, 15)
	for i in 400:
		y.call("_process", 0.13)
		OS.delay_msec(1)
	var row: Dictionary = (y.get("_pens") as Dictionary).values()[0]
	assert_eq((row.gems as Array).size(), Yard.MOST, "never more than so many to draw")
	assert_eq(pen.gems(), 36, "nothing is taken from afar")


func test_every_sentence_has_three_answers_that_fit() -> void:
	const Tales := preload("res://world/camp_tales.gd")
	for r: Array in Pass.HEARD:
		assert_eq((r[1] as Array).size(), 3)
		assert_lt(("Psst. " + String(r[0])).length(), 33, r[0])
		for c: Array in r[1]:
			assert_gt(Tales.cell(c[0]), -1, c[0])
			assert_lt(String(c[2]).length(), 33, c[2])
			assert_ne(c[2], r[0], "it never comes out right of itself")


func test_a_full_pen_says_so() -> void:
	const I := preload("res://world/interaction.gd")
	assert_string_starts_with(I.prompt_for(I.priced(I.Kind.PEN_UPGRADE, 1.0, "Slot1", 175, true, "Big Pen", true), "E"), "Pen full.")
	assert_string_starts_with(I.prompt_for(I.priced(I.Kind.PEN_UPGRADE, 1.0, "Slot1", 175, true, "Big Pen", false), "E"), "E: Big Pen")


func test_one_of_two_shy_ones_gone_and_hers_stand_out() -> void:
	_put([&"stock_shy", &"stock_shy"])
	var two: Array = pen.ponies().duplicate()
	knots.call("tie", pen, two[0], 4)
	knots.call("tie", pen, two[1], 14)
	pen.remove_pony(two[0].uid)
	var rows: Array = knots.call("strips", pen)
	assert_eq(knots.call("stands_out", pen, rows[0]), 1.0, "hers")
	assert_eq(knots.call("stands_out", pen, rows[1]), 0.0, "her friend's does not")
	assert_false(int(knots.call("free_place", pen)) in [3, 5], "a gap beside it")


func test_a_lamp_that_is_down_is_dark() -> void:
	_put([&"applejack", &"berrypunch"])
	_tick(2, 3)
	_run(3.0)
	you.global_position = lamps.call("hook", pen) * Vector3(1, 0, 1)
	_tick(3, 3)
	assert_true(lamps.call("use"))
	assert_true((lamps.get("lamps") as Dictionary).values()[0].lit, "late, and nothing was on: they ask for one more, once")
	assert_true(lamps.call("use"))
	_run(1.0)
	var l: Dictionary = (lamps.get("lamps") as Dictionary).values()[0]
	assert_false(l.lit)


const Slumber := preload("res://world/home_slumber.gd")


func test_every_party_can_be_played_and_read() -> void:
	const Tales := preload("res://world/camp_tales.gd")
	var g := Slumber.new()
	for list: Array in Slumber.PARTIES:
		assert_between(list.size(), 2, 3)
		for step: StringName in list:
			assert_true(g.has_method("_begin_" + String(step)), step)
	g.free()
	for e: Array in Slumber.ENDS:
		assert_gt(Tales.cell(e[0]), -1, e[0])
		assert_lt(String(e[2]).length(), 33)
	for t: Array in Slumber.TELLS:
		for l: String in t:
			assert_lt(l.length(), 33, l)
	for i in Slumber.PARTIES.size():
		assert_ne(Slumber.PARTIES[i], Slumber.PARTIES[(i + 1) % Slumber.PARTIES.size()], "another one the next time")


func test_the_evenings_storm_is_only_that_evenings() -> void:
	const World := preload("res://systems/world_state.gd")
	var w: Object = World.new(3, 1200.0 * 5 + 300.0)
	w.evening_storm = 5
	w.set_elapsed(1200.0 * 5 + 301.0)
	assert_eq(w.weather(), World.weather_for(3, 5, 1), "the day is its own")
	w.set_elapsed(1200.0 * 5 + 700.0)
	assert_eq(w.weather(), World.Weather.STORM)
	w.set_elapsed(1200.0 * 6 + 700.0)
	assert_eq(w.weather(), World.weather_for(3, 6, 2))
	w.order([5, World.Weather.CLEAR, false])
	w.set_elapsed(1200.0 * 5 + 700.0)
	assert_eq(w.weather(), World.Weather.CLEAR, "a day made to order goes before it")


class PartyStory extends "res://test/test_pen_moments.gd".FakeStory:
	func has_flag(_f: String) -> bool: return false


class PartyRanch extends HomeRanch:
	func _init() -> void: story = PartyStory.new()
	var paid := 0
	func home_slumber() -> Node3D: return null
	func homes_real() -> bool: return false
	func crusader_camp() -> Object: return self
	func somepony(_d: int, _p: int) -> bool: return false
	func crusaders() -> Object: return self
	var pay := func(n: int) -> void: paid += n
	func _toast(_t: String) -> void: pass


class You extends CharacterBody3D:
	var held := false
	func carry_to(at: Vector3, _still := false) -> void:
		held = true
		global_position = at
	func let_go() -> void: held = false


## From the book to "Have fun: CHECK.", all six of them: by one who does it all, and by one who stands there and does nothing.
func test_every_party_comes_to_its_end() -> void:
	ranch.queue_free()
	ranch = add_child_autofree(PartyRanch.new())
	pen = Pen.new()
	pen.capacity = 8
	pen.slot_id = &"slot_1"
	ranch.add_child(pen)
	pen.set_physics_process(false)
	ranch.slot.pen = pen
	var p := You.new()
	ranch.add_child(p)
	m = Moments.new()
	ranch.moments = m
	ranch.add_child(m)
	m.call("setup", ranch, p)
	m.set_physics_process(false)
	lamps = Lamps.new()
	ranch.lamps = lamps
	ranch.add_child(lamps)
	lamps.call("setup", ranch, p)
	lamps.set_process(false)
	_put([&"applejack", &"berrypunch", &"cheerilee"])
	var g := Slumber.new()
	ranch.add_child(g)
	g.setup(ranch, p)
	g.set_process(false)
	g.set_physics_process(false)
	for n in 12:
		var lazy := n > 5
		ranch.paid = 0
		ranch.story.call("set_var", "slumber_n", n % 6)
		ranch.story.call("set_var", "slumber_day", -9)
		m.call("tick", 2, 10 + n)
		lamps.call("tick", 2, 10 + n)
		g.tick(2, 10 + n)
		p.global_position = pen.call("gate_point") + Vector3(0, 0, 3)
		for i in 60:
			g._process(0.11)
		assert_eq(g.state, Slumber.LAID, "party %d is laid" % n)
		p.global_position = pen.call("gate_point")
		assert_eq(g.offer(p.global_position), "open the book")
		assert_true(g.use())
		assert_true(pen.has_meta(&"party"), "no badge over a party")
		var passer := Node3D.new()
		ranch.add_child(passer)
		assert_null((preload("res://ui/bark.gd") as GDScript).call("pop", passer, "Welcome home!"), "nopony else has a word")
		var seen := {}
		var glass := {}
		var secs := 0.0
		while g.busy and secs < 240.0:
			secs += STEP
			seen[g.step] = true
			# (Whoever the lens leaves out is asked for what she holds, a thrown pillow too: two bots' games died of it, 2027-01-01. Here the
			# engine only says so, and that is counted at the end.)
			# (No frame ends in here, so what is to go at the end of one goes now.)
			for w: Dictionary in g._s.get("them", []):
				if is_instance_valid(w.held) and (w.held as Node).is_queued_for_deletion():
					(w.held as Node).free()
			for c: Node3D in g.cast.filter(func(x: Variant) -> bool: return is_instance_valid(x)):
				g._worn(c)
			for s: String in g.worn_alone():
				glass["worn " + s] = g.step
			for s: String in g.on_the_glass():
				glass[s.get_slice(" ", 0) + " " + s.get_slice(" ", 1)] = "%s at %.1f s of %s, party %d" % [s, secs, g.step, n]
			if secs > 12.0 and int(m.get("_phase")) == 2:
				# (Night falls in the middle of it.)
				m.call("tick", 3, 10 + n)
				lamps.call("tick", 3, 10 + n)
				g.tick(3, 10 + n)
			m.call("_physics_process", STEP)
			g._physics_process(STEP)
			g._process(STEP)
			if lazy or int(secs / STEP) % 12 != 0:
				continue
			if g.step == &"branch" and g._s.get("go", false):
				if float(g._s.beat) < 0.0:
					continue
			g.use()
		assert_false(g.busy, "party %d is over (%.0f s, at %s)" % [n, secs, g.step])
		for step: StringName in Slumber.PARTIES[n % 6]:
			assert_true(seen.has(step), "%s was done" % step)
		assert_eq(glass, {}, "nothing is on the lens, so nothing is dots")
		assert_eq(ranch.paid, Slumber.PAY, "paid once")
		assert_false(p.held, "on her own feet after it")
		assert_false(pen.has_meta(&"party"))
		assert_not_null((preload("res://ui/bark.gd") as GDScript).call("pop", passer, "Night."), "and then they have")
		assert_eq(g.offer(p.global_position), "", "not twice in an evening")
		assert_true((m.get("now") as Dictionary).is_empty(), "they are let go")
		g.tick(0, 11 + n)
		g._process(0.11)
		assert_eq(g.state, Slumber.OFF, "gone by morning")
	assert_eq(get_errors().map(func(e: Variant) -> String: return str(e.code) + str(e.rationale)).filter(func(t: String) -> bool:
		return t.contains("TypedArray") or t.contains("freed")), [], "nothing that is gone is touched")


func test_a_place_for_everypony() -> void:
	var ps := _put([&"octavia", &"applejack", &"vinylscratch", &"berrypunch", &"twilight", &"cheerilee", &"lyra", &"bonbon"])
	_tick(3, 3)
	_run(1.0)
	you.global_position = lamps.call("hook", pen) * Vector3(1, 0, 1)
	assert_true(_turn_down())
	assert_true(pen.has_meta(&"in_bed"), "no badge over sleepers")
	_look(pen.global_position)
	_run(30.0)
	var at := {}
	for s: Dictionary in (lamps.get("lamps") as Dictionary).values()[0].sleepers:
		assert_false(at.values().has(s.place), "one to a place")
		at[s.id] = s.place
		assert_lt(Yard._flat(s.p.global_position, Lamps.place(pen, s.place)), 0.1, "%s is in it" % s.id)
	assert_eq(at.size(), ps.size())
	assert_eq(absi(int(at[&"octavia"]) - int(at[&"vinylscratch"])), 1, "best friends side by side")
	assert_eq(absi(int(at[&"lyra"]) - int(at[&"bonbon"])), 1)
	for s: Dictionary in (lamps.get("lamps") as Dictionary).values()[0].sleepers:
		assert_true(is_instance_valid(s.get("quilt")), "%s has a quilt over her" % s.id)
	assert_eq(int((lamps.get("lamps") as Dictionary).values()[0].made), 10, "eight beds, a sheet and the lights")
	_tick(0, 4)
	_run(0.1)
	assert_false(pen.has_meta(&"in_bed"))
