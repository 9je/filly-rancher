extends GutTest
## N59 (playtest 2026-12-21): "Who wins horse racing is confusing AF and text might be wrong
## sometimes". The finish card and the track both tell the order RaceCard.run() decided.

const CardScript := preload("res://ui/race_result_card.gd")
const RunnersScript := preload("res://systems/company_runners.gd")


func test_the_card_names_the_real_winner_and_the_real_place_for_every_bet() -> void:
	var field: Array[Dictionary] = RaceCard.build_house_field(RunnersScript.load_shipped())
	var card := CardScript.new()
	add_child_autofree(card)
	for seed_value in range(1, 60):
		var result: Dictionary = RaceCard.run(field, seed_value)
		for lane in RaceCard.LANES:
			var won: int = RaceCard.payout(field, lane, 50, int(result["winner"]))
			card.show_finish(field, result, lane, 50, won)
			assert_eq(card.headline(), "%s wins!" % field[int(result["order"][0])]["name"])
			assert_eq(card.place_of_pick(), (result["order"] as Array).find(lane) + 1)
			assert_eq(card.verdict() == "You win!", lane == int(result["winner"]))


func test_past_the_wire_the_field_pulls_up_in_finishing_order() -> void:
	var field: Array[Dictionary] = RaceCard.build_house_field(RunnersScript.load_shipped())
	var track := RaceTrack.new()
	add_child_autofree(track)
	track.set_process(false)
	track.build()
	watch_signals(track)
	var result: Dictionary = RaceCard.run(field, 7)
	assert_true(track.start(field, result))
	var guard := 0
	while track.is_running() and guard < 4000:
		track._process(1.0 / 60.0)
		guard += 1
	assert_signal_emit_count(track, "winner_home", 1)
	assert_signal_emitted_with_parameters(track, "race_finished", [result["order"], result["winner"]])
	var order: Array = result["order"]
	for i in range(1, order.size()):
		assert_gt(track.runner(order[i - 1]).position.x, track.runner(order[i]).position.x - 0.001,
			"place %d stands ahead of place %d" % [i, i + 1])


## The film stands where the race is: lane_point() is world space even under an offset Strip.
func test_the_race_film_looks_at_the_track_itself() -> void:
	var src := FileAccess.get_file_as_string("res://world/race_cinematic.gd")
	assert_false(src.contains("return track.to_global"), "lane_point() is already world space")
