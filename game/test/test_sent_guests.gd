extends GutTest
## A PONY YOU HAVE SENT NEVER COMES BACK, nor for a part in somepony else's game (char_games/char_game.gd is_gone): Pinkie Pie
## jumped out of Minuette's camera two days after she was sent.

const GAMES := "res://char_games/%s.gd"


class FakeRanch extends Node3D:
	var gone: Array = []
	func _not_in_the_wild() -> Array: return gone


var ranch: FakeRanch


func before_each() -> void:
	ranch = FakeRanch.new()
	ranch.name = "Ranch"
	get_tree().root.add_child(ranch)


func after_each() -> void:
	ranch.free()


func _game(id: String) -> Node:
	var g: Node = (load(GAMES % id) as GDScript).new()
	add_child_autofree(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.call("begin")
	return g


func test_with_nopony_gone_everypony_has_her_own_part() -> void:
	assert_eq(ranch.get_path(), ^"/root/Ranch")
	assert_eq(_game("minuette").get("_pops_out"), &"pinkiepie")
	assert_true(_game("flitter").call("_who") in [&"derpyhooves", &"cloudchaser"])
	assert_true((_game("cloudchaser").get("who") as Array).has(&"pinkiepie"))


## (Twice each: they go turn about.)
func test_nopony_who_was_sent_has_a_part() -> void:
	ranch.gone = ["pinkiepie", "rarity", "fluttershy", "lightningdust", "flitter", "derpyhooves", "cloudchaser", "octavia", "bonbon", "aloeblossom", "moondancer"]
	for i in 2:
		assert_false(ranch.gone.has(String(_game("minuette").get("_pops_out"))))
		assert_eq(_game("minuette").get("turn_kind"), &"jump")
		assert_false(ranch.gone.has(String(_game("flitter").call("_who"))))
		var who: Array = _game("cloudchaser").get("who")
		assert_eq(who.size(), 3)
		for id: StringName in who:
			assert_false(ranch.gone.has(String(id)), id)
			assert_eq(who.count(id), 1, id)
			assert_true(ResourceLoader.exists("res://data/ponies/%s.tres" % id), id)
		assert_eq(_game("vinylscratch").get("turn_kind"), &"scratch")
		assert_eq(_game("lyra").get("turn_kind"), &"hands")
		assert_eq(_game("lotusblossom").get("turn_kind"), &"big")


func test_only_one_cactus_however_fast_you_hop() -> void:
	var g := _game("nightlight")
	var you := CharacterBody3D.new()
	add_child_autofree(you)
	g.set("player", you)
	var cells: Array[Dictionary] = []
	for i in 9:
		cells.append({"on": i < 3})
	g.set("cells", cells)
	g.set("surge", 2.0)
	g.set("_caught", 1)
	g.call("_down")
	assert_eq(float(g.get("surge")), 2.0, "the light is on its way already")
