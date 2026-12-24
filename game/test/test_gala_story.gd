extends GutTest
## The gala (world/gala_story.gd): when it is on, what the dance asks, and that everything it names is there.

const Story_ := preload("res://world/gala_story.gd")
const Folk := preload("res://world/gala_folk.gd")
const Manners := preload("res://world/gala_manners.gd")
const Cake := preload("res://world/gala_cake.gd")
const Place := preload("res://world/canterlot.gd")


func test_the_coach_comes_of_an_evening_and_not_every_one() -> void:
	assert_false(Story_.tonight(5, 2, -1), "not before Day 6")
	assert_false(Story_.tonight(6, 1, -1), "not by day")
	assert_true(Story_.tonight(6, 2, -1))
	assert_true(Story_.tonight(9, 3, -1), "it waits for you")
	assert_false(Story_.tonight(8, 2, 6))
	assert_true(Story_.tonight(9, 2, 6))


func test_a_dance_can_be_danced() -> void:
	for evening in 6:
		var all := Story_.figure(evening, 0)
		assert_gt(all.size(), 45)
		var t := -10.0
		var was := ""
		for r: Array in all:
			assert_gte(float(r[0]) - t, 0.99, "one a beat at most")
			assert_true(Manners.KEYS.has(r[1]))
			if r[1] != "down" or was != "down":
				assert_ne(r[1], was if r[1] != "laugh" else "", "never the same twice running")
			t = r[0]
			was = r[1]
		var laughs := all.filter(func(r: Array) -> bool: return r[1] == "laugh").map(func(r: Array) -> int: return int(float(r[0]) / 3.0))
		assert_eq(laughs, Story_.LAUGHS, "he laughs where the band stops for it")
	assert_ne(Story_.figure(0, 0), Story_.figure(1, 0), "another figure another evening")
	assert_gt(float(Story_.figure(0, 28)[0][0]), 28.0 * 3.0, "it starts again from where it stopped")


func test_a_guest_does_it_before_you_do() -> void:
	for r: Array in Story_.ROUNDS:
		var t := -1.0
		for n: Array in r[1]:
			assert_gt(float(n[0]), t)
			assert_true(Manners.KEYS.has(n[1]))
			t = n[0]


func test_everything_named_is_there() -> void:
	for id: StringName in Folk.WEAR:
		assert_true(ResourceLoader.exists(Folk.DIR + id + ".glb"), id)
	for t: Array in Story_.THEMES + [Story_.EXTRAS]:
		for id: StringName in t:
			assert_true(Folk.WEAR.has(id), id)
	for w: String in Story_.WAYS:
		assert_true(Place.WAYS.has(w), w)
		assert_true(ResourceLoader.exists(Folk.DIR + "ga_" + w + ".glb"), w)
	for id in Story_.GIFTS:
		var d := Decor.find(id)
		assert_false(d.is_empty(), id)
		assert_true(ResourceLoader.exists(d.scene), id)
	var re := RegEx.create_from_string("snd\\(\"([a-z_]+)\"")
	for f: String in ["gala_story", "gala_cake", "gala_manners"]:
		for m in re.search_all(FileAccess.get_file_as_string("res://world/%s.gd" % f)):
			if not m.get_string(1).ends_with("_"):
				assert_true(ResourceLoader.exists("res://assets/audio/scenes/gala/%s.wav" % m.get_string(1)), m.get_string(1))


func test_what_the_guests_say_is_short() -> void:
	for s: String in Story_.EXTRA_SAYS:
		assert_lte(s.length(), 42, s)
	var all: Array = []
	for r: Array in Story_.COURT_SAYS + Story_.COURT_GRAY:
		all.append(r[1])
	for r: Array in Story_.BALL_SAYS:
		all.append_array([r[1], r[2]])
	for s: String in all:
		assert_lte(s.length(), 32, s)
	assert_eq(Story_.NUMBERS.size(), 21)


func test_moondancer_is_somepony() -> void:
	var data := load("res://data/ponies/moondancer.tres") as PonyData
	assert_not_null(data)
	assert_eq(data.id, &"moondancer")
	var body := PonyVisuals.build(data)
	add_child_autofree(body)
	assert_eq(body.find_children("Wear_*", "Node3D", true, false).size(), 2, "a sweater, and her glasses")


func test_the_tower_gets_narrower() -> void:
	for i in Cake.TIERS - 1:
		assert_gt(Cake.size_of(i), Cake.size_of(i + 1))
	assert_gt(Cake.size_of(Cake.TIERS - 1), 0.2)
