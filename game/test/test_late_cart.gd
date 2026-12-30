extends GutTest
## THE LATE CART (world/late_cart.gd): the lantern's sight, the clock, the jar.

const LateCart := preload("res://world/late_cart.gd")


class StoryFake extends RefCounted:
	var flags := {}

	func has_flag(id: String) -> bool:
		return flags.has(id)

	func set_flag(id: String) -> void:
		flags[id] = true


class StateFake extends RefCounted:
	var story := StoryFake.new()


class RanchFake extends Node3D:
	var _game_state := StateFake.new()


var ranch: RanchFake
var player: CharacterBody3D
var cart: Node3D


func before_each() -> void:
	ranch = RanchFake.new()
	add_child_autofree(ranch)
	player = CharacterBody3D.new()
	ranch.add_child(player)
	cart = LateCart.new()
	ranch.add_child(cart)
	cart.setup(ranch, player, func(_x: float, _z: float) -> float: return 0.0)
	cart.set_process(false)
	player.global_position = Vector3(-40, 0, 0)


func test_it_comes_out_at_night_from_day_two_and_is_gone_by_morning() -> void:
	cart.tick(true, 0)
	assert_eq(cart.state, LateCart.AWAY, "not on the first night")
	cart.tick(false, 1)
	assert_eq(cart.state, LateCart.AWAY, "not by day")
	cart.tick(true, 1)
	assert_eq(cart.state, LateCart.PARKED)
	cart.tick(false, 2)
	assert_eq(cart.state, LateCart.AWAY)


func test_not_once_you_have_the_jar() -> void:
	ranch._game_state.story.set_flag("color_jar")
	cart.tick(true, 1)
	assert_eq(cart.state, LateCart.AWAY)


func test_it_sees_what_is_in_its_light_and_bolts_the_third_time() -> void:
	cart.tick(true, 1)
	cart.along = 20.0
	cart._place()
	await wait_physics_frames(2)
	var at: Vector3 = cart._on(20.0 + LateCart.AHEAD)
	var way: Vector3 = cart._way(20.0 + LateCart.AHEAD)
	assert_true(cart._sees(at + way * 6.0), "ahead, in the light")
	assert_false(cart._sees(at - way * 6.0), "behind it, in the dark")
	assert_false(cart._sees(at + way * 12.0), "past the end of the light")
	cart._beam_yaw = PI
	assert_true(cart._sees(at - way * 6.0), "behind it, when the light comes round")
	for i in 3:
		cart._seen()
	assert_eq(cart.state, LateCart.BOLTING)


func test_the_jar_falls_only_with_you_near_and_is_yours_to_take() -> void:
	cart.tick(true, 1)
	cart.along = 48.0
	cart._place()
	player.global_position = cart._on(0.0)
	cart._spill()
	assert_null(cart.jar, "nopony there to see it")
	player.global_position = cart._on(36.0)
	cart._spill()
	assert_not_null(cart.jar)
	assert_false(cart.take(), "too far off to take")
	player.global_position = cart.jar_at
	assert_true(cart.take())
	assert_true(ranch._game_state.story.has_flag("color_jar"))


func test_the_jar_that_falls_is_one_you_saw_on_its_tail() -> void:
	cart.tick(true, 1)
	assert_eq(cart._jars.size(), 3)
	cart.along = LateCart.RUT
	cart._place()
	player.global_position = cart._on(36.0)
	cart._spill()
	assert_eq(cart._jars.filter(func(j: Node3D) -> bool: return j.visible).size(), 2)


func test_it_goes_off_out_of_sight_and_never_stops_in_view() -> void:
	ranch._game_state.story.set_flag("late_cart_seen")
	cart.tick(true, 1)
	cart.state = LateCart.ROLLING
	cart.along = LateCart.HIDES - 5.0
	cart._place()
	cart._roll(LateCart.SPEED, 0.1)
	assert_eq(cart.state, LateCart.ROLLING, "not before the bend")
	cart.along = cart.length() - LateCart.AHEAD - LateCart.FADES * 0.5
	cart._fade(0.5)
	assert_almost_eq(cart._lamp.light_energy, 0.8, 0.01)
	cart.along = LateCart.HIDES + 1.0
	cart._place()
	cart._roll(LateCart.SPEED, 0.1)
	assert_eq(cart.state, LateCart.AWAY, "past it, with nopony looking")


## (Twilight's show began by itself over the spill: ranch.gd _story_ground asks where the cart is.)
func test_the_story_is_where_the_cart_is() -> void:
	assert_false((cart.here() as Vector3).is_finite(), "nothing out, no ground taken")
	cart.tick(true, 1)
	assert_false((cart.here() as Vector3).is_finite(), "parked, it asks for nothing yet")
	cart.state = LateCart.ROLLING
	cart.along = 12.0
	assert_almost_eq((cart.here() as Vector3).distance_to(cart._on(12.0)), 0.0, 0.01)
	cart.tick(false, 2)
	assert_false((cart.here() as Vector3).is_finite())
