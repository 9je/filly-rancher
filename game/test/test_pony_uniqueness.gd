extends GutTest
## OVERHAUL 5a / audit section 1: no generated pony is ever the same as another in one save,
## across reloads too.

const UniquenessScript := preload("res://systems/pony_uniqueness.gd")
const GeneratorScript := preload("res://systems/pony_generator.gd")
const GameStateScript := preload("res://systems/game_state.gd")


func test_six_hundred_drifters_share_no_look_and_no_name() -> void:
	var u := UniquenessScript.new()
	var keys := {}
	var names := {}
	for i in 600:
		var look: PonyLook = u.next_look(20721716, {"foal": i % 9 == 0})
		var k := UniquenessScript.key_of(look)
		var n := GeneratorScript.make_name(look.rng_seed)
		assert_false(keys.has(k), "look %d repeats an earlier one" % i)
		assert_false(names.has(n), "name %s repeats" % n)
		keys[k] = true
		names[n] = true
	gut.p("rejected draws: %d" % u.rejected)


func test_a_reload_never_draws_the_same_ponies_again() -> void:
	var u := UniquenessScript.new()
	var first: Array = []
	for i in 40:
		first.append(UniquenessScript.key_of(u.next_look(7)))
	var again := UniquenessScript.from_dict(JSON.parse_string(JSON.stringify(u.to_dict())))
	assert_eq(again.counter, u.counter)
	for i in 40:
		var k := UniquenessScript.key_of(again.next_look(7))
		assert_false(k in first, "a reloaded save drew a pony from before the reload")


func test_an_old_save_registers_the_drifters_she_owns() -> void:
	var look: PonyLook = GeneratorScript.generate(123456)
	var gs: Node = GameStateScript.new()
	var inst := PonyInstance.new()
	inst.data_id = &"stock_a"
	inst.stock = look.to_dict()
	gs.ponies.append(inst)
	var d: Dictionary = gs.to_dict()
	d.erase(GameStateScript.KEY_UNIQUENESS)
	gs.from_dict(d)
	assert_true(gs.uniqueness.seen_look(look), "her pen pony's look must be taken")
	assert_true(gs.uniqueness.seen_name(GeneratorScript.make_name(123456)))
	gs.free()
