extends GutTest
## TUMBLE'S OWN TAG (world/tumble_paper.gd), the cart for whoever kept them all (world/twist_cart.gd).

const Paper := preload("res://world/tumble_paper.gd")
const Cart := preload("res://world/twist_cart.gd")


func test_when_she_wears_it() -> void:
	assert_false(Paper.wears(1, false, false, false), "Day 2")
	assert_true(Paper.wears(2, false, false, false))
	assert_false(Paper.wears(9, false, false, true), "she has a real one")
	assert_false(Paper.wears(9, false, true, false), "she has seen the plan")
	assert_false(Paper.wears(9, true, false, false), "she is not here any more")


func test_she_asks_once_at_the_door_or_later_anywhere() -> void:
	assert_true(Paper.asks(2, 1, false, 10.0))
	assert_false(Paper.asks(2, 1, false, 80.0))
	assert_true(Paper.asks(4, 0, false, 80.0))
	assert_false(Paper.asks(4, 2, false, 10.0), "not in the dark")
	assert_false(Paper.asks(4, 1, true, 10.0))


func test_the_stranger_in_the_cart_wears_the_tag_and_the_cart_their_sun() -> void:
	var cart: Node3D = Cart.new()
	add_child_autofree(cart)
	cart.call("build", Cart.stranger())
	assert_not_null(cart.get("pony"))
	assert_not_null(cart.find_child("Tag", true, false))
	var suns := get_tree().get_nodes_in_group(&"acres_suns").filter(func(n: Node) -> bool: return cart.is_ancestor_of(n))
	assert_eq(suns.size(), 2)
	assert_eq(str(suns[0].get_meta(&"sun_place")), "cart")
