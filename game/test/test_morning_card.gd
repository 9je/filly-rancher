extends GutTest
## THE MORNING REPORT (overnight 2026-12-09, A1; owner 2026-12-08: his friend did not get
## "that you need to sleep" to grow ponies). The night's effect on every Drifter, pony by pony:
## who found her mark, who grew and by how much, who could not and why.

const RanchScript := preload("res://world/ranch.gd")
const PenScript := preload("res://world/pen.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")
const PlotDataScript := preload("res://systems/plot_data.gd")
const GeneratorScript := preload("res://systems/pony_generator.gd")
const MorningCardScript := preload("res://ui/morning_card.gd")


func _pen() -> Pen:
	var pen: Pen = PenScript.new()
	var plot: PlotData = PlotDataScript.new()
	plot.id = &"pen"
	plot.capacity = 4
	pen.configure(plot, &"slot_morning")
	autofree(pen)
	return pen


func _drifter(seed_value: int, bloom: float, hunger: float) -> PonyInstance:
	var inst := PonyInstanceScript.create(&"stock_curious")
	inst.stock = GeneratorScript.generate(seed_value).to_dict()
	inst.happiness = 1.0
	inst.hunger = hunger
	inst.bloom = bloom
	return inst


func test_the_night_is_told_pony_by_pony() -> void:
	var ranch: RanchScript = autofree(RanchScript.new())
	var pen := _pen()
	var nearly := _drifter(31, 0.95, 0.0)
	var growing := _drifter(32, 0.10, 0.0)
	var hungry := _drifter(33, 0.40, 1.0)
	for p in [nearly, growing, hungry]:
		pen.add_pony(p)
	var pens: Array[Pen] = [pen]
	var before := ranch._bloom_snapshot(pens)
	for i in 30:
		nearly.hunger = 0.0
		growing.hunger = 0.0
		hungry.hunger = 1.0
		pen.tick(1.0)
	var rows: Array = ranch.morning_rows(pens, before)
	assert_eq(rows.size(), 3)
	assert_eq(rows[0]["kind"], &"bloomed", "the one who found her mark comes first")
	assert_eq(rows[0]["name"], nearly.display_name())
	assert_ne(String(rows[0].get("talent", "")), "", "with her talent")
	assert_eq(rows[1]["kind"], &"held", "then the one who could not grow")
	assert_string_contains(String(rows[1]["reason"]), "Hungry", "and why")
	assert_eq(rows[2]["kind"], &"growing")
	assert_gt(float(rows[2]["to"]), float(rows[2]["from"]), "her bar moved")
	var lines := MorningCardScript.new()
	add_child_autofree(lines)
	lines.show_report(4, rows)
	var drawn: Array[String] = lines.drawn_lines()
	assert_eq(drawn[0], "Good morning! Day 4")
	assert_string_contains(drawn[1], "found her mark")
	assert_string_contains(drawn[3], "grew +")
	assert_eq(drawn[-1], "A pony with her mark is ready for a family.")


func test_a_pony_who_already_had_her_mark_is_not_reported() -> void:
	var ranch: RanchScript = autofree(RanchScript.new())
	var pen := _pen()
	var a := _drifter(41, 0.95, 0.0)
	pen.add_pony(a)
	for i in 30:
		a.hunger = 0.0
		pen.tick(1.0)
	assert_true(a.is_marked())
	var pens: Array[Pen] = [pen]
	var before := ranch._bloom_snapshot(pens)
	pen.tick(10.0)
	assert_eq(ranch.morning_rows(pens, before).size(), 0)


func test_no_drifters_says_how_the_loop_starts() -> void:
	assert_string_contains(MorningCardScript.footer_text([]), "Bring one home")
	var growing := [{"kind": &"growing", "name": "A", "from": 0.1, "to": 0.4}]
	assert_string_contains(MorningCardScript.footer_text(growing), "while you sleep")


func test_sleeping_queues_the_card_for_after_the_fade() -> void:
	var ranch: RanchScript = autofree(RanchScript.new())
	ranch.player = autofree(CharacterBody3D.new())
	ranch._game_state = autofree(preload("res://systems/game_state.gd").new())
	ranch._world = preload("res://systems/world_state.gd").new(1, 900.0)
	ranch.sleep_till_dawn()
	assert_true(ranch._morning_due, "a slept night leaves a report to show")


func test_the_sleep_prompt_says_what_the_night_grows() -> void:
	var I := preload("res://world/interaction.gd")
	var act := I.candidate(I.Kind.SLEEP, 1.0, "dawn")
	assert_eq(I.prompt_for(act, "E"), "E: sleep till dawn", "nothing to grow, nothing promised")
	act["growing"] = 3
	assert_eq(I.prompt_for(act, "E"), "E: sleep till dawn (3 ponies grow)")
	act["growing"] = 1
	assert_eq(I.prompt_for(act, "E"), "E: sleep till dawn (1 pony grows)")


## Click-through 2026-12-10: the card pauses the world, so it has to keep listening.
func test_the_card_still_hears_the_player_while_the_world_is_paused() -> void:
	var card := MorningCardScript.new()
	add_child_autofree(card)
	assert_eq(card.process_mode, Node.PROCESS_MODE_ALWAYS)
	card.show_report(2, [])
	get_tree().paused = true
	var go: Button = null
	for b in card.find_children("*", "Button", true, false):
		if (b as Button).text.contains("Start the day"):
			go = b
	assert_not_null(go)
	assert_true(go.can_process(), "the button works under the pause")
	go.pressed.emit()
	get_tree().paused = false
	assert_false(card.is_open())


func test_the_greeting_cools_by_day() -> void:
	assert_eq(MorningCard.title_for(2), "Good morning! Day 2")
	assert_eq(MorningCard.title_for(5), "Morning. Day 5")
	assert_eq(MorningCard.title_for(7), "Color Day.")


func test_it_says_what_to_do_today() -> void:
	var card: CanvasLayer = MorningCardScript.new()
	add_child_autofree(card)
	card.call("show_report", 5, [], "Hammering, in your barn")
	assert_eq((card.call("drawn_lines") as Array).back(), "Today: Hammering, in your barn")
	card.call("close")
	card.call("show_report", 6, [])
	assert_false(String((card.call("drawn_lines") as Array).back()).begins_with("Today"))
	card.call("close")
