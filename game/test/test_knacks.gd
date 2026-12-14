extends GutTest
## OVERHAUL M5: race knacks at level 3 (docs/DEPTH.md).

const PonyInstanceScript := preload("res://systems/pony_instance.gd")


func _stock(race: String, level: int) -> PonyInstance:
	var inst: PonyInstance = PonyInstanceScript.new()
	inst.uid = StringName("k_%s_%d" % [race, level])
	inst.stock = {"race": race, "seed": 7, "coat": 0, "mane": 0, "eyes": 0}
	inst.level = level
	return inst


func test_knacks_come_at_level_three_by_race() -> void:
	assert_eq(PonyYield.knack(_stock("earth", 2)), &"", "not yet at level 2")
	assert_eq(PonyYield.knack(_stock("earth", 3)), PonyYield.GREEN_HOOF)
	assert_eq(PonyYield.knack(_stock("pegasus", 3)), PonyYield.CLOUD_CATCHER)
	assert_eq(PonyYield.knack(_stock("unicorn", 4)), PonyYield.SPARK)


func test_green_hoof_eats_slower() -> void:
	var a := _stock("earth", 0)
	var b := _stock("earth", 3)
	a.hunger = 0.0
	b.hunger = 0.0
	Needs.tick(a, 100.0)
	Needs.tick(b, 100.0)
	assert_almost_eq(b.hunger, a.hunger * PonyYield.GREEN_HOOF_HUNGER, 0.0001)


func test_cloud_catcher_brings_every_fourth_gem_as_two() -> void:
	var plain := _stock("earth", 3)
	var peg := _stock("pegasus", 3)
	for p in [plain, peg]:
		p.hunger = 0.0
		p.happiness = 1.0
		Production.reset_progress(p.uid)
	var g1 := 0
	var g2 := 0
	for i in 400:
		g1 += Production.tick(plain, 1.0)
		g2 += Production.tick(peg, 1.0)
	assert_gt(g1, 0)
	assert_eq(g2, g1 + g1 / PonyYield.CLOUD_CATCHER_EVERY, "a quarter more, in doubles")


func test_spark_lifts_her_pen_mates() -> void:
	var pen: Pen = preload("res://world/pen.gd").new()
	var plot: PlotData = preload("res://systems/plot_data.gd").new()
	plot.id = &"pen"
	plot.capacity = 3
	pen.configure(plot, &"slot_knack")
	autofree(pen)
	var uni := _stock("unicorn", 3)
	var mate := _stock("earth", 0)
	uni.happiness = 1.0
	mate.happiness = 0.3
	assert_true(pen.add_pony(uni))
	assert_true(pen.add_pony(mate))
	var plain_pen: Pen = preload("res://world/pen.gd").new()
	plain_pen.configure(plot, &"slot_knack2")
	autofree(plain_pen)
	var lone := _stock("earth", 0)
	lone.uid = &"k_lone"
	lone.happiness = 0.3
	assert_true(plain_pen.add_pony(lone))
	for i in 50:
		pen.tick(1.0)
		plain_pen.tick(1.0)
	assert_gt(mate.happiness, lone.happiness + 0.05, "a happy settled unicorn cheers the pen")
