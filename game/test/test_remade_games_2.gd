extends "res://test/test_remade_games.gd"
## Spitfire's, Shining Armor's, Sunset's, Braeburn's, Lightning Dust's, Pokey's, Aloe's and Coco's as they are since 2026-12-30:
## a second part, never the same one twice running, and the rule each hangs on.
const SPITFIRE := preload("res://char_games/spitfire.gd")
const SHINING := preload("res://char_games/shiningarmor.gd")
const SUNSET := preload("res://char_games/sunsetshimmer.gd")
const BRAEBURN := preload("res://char_games/braeburn.gd")
const DUST := preload("res://char_games/lightningdust.gd")
const POKEY := preload("res://char_games/pokeypierce.gd")
const ALOE := preload("res://char_games/aloeblossom.gd")
const COCO := preload("res://char_games/cocopommel.gd")
const ALL: Array[GDScript] = [SPITFIRE, SHINING, SUNSET, BRAEBURN, DUST, POKEY, ALOE, COCO]


func test_never_the_same_turn_twice_running() -> void:
	for script in ALL:
		var was: StringName = &""
		for i in 4:
			var g := _game(script)
			g.begin()
			assert_ne(g.turn_kind, was, script.resource_path)
			was = g.turn_kind


func test_out_for_a_rematch_after_a_load_it_is_not_the_first_one_again() -> void:
	for script in ALL:
		script.set("_last_turn", -1)
		var g := _game(script)
		g.begin()
		var first: StringName = g.turn_kind
		script.set("_last_turn", -1)
		g = _game(script)
		g.pony.set_meta(&"plays_again", true)
		g.begin()
		assert_ne(g.turn_kind, first, script.resource_path)


func test_her_drill_is_never_the_same_and_has_all_three_in_it() -> void:
	for tier in 3:
		var g := _game(SPITFIRE)
		g.tier = tier
		g.begin()
		assert_eq(g.orders.size(), g.need)
		for what: StringName in [&"run", &"jump", &"halt"]:
			assert_true(what in g.orders, "%s at %d" % [what, tier])


func test_the_cart_cuts_the_corner_and_keeps_its_length() -> void:
	var g := _game(BRAEBURN)
	g.begin()
	g.kart = Node3D.new()
	g.add_child(g.kart)
	g.kart_at = Vector3(0, 0, 0)
	g.kart_way = Vector3(0, 0, -1)
	# You go off sideways: it comes round after you, never as far out as you went.
	for i in 60:
		g._trail(Vector3(0.05 * i, 0, -1.75), 0.016)
	assert_almost_eq(g.kart_at.distance_to(Vector3(2.95, g.kart_at.y, -1.75)), 1.75, 0.05)
	assert_gt(g.kart_at.x, 0.4)
	assert_lt(g.kart_at.x, 2.0)


func test_a_ball_is_a_goal_only_where_he_will_be() -> void:
	var g := _game(BRAEBURN)
	g.begin()
	g.weed = Node3D.new()
	g.add_child(g.weed)
	g.weed.visible = false
	g.across = Vector3.RIGHT
	g._run_t = 0.0
	g._land = Vector3(g._his_x(0.72), 0, 3)
	assert_true(g._good())
	g._land = Vector3(-2.6, 0, 3)
	assert_false(g._good())


func test_only_ponies_who_are_still_here_come_to_the_bath() -> void:
	var g := _game(ALOE)
	g.begin()
	assert_eq(g._names().size(), 3)
	assert_false(&"aloeblossom" in g._names())


func test_the_far_ring_of_her_straight_line_is_clear_of_the_cones() -> void:
	# (Whoever turned round in it had a cone down with her tail.)
	assert_lt(1.6 + SPITFIRE.STEP * (SPITFIRE._pairs() - 1), SPITFIRE.LINE - 2.0)


func test_the_drained_bath_is_full_again_only_with_the_plug_in() -> void:
	var g := _game(ALOE)
	g.begin()
	g.part_now = &"plug"
	g._hits = 3
	g._in = 2
	g._on_plug(g.c + Vector3(2.0, 0, 0))
	assert_eq(g._in, 2, "beside it is not on it")
	assert_eq(g.misses, 1)
