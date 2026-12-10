extends GutTest
## BRAMBLE INTRODUCES HERSELF (playtest 2026-12-07 item 2: "no bramble introduction"). Her
## hello only played if you talked to her, and E at the stall opened straight to trading, so
## most players never heard it. Now the first E at the stall is her hello, and the stall
## opens when she is done; after that, E opens the stall straight away.

const InteractionScript := preload("res://world/interaction.gd")
const RanchScene := preload("res://world/ranch.tscn")

var ranch: Node3D


func before_all() -> void:
	ranch = RanchScene.instantiate()
	add_child(ranch)
	await wait_for_signal(ranch.gate_report_finished, 120.0)
	# Gates stand the cast only on --people; this test is about one of them.
	ranch.set("_interactive", true)
	ranch.call("_setup_people")
	ranch.set("_interactive", false)
	await wait_process_frames(2)


func after_all() -> void:
	if ranch != null and is_instance_valid(ranch):
		ranch.free()


func test_the_first_visit_to_the_stall_is_bramble_s_hello_then_the_stall() -> void:
	var story: Story = ranch.get("_game_state").story
	story.set_flag("met_bramble", false)
	var people: Node = ranch.get("people")
	var market: CanvasLayer = ranch.get("market_menu")
	assert_not_null(people, "people")
	assert_not_null(market, "market menu")
	var act := InteractionScript.candidate(InteractionScript.Kind.MARKET, 1.0)
	assert_true(ranch.call("perform_interaction", act))
	assert_true(people.call("is_talking"), "Bramble says hello first")
	assert_false(bool(market.call("is_open")), "the stall waits for her")
	# Talk her through to the end.
	var steps := 0
	while people.is_talking() and steps < 40:
		if people.runner.has_choices():
			people.talk_box.chose.emit(0)
		else:
			people.talk_box.advanced.emit()
		steps += 1
	await wait_process_frames(4)
	assert_false(people.call("is_talking"), "her hello finished")
	assert_true(story.has_flag("met_bramble"), "she has met Bramble")
	assert_true(bool(market.call("is_open")), "the stall opened after her hello")
	market.call("close")
	await wait_process_frames(2)
	assert_true(ranch.call("perform_interaction", act))
	assert_false(people.call("is_talking"), "no hello the second time")
	assert_true(bool(market.call("is_open")), "the stall opens straight away")
	market.call("close")
