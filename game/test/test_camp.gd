extends GutTest
## The Crusaders' camp (world/crusader_camp.gd, camp_tales.gd) and the small things of the night (world/night_small.gd): which nights, every
## tale ends whatever you pick, you always get up, nopony who was sent sits there, and what is told lies by the door once.
const Camp := preload("res://world/crusader_camp.gd")
const Tales := preload("res://world/camp_tales.gd")
const Small := preload("res://world/night_small.gd")
const Crew := preload("res://test/test_crusaders.gd")
const Host := preload("res://world/crusaders.gd")
const DT := 1.0 / 30.0
const DUSK := 2
const NIGHT := 3


class Heaven extends RefCounted:
	var rain := 0
	var now := 3 * 1200.0 + 900.0
	func weather() -> int:
		return rain
	func elapsed() -> float:
		return now


class Home extends Crew.Home:
	var _world := Heaven.new()
	var gone: Array = []
	var host: Node3D
	var _late_cart: Node3D = null
	func crusaders() -> Node3D:
		return host
	func _not_in_the_wild() -> Array:
		return gone
	func scene_free() -> bool:
		return true
	func mid_story() -> bool:
		return false
	func _toast(_t: String) -> void:
		pass


class Cart extends Node3D:
	var state := 0
	var tonight := true
	func calls_tonight(_day: int) -> bool:
		return tonight


var home: Home
var you: Crew.You
var c: Camp


func before_each() -> void:
	seed(5)
	home = Home.new()
	add_child_autofree(home)
	you = Crew.You.new()
	home.add_child(you)
	home.host = Host.new()
	home.add_child(home.host)
	var flat := func(_x: float, _z: float) -> float: return 0.0
	home.host.setup(home, you, flat)
	c = Camp.new()
	home.add_child(c)
	c.setup(home, you, flat)


func _vars() -> Dictionary:
	return home._game_state.story.vars


func _come(day := 3) -> void:
	var at: Vector2 = Camp.SPOTS[0][0]
	you.global_position = Vector3(at.x, 0, at.y + 30.0)
	for i in 900:
		c.tick(NIGHT, day)
		if c._made > 11:
			return
		await get_tree().process_frame
	fail_test("never pitched")


func _sit() -> void:
	you.global_position = c.at(0.0, 3.6)
	assert_eq(c.offer(you.global_position), "sit down")
	assert_true(c.use())


## Plays the clock on, `each` a step, till `done` or `secs` are over.
func _run(secs: float, done: Callable) -> bool:
	var t := 0.0
	while t < secs:
		if done.call():
			return true
		c._run(DT)
		c._physics_process(DT)
		t += DT
	return done.call()


func test_every_card_has_its_picture() -> void:
	var ids := {}
	for t: Dictionary in Tales.TALES:
		ids[t.id] = true
		assert_true(Tales.CELLS.has(t.pic), t.pic)
		assert_true(Camp.Left.PROP.has(t.left) and Camp.Left.SAYS.has(t.left), "by the door: %s" % t.left)
		assert_eq((t.ask as Array).size(), 2)
		for a: Dictionary in t.ask:
			assert_between((a.cards as Array).size(), 2, 3)
			for card: Array in a.cards:
				assert_true(Tales.CELLS.has(card[0]), card[0])
				assert_lt(String(card[1]).length(), 27, card[1])
	assert_gte(ids.size(), 6)


func test_which_nights() -> void:
	assert_true(c.due(3, NIGHT))
	assert_true(c.due(3, DUSK))
	assert_false(c.due(3, 1), "by day")
	assert_false(c.due(1, NIGHT), "too soon")
	home._world.rain = 3
	assert_false(c.due(3, NIGHT), "in a storm")
	home._world.rain = 0
	home._late_cart = Cart.new()
	home.add_child(home._late_cart)
	home._world.now = 4 * 1200.0 + 790.0
	assert_false(c.due(4, NIGHT), "the late cart's")
	home._world.now = 4 * 1200.0 + 1000.0
	assert_true(c.due(4, NIGHT), "it has been let go by")
	home._late_cart.state = 2
	assert_false(c.due(4, NIGHT), "you are after it")
	home._late_cart.state = 0
	home._game_state.story.set_flag("tumble_gone")
	assert_false(c.due(5, NIGHT), "the last stretch")


func test_every_tale_ends_whatever_you_pick() -> void:
	await _come()
	_sit()
	for t: Dictionary in Tales.TALES:
		for i in 3:
			c._tonight = 0
			c._then.clear()
			c.cards.put_away()
			c.tell(t.id)
			for beat in 2:
				assert_true(_run(40.0, func() -> bool: return c._asking), "%s asks" % t.id)
				c.pick(mini(i, (t.ask[beat].cards as Array).size() - 1))
			assert_true(_run(60.0, func() -> bool: return c.state == Camp.SAT and c.cards.visible), "%s ends" % t.id)
			assert_true(c.busy)
	c.get_up()
	assert_eq(you.carried, Vector3.INF)


func test_none_twice_before_all() -> void:
	await _come()
	var seen := {}
	for i in Tales.TALES.size():
		seen[c.next_tale()] = true
		_vars()["camp_told"] = (_vars().get("camp_told", []) as Array) + [c.next_tale()]
	assert_eq(seen.size(), Tales.TALES.size())


func test_you_get_up_in_the_middle_of_it() -> void:
	await _come()
	_sit()
	c._then.clear()
	c.tell("olden")
	_run(3.0, func() -> bool: return false)
	c.get_up()
	assert_false(c.busy)
	assert_eq(you.carried, Vector3.INF)
	assert_false(c.cards.visible)
	assert_false(_vars().has("camp_left"), "half a tale is none")


func test_her_log_is_empty_when_she_was_sent() -> void:
	home.gone = [&"scootaloo", &"applebloom"]
	await _come()
	assert_eq(c.crew.map(func(a: StageActor) -> StringName: return a.id), [&"sweetiebelle"])


func test_none_left_is_a_cold_fire() -> void:
	home.gone = [&"scootaloo", &"applebloom", &"sweetiebelle"]
	await _come()
	assert_true(c.crew.is_empty())
	assert_null(c._flame)
	you.global_position = c.at(0.0, 3.6)
	assert_eq(c.offer(you.global_position), "")


func test_the_day_after_once() -> void:
	_vars()["camp_left"] = {"id": "duck", "day": 1}
	c.tick(1, 3)
	assert_eq(_vars()["camp_left"], {}, "a day late is not at all")


func test_marshmallow_colors_and_fire() -> void:
	await _come()
	_sit()
	c._then.clear()
	c._toast()
	assert_true(_run(14.0, func() -> bool: return c.state == Camp.SAT), "it burns up and is over")
	assert_eq(c._eaten, 0)
	c._then.clear()
	c._toast()
	c._heat = 0.7
	c._take_out()
	assert_eq(c._eaten, 1)


func test_night_things_only_at_night_and_fireflies_go_in() -> void:
	var n := Small.new()
	home.add_child(n)
	n.setup(home, you, func(_x: float, _z: float) -> float: return 0.0)
	you.global_position = Vector3(Small.FLIES.x, 0, Small.FLIES.y + 20.0)
	n.tick(1, 3)
	assert_true(n.up.is_empty(), "by day")
	n.tick(NIGHT, 3)
	assert_true(n.up.has(&"flies"))
	var bits := [0]
	home.host.pay = func(b: int) -> void: bits[0] += b
	for i in Small.ENOUGH:
		n._flies[i] = Vector3(0.2, 1, 0.2)
	n._fly(DT)
	assert_eq(bits[0], Small.JAR_PAYS)
	n._fly(DT)
	assert_eq(bits[0], Small.JAR_PAYS, "once a night")
	n.tick(1, 4)
	assert_true(n.up.is_empty())
