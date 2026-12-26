extends GutTest
## The kept ponies' stories on world/kept_story.gd: when they are due, and the shapes each one is played on.

const Kept := preload("res://world/kept_story.gd")
const Sewing := preload("res://world/rarity_thread.gd")
const Maud := preload("res://world/maud_set.gd")
const Ink := preload("res://world/twilight_ink.gd")
const FILES: Array[String] = ["aj_rope", "rarity_thread", "maud_set", "twilight_ink", "dash_kite"]


func test_due_once_a_day_and_only_so_many() -> void:
	assert_true(Kept.turn(1, 1, 5, 0, 3, -1, false))
	assert_false(Kept.turn(2, 1, 5, 0, 3, -1, false), "not at another hour")
	assert_false(Kept.turn(1, 1, 5, 1, 3, 5, false), "not twice in a day")
	assert_false(Kept.turn(1, 1, 5, 3, 3, 4, false), "not when it is over")
	assert_false(Kept.turn(1, 1, 5, 0, 3, -1, true), "not for the Steward")


func test_each_has_a_name_a_key_and_a_card() -> void:
	var keys := {}
	for f in FILES:
		var s: Node = (load("res://world/%s.gd" % f) as Script).new()
		assert_ne(s.get("HER"), &"", f)
		assert_false(keys.has(s.get("KEY")), f)
		keys[s.get("KEY")] = true
		assert_between(String(s.get("card")).length(), 5, 28, f)
		s.free()


func test_what_is_said_over_a_head_is_short() -> void:
	var re := RegEx.create_from_string('BarkScript\\.pop\\([^\\n]*')
	var words := RegEx.create_from_string('"([^"]+)"')
	for f in FILES:
		for m in re.search_all(FileAccess.get_file_as_string("res://world/%s.gd" % f)):
			for w in words.search_all(m.get_string()):
				assert_lte(w.get_string(1).length(), 34, w.get_string(1))


func test_every_stroke_lies_on_the_cloth() -> void:
	for day in 3:
		for line: PackedVector2Array in Sewing.pattern(day):
			for p in line:
				assert_lte(absf(p.x), Sewing.W * 0.5 - 0.3, "day %d" % day)
				assert_lte(absf(p.y), Sewing.D * 0.5 - 0.3, "day %d" % day)
	assert_eq(Sewing.pattern(2).size(), 7)


func test_the_wind_can_be_outrun() -> void:
	assert_lt(Sewing.WIND, 4.0, "slower than a trot")
	var line := PackedVector2Array([Vector2.ZERO, Vector2(2, 0), Vector2(2, 3)])
	assert_almost_eq(Sewing.length(line), 5.0, 0.001)
	assert_eq(Sewing.point(line, 3.0), Vector2(2, 1))


func test_the_pause() -> void:
	assert_eq(Maud.how(0.4), -1)
	assert_eq(Maud.how(Maud.RISE * 0.9), 0)
	assert_eq(Maud.how(Maud.RISE * 1.3), 1)
	var there := [0, 0, 0]
	for night in 3:
		for i in Maud.SEATS.size():
			there[night] += int(Maud.full(night, i))
	assert_eq(there, [6, 3, 0])


func test_the_ink() -> void:
	assert_eq(Ink.shown(0.0), 1.0)
	assert_eq(Ink.shown(Ink.SHOWS), 0.0)
	for day in 3:
		assert_eq(Ink.TRAILS[day].size(), Ink.WORDS[day].size())
		assert_gt(Ink.hoofs(day).size(), 12)
		for p: Vector2 in Ink.TRAILS[day]:
			assert_lt(p.distance_to(Ink.HOME), 44.0, "it is struck past 45")


class Book:
	extends RefCounted
	var d := {}
	func get_var(k: String, or_: Variant) -> Variant:
		return d.get(k, or_)
	func set_var(k: String, v: Variant) -> void:
		d[k] = v


func test_one_new_story_a_morning_and_one_an_evening() -> void:
	const Turns := preload("res://world/kept_turns.gd")
	var b := Book.new()
	assert_true(Turns.may(b, "tune", 5), "the first to ask")
	assert_true(Turns.may(b, "tune", 5), "and it stays hers")
	assert_false(Turns.may(b, "aj", 5))
	assert_true(Turns.may(b, "show", 5), "evenings have their own")
	assert_false(Turns.may(b, "ink", 5))
	# Played: nothing else begins that morning, the next one does.
	b.d["tune_n"] = 1
	b.d["tune_day"] = 5
	assert_false(Turns.may(b, "aj", 5))
	assert_true(Turns.may(b, "aj", 6))
	assert_true(Turns.may(b, "tune", 6), "what has begun goes on")
	# Walked past for two days: it steps aside.
	assert_false(Turns.may(b, "tail", 7))
	assert_true(Turns.may(b, "tail", 8))


func test_every_kept_story_has_its_turn() -> void:
	const Turns := preload("res://world/kept_turns.gd")
	for f in FILES:
		var s: Node = (load("res://world/%s.gd" % f) as Script).new()
		var half: Array[String] = Turns.EVENING if int(s.get("hour")) == 2 else Turns.MORNING
		assert_true(half.has(s.get("KEY")), f)
		s.free()


## Owner 2026-12-24: "we already got her and it's quests again". She lives with you a while first, and no arrow
## leads to any of these.
func test_a_story_waits_till_she_has_settled_in() -> void:
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	var at := src.find("func _story_lead() -> Node3D:")
	assert_false(src.substr(at, src.find("\nfunc ", at + 5) - at).contains("in kept_stories()"), "no arrow")
	assert_gte((load("res://world/kept_story.gd") as GDScript).get_script_constant_map()["SETTLES"], 2)



## Owner, 2026-12-24: "pigs ... are in way of fluttershy bringing bunnies over".
func test_the_pigs_have_a_place_off_the_little_ones_way() -> void:
	var rope: GDScript = load("res://world/aj_rope.gd")
	var strays: GDScript = load("res://world/strays.gd")
	var aside: Vector2 = rope.get("ASIDE")
	var house: Vector2 = strays.get("HOUSE")
	var door := house + Vector2(-3.0, 1.9).rotated(-float(strays.get("HOUSE_YAW")))
	var near := Geometry2D.get_closest_point_to_segment(aside, strays.get("CAMP"), door)
	assert_gt(aside.distance_to(near), float(rope.get("ASIDE_R")) + 4.0, "the way there")
	assert_gt(aside.distance_to(house), 12.0, "their own yard")
	assert_lt(aside.distance_to(rope.get("FIELD")), 9.0, "and still in the field, or they are clamped back into it")
