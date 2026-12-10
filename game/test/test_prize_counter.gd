extends GutTest
## THE PRIZE COUNTER (plan 2026-12-08 C2), where the chip cage was. Palace-only prizes that do
## something real: decorations stood on the ranch, a top hat and a visor she wears, a lucky
## horseshoe (one more rare sighting tomorrow), and Trixie's contract on the plinth. The bits go
## first; a refusal changes nothing; a one-off is never sold twice; it all survives a save.
##
## A REAL ranch.tscn, like test_palace_interior.gd: what is under test is the cashier's window
## and what buying does to the world. Every menu opened here is shut again.

const PrizeCounterScript := preload("res://systems/prize_counter.gd")
const AccessoriesScript := preload("res://systems/accessories.gd")
const InteractionScript := preload("res://world/interaction.gd")
const GameStateScript := preload("res://systems/game_state.gd")
const CompendiumScript := preload("res://systems/compendium.gd")
const RanchScene := preload("res://world/ranch.tscn")

var ranch: Node3D


func before_all() -> void:
	ranch = RanchScene.instantiate()
	add_child(ranch)
	await wait_for_signal(ranch.gate_report_finished, 120.0)


func after_all() -> void:
	if ranch != null and is_instance_valid(ranch):
		ranch.free()


func before_each() -> void:
	ranch.set("_interactive", false)
	var story: Story = _gs().story
	story.set_var(PrizeCounterScript.VAR, [])
	story.set_var(PrizeCounterScript.CHARM_VAR, -1)
	story.set_var(Decor.VAR, [])
	_gs().player.accessory = -1


func _gs() -> Node:
	return ranch.get("_game_state")


func _set_bits(n: int) -> void:
	(ranch.call("get_economy") as Economy).bits = n


func _bits() -> int:
	return (ranch.call("get_economy") as Economy).bits


# --- the shelf itself ------------------------------------------------------------------------

func test_the_shelf_has_six_to_eight_prizes_and_one_plinth() -> void:
	var n := PrizeCounterScript.PRIZES.size()
	assert_between(n, 6, 8)
	var plinths := PrizeCounterScript.PRIZES.filter(func(p: Dictionary) -> bool:
		return bool(p.get("plinth", false)))
	assert_eq(plinths.size(), 1)
	for p: Dictionary in PrizeCounterScript.PRIZES:
		assert_between(int(p.cost), 300, 20000, String(p.id))
		assert_false(String(p.name).contains("--") or String(p.name).contains(String.chr(0x2014)))
		if p.has("decor"):
			assert_false(Decor.find(StringName(p.decor)).is_empty(), "%s stands somewhere" % p.id)
		if p.has("wear"):
			assert_gte(AccessoriesScript.index_of(StringName(p.wear)), AccessoriesScript.count(),
				"%s is worn, and never offered free in the creator" % p.id)


# --- buying -----------------------------------------------------------------------------------

func test_a_decoration_costs_its_price_and_stands_on_the_ranch() -> void:
	_set_bits(5000)
	var got: Dictionary = ranch.call("buy_prize", &"neon_star")
	assert_true(bool(got.ok), str(got))
	assert_eq(_bits(), 3500, "the price came out")
	assert_true(Decor.owns(_gs().story, &"prize_neon_star"))
	await get_tree().process_frame
	assert_not_null((ranch.get("_decor") as Node).get_node_or_null(^"prize_neon_star"), "standing on the ranch now")


func test_short_of_bits_is_refused_and_changes_nothing() -> void:
	_set_bits(1000)
	var got: Dictionary = ranch.call("buy_prize", &"slot_machine")
	assert_false(bool(got.ok))
	assert_eq(String(got.why), PrizeCounterScript.SHORT)
	assert_eq(_bits(), 1000)
	assert_false(Decor.owns(_gs().story, &"prize_slot"))
	assert_false(PrizeCounterScript.owns(_gs().story, &"slot_machine"))


func test_a_one_off_cannot_be_bought_twice() -> void:
	_set_bits(9000)
	assert_true(bool((ranch.call("buy_prize", &"top_hat") as Dictionary).ok))
	var left := _bits()
	var again: Dictionary = ranch.call("buy_prize", &"top_hat")
	assert_false(bool(again.ok))
	assert_eq(String(again.why), PrizeCounterScript.OWNED)
	assert_eq(_bits(), left, "the second try cost nothing")


func test_a_piece_to_wear_goes_on_at_once_and_comes_off_at_the_counter() -> void:
	_set_bits(3000)
	assert_true(bool((ranch.call("buy_prize", &"top_hat") as Dictionary).ok))
	assert_eq(int(_gs().player.accessory), AccessoriesScript.index_of(&"top_hat"), "she has it on")
	ranch.call("_on_prize_wear", &"top_hat")
	assert_eq(int(_gs().player.accessory), -1, "off")
	ranch.call("_on_prize_wear", &"top_hat")
	assert_eq(int(_gs().player.accessory), AccessoriesScript.index_of(&"top_hat"), "back on")


func test_a_piece_she_does_not_own_cannot_be_put_on() -> void:
	ranch.call("_on_prize_wear", &"dealer_visor")
	assert_eq(int(_gs().player.accessory), -1)


func test_the_lucky_horseshoe_gives_one_more_sighting_tomorrow_and_waits_to_be_spent() -> void:
	_set_bits(1000)
	var today: int = (ranch.call("get_world_state") as WorldState).cycle_index()
	assert_true(bool((ranch.call("buy_prize", &"lucky_charm") as Dictionary).ok))
	assert_eq(_bits(), 700)
	var story: Story = _gs().story
	assert_eq(PrizeCounterScript.extra_sightings(story, today), 0, "not today")
	assert_eq(PrizeCounterScript.extra_sightings(story, today + 1), 1, "tomorrow")
	var again: Dictionary = ranch.call("buy_prize", &"lucky_charm")
	assert_eq(String(again.why), PrizeCounterScript.CHARM_WAITING, "one at a time")
	assert_eq(_bits(), 700)
	# Its day: the cap is one higher.
	assert_true(RareGate.sighting_due(2, -INF, 3600.0, 1), "a third sighting on the charm's day")
	assert_false(RareGate.sighting_due(2, -INF, 3600.0, 0), "two is the cap on any other")


func test_the_plinth_contract_puts_trixie_in_the_saddlebag() -> void:
	var bag: Storage = ranch.call("_bag")
	while bag.count() > 0:
		bag.release()
	_set_bits(25000)
	var got: Dictionary = ranch.call("buy_prize", &"trixie")
	assert_true(bool(got.ok), str(got))
	assert_eq(_bits(), 5000)
	var ids: Array = bag.contents().map(func(i: PonyInstance) -> StringName: return i.data_id)
	assert_has(ids, &"trixie", "she is in the saddlebag")
	assert_gte(int(_gs().compendium.state_of(&"trixie")), CompendiumScript.State.CAUGHT)
	assert_eq(String((ranch.call("buy_prize", &"trixie") as Dictionary).why), PrizeCounterScript.OWNED)
	while bag.count() > 0:
		bag.release()


# --- the save -----------------------------------------------------------------------------------

func test_what_she_won_comes_back_with_the_save() -> void:
	_set_bits(20000)
	for id: StringName in [&"neon_star", &"dealer_visor", &"lucky_charm"]:
		assert_true(bool((ranch.call("buy_prize", id) as Dictionary).ok), String(id))
	var back: Node = GameStateScript.new()
	back.from_dict(_gs().to_dict())
	assert_true(PrizeCounterScript.owns(back.story, &"neon_star"))
	assert_true(PrizeCounterScript.owns(back.story, &"dealer_visor"))
	assert_true(Decor.owns(back.story, &"prize_neon_star"))
	assert_eq(int(back.player.accessory), AccessoriesScript.index_of(&"dealer_visor"), "still wearing it")
	assert_eq(PrizeCounterScript.charm_day(back.story), PrizeCounterScript.charm_day(_gs().story))
	back.free()


# --- the window -------------------------------------------------------------------------------

func test_the_cashier_window_opens_the_prize_counter_and_its_lobby_button_the_lobby() -> void:
	(_gs().story as Story).set_flag("palace_open")
	ranch.call("enter_palace", true)
	var interior: Node3D = ranch.get("palace_interior")
	ranch.get("player").global_position = interior.call("station_point", &"cage")
	await get_tree().physics_frame
	var action: Dictionary = ranch.call("current_interaction")
	assert_eq(String(action.get("subject", "")), "cage")
	assert_true(InteractionScript.prompt_for(action, "E").to_lower().contains("prize counter"))
	assert_true(bool(ranch.call("perform_interaction", action)))
	var prize: CanvasLayer = ranch.get("prize_menu")
	assert_true(bool(prize.call("is_open")), "the Prize Counter, not the lobby")
	assert_false(bool(ranch.get("casino_menu").call("is_open")))
	prize.emit_signal("lobby_requested")
	assert_false(bool(prize.call("is_open")))
	assert_true(bool(ranch.get("casino_menu").call("is_open")), "every game is still a press away")
	ranch.get("casino_menu").call("close")
	ranch.call("exit_palace", true)
	await get_tree().process_frame
	assert_false(get_tree().paused)


func test_two_presses_buy_through_the_menu() -> void:
	_set_bits(2000)
	ranch.call("enter_palace", true)
	var prize: CanvasLayer = ranch.get("prize_menu")
	assert_true(bool(prize.call("open")))
	assert_true(bool(prize.call("press_prize", &"dealer_visor")), "the first press lifts it")
	assert_eq(_bits(), 2000, "and spends nothing")
	assert_eq(prize.call("armed"), &"dealer_visor")
	assert_true(bool(prize.call("press_prize", &"dealer_visor")), "the second buys")
	assert_eq(_bits(), 1200)
	assert_true(PrizeCounterScript.owns(_gs().story, &"dealer_visor"))
	assert_false(bool(prize.call("press_prize", &"top_hat")), "a prize she cannot afford is refused")
	prize.call("close")
	ranch.call("exit_palace", true)
	await get_tree().process_frame
