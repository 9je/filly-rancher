extends GutTest
## THE PUMP (world/pump.gd): when it stands there, what it takes, what it pays, and that nopony can live off it.

const Pump := preload("res://world/pump.gd")
const Gray := preload("res://world/gray_valley.gd")
const Gobs := preload("res://world/pump_gobs.gd")
const GameProps := preload("res://world/game_props.gd")
const Cal := preload("res://systems/story_calendar.gd")


class World:
	extends RefCounted
	var day := 9

	func cycle_index() -> int:
		return day


class State:
	extends RefCounted
	var story := Story.new()


class Home:
	extends Node3D
	var _game_state := State.new()
	var story: Story = _game_state.story
	var _world := World.new()


func test_it_comes_on_a_quiet_morning_or_on_the_seventh() -> void:
	assert_false(Pump.comes(4, 0, ""))
	assert_true(Pump.comes(5, 0, ""))
	assert_false(Pump.comes(5, 1, ""), "not on a morning with something else")
	assert_true(Pump.comes(6, 1, ""), "before the first sight, with one other")
	assert_false(Pump.comes(6, 2, ""), "never the third")
	assert_eq(Pump.since(6), 6)
	assert_eq(Pump.stage_for(12, Pump.since(12), "", false, false), Pump.DRY, "an old save: it is no news")
	assert_true(Pump.comes(2, 3, "steward"), "a save from before")


func test_what_stands_there() -> void:
	assert_eq(Pump.stage_for(5, -1, "", false, false), Pump.NONE)
	assert_eq(Pump.stage_for(5, 5, "", false, false), Pump.CRATE)
	assert_eq(Pump.stage_for(6, 5, "", false, false), Pump.CRATE)
	assert_eq(Pump.stage_for(7, 5, "", false, false), Pump.DRY)
	assert_eq(Pump.stage_for(7, 6, "steward", false, false), Pump.DRY, "they hurried")
	assert_eq(Pump.stage_for(8, 6, "steward", true, false), Pump.RUNS)
	assert_eq(Pump.stage_for(8, 6, "heist", false, false), Pump.DRY)
	assert_eq(Pump.stage_for(20, 6, "heist", true, true), Pump.FOUNTAIN)


func test_it_is_the_new_thing_of_its_day() -> void:
	var st := Story.new()
	var was: int = Cal.new_today(st, 5, [])
	st.set_var(Pump.CAME, 5)
	assert_eq(Cal.new_today(st, 5, []), was + 1)
	assert_eq(Cal.new_today(st, 6, []), was)


func _valley(sent: int, route := "steward") -> Array:
	var ranch: Home = autofree(Home.new())
	ranch.story.set_var("reveal_route", route)
	ranch.story.set_var("gray_sent", sent)
	var g: Node = autofree(Gray.new())
	g.set("ranch", ranch)
	return [ranch, g]


func test_the_tank_is_the_valley() -> void:
	var v := _valley(5)
	assert_almost_eq(float(v[1].drunk()), Gray.gone_for(5), 0.0001)
	assert_almost_eq(float(v[1].want()), float(v[1].drunk()), 0.0001)
	assert_eq(float(_valley(0)[1].drunk()), 0.0)


func test_a_crank_takes_a_little_and_a_plug_gives_back_until_the_morning() -> void:
	var v := _valley(5)
	var ranch: Home = v[0]
	var was: float = v[1].drunk()
	ranch.story.set_var(Pump.CRANKED, 2)
	assert_almost_eq(float(v[1].drunk()), was + 2 * Pump.EXTRA, 0.0001)
	ranch.story.set_var(Pump.CRANKED, 0)
	ranch.story.set_var(Pump.JAM_DAY, 9)
	assert_almost_eq(float(v[1].drunk()), was * Pump.LEFT_IN, 0.0001)
	ranch._world.day = 10
	assert_almost_eq(float(v[1].drunk()), was, 0.0001, "mended")


func test_a_crank_alone_grays_nothing() -> void:
	var v := _valley(0)
	(v[0] as Home).story.set_var(Pump.CRANKED, 6)
	assert_eq(float(v[1].drunk()), 0.0)


func test_spikes_jobs_empty_it() -> void:
	var v := _valley(8, "heist")
	var ranch: Home = v[0]
	var was: float = v[1].drunk()
	for j: String in ["key", "hole", "cake"]:
		ranch.story.set_flag("heist_" + j)
		assert_lt(float(v[1].drunk()), was, j)
		was = v[1].drunk()
	assert_eq(Gray.jobs_done(ranch.story), 3)
	ranch.story.set_flag("heist_end")
	assert_eq(float(v[1].drunk()), 0.0)


func test_wages() -> void:
	assert_eq(Pump.wage(0.0, 0), 100, "no way to lose")
	assert_eq(Pump.wage(1.0, 0), 400)
	assert_lt(Pump.wage(1.0, 2), Pump.wage(1.0, 1))
	assert_eq(Pump.wage(0.0, 9), 50, "never nothing: Economy.grant wants more than none")


func test_she_minds_for_two_days() -> void:
	assert_false(Pump.sulks(-1, 0))
	assert_true(Pump.sulks(9, 9))
	assert_true(Pump.sulks(9, 10))
	assert_false(Pump.sulks(9, 11))


func test_the_song_can_be_played() -> void:
	var was := 0.0
	for n: Array in Pump.SONG:
		assert_gt(float(n[0]) - was, Pump.FAIR, "never two at once")
		assert_true(int(n[1]) in [0, 1])
		was = n[0]
	assert_between(was, 10.0, 16.0)
	assert_eq(Pump.judge(0.0), 2)
	assert_eq(Pump.judge(-0.2), 1)
	assert_eq(Pump.judge(0.4), 0)


func test_he_breathes_in_and_out() -> void:
	assert_true(Pump.breathes_in(0.1))
	assert_false(Pump.breathes_in(Pump.IN + 0.1))
	assert_true(Pump.breathes_in(Pump.SNORE + 0.1))


func test_every_part_is_in_the_model() -> void:
	var p: Node3D = GameProps.make(&"pump")
	add_child_autofree(p)
	for id: String in ["Legs", "Belly", "Smile", "Polite", "Open", "Woozy", "Bliss", "Funnel", "Tank", "Fill", "Lid", "Wheel", "Plug"]:
		assert_not_null(p.find_child(id, true, false), id)
	for of: Array in [[&"pump_rail", "Flap"], [&"pump_crate", "Open"], [&"pump_crate", "Smile"], [&"sunny_back", "Valve"]]:
		var n: Node3D = GameProps.make(of[0])
		add_child_autofree(n)
		assert_not_null(n.find_child(of[1], true, false), "%s %s" % of)


func test_drops_end_and_then_cost_nothing() -> void:
	var g: MultiMeshInstance3D = Gobs.new()
	add_child_autofree(g)
	g.call("setup", func(_x: float, _z: float) -> float: return 0.0)
	assert_false(g.is_processing())
	for i in 200:
		g.call("fly", Vector3.UP, Vector3(1, 3, 0), Color.RED, 0.2, 0.5)
	g.call("run", PackedVector3Array([Vector3.ZERO, Vector3.ONE]), 0.4, Color.BLUE)
	assert_true(g.is_processing())
	for i in 80:
		g.call("_process", 0.05)
	assert_true(bool(g.call("still")))
	assert_false(g.is_processing())
	assert_false(g.visible)


## No game of a pony's is put where it stands (world/open_ground.gd).
func test_it_is_on_the_map_of_what_is_in_the_way() -> void:
	const Ground := preload("res://world/open_ground.gd")
	assert_almost_eq(Ground.PUMP.x, Pump.AT.x, 0.01)
	assert_almost_eq(Ground.PUMP.y, Pump.AT.z, 0.01)
	for f: Vector2 in Ground.FIELDS:
		assert_gt(f.distance_to(Vector2(Pump.AT.x, Pump.AT.z)), 10.0, str(f))


## (Nothing is drawn here, but a shader the engine can not read has no uniforms.)
func test_the_shaders_are_read() -> void:
	for of: Array in [["pump_fill", ["coats", "count", "level", "slosh", "all_of_them"]], ["color_run", ["amount", "front", "tail", "way"]]]:
		var names: Array = (load("res://shaders/%s.gdshader" % of[0]) as Shader).get_shader_uniform_list().map(func(u: Dictionary) -> String: return u.name)
		for n: String in of[1]:
			assert_true(names.has(n), "%s: %s" % [of[0], n])
