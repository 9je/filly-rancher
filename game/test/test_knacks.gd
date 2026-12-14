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
