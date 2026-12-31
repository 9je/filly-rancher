extends GutTest
## Appleloosa (world/appleloosa.gd, apple_line.gd, apple_story.gd, apple_chase.gd): what can be known
## without a valley round it.

const Town := preload("res://world/appleloosa.gd")
const Line := preload("res://world/apple_line.gd")
const Story := preload("res://world/apple_story.gd")
const Chase := preload("res://world/apple_chase.gd")
const FILES := ["res://world/appleloosa.gd", "res://world/apple_line.gd", "res://world/apple_story.gd", "res://world/apple_chase.gd"]


func _town() -> Node3D:
	var t: Node3D = autofree(Town.new())
	(t.get("_noise") as FastNoiseLite).seed = 21
	(t.get("_noise") as FastNoiseLite).frequency = 0.045
	return t


func test_the_rails_lie_flat_and_run_out_through_the_rock() -> void:
	var t := _town()
	for z: float in [Town.MAIN_Z, Town.SIDE_Z]:
		for x in range(-110, 111, 5):
			assert_almost_eq(float(t.call("h", float(x), z)), 0.0, 0.05, "rail at %d, %.0f" % [x, z])


func test_the_street_is_walkable_and_the_rim_is_not() -> void:
	var t := _town()
	for z in range(-22, 40):
		assert_lt(absf(float(t.call("h", 0.0, float(z))) - float(t.call("h", 0.0, z + 1.0))), 0.2)
	for p: Vector2 in [Vector2(-72, 10), Vector2(72, 10), Vector2(0, 74), Vector2(0, -60)]:
		assert_gt(float(t.call("h", p.x, p.y)), 3.0, "no wall at %s" % p)


func test_everything_named_is_there() -> void:
	var rx := RegEx.create_from_string("&\"([a-z0-9_]+)\"")
	for f: String in FILES:
		var src := FileAccess.get_file_as_string(f)
		for m in rx.search_all(src):
			var id := m.get_string(1)
			if id.begins_with("ap_"):
				assert_true(ResourceLoader.exists("res://assets/models/games/%s.glb" % id), "%s: no model %s" % [f, id])
		var snd := RegEx.create_from_string("snd\"?,? ?\\(?\"([a-z0-9_]+)\"")
		for m in snd.search_all(src):
			var id := m.get_string(1)
			assert_true(ResourceLoader.exists("res://assets/audio/scenes/%s.wav" % Story.SOUNDS.get(id, "apple/" + id)), "%s: no sound %s" % [f, id])
	for row: Array in Story.FOLK:
		assert_true(ResourceLoader.exists("res://data/ponies/%s.tres" % row[1]))


func test_few_words() -> void:
	for row: Array in Story.FOLK:
		for t: String in row[6]:
			assert_lt(t.length(), 33, t)
	for r: Array in Story.LEAD:
		assert_lt((r[1] as String).length(), 33, r[1])
	var rx := RegEx.create_from_string("(?:_bark|say)\"?\\(?[^\\n]*?\"([A-Z.][^\"\\n]+)\"\\)")
	for f: String in FILES:
		var src := FileAccess.get_file_as_string(f)
		assert_false(src.contains(char(0x2014)), f)
		for m in rx.search_all(src):
			assert_lt(m.get_string(1).length(), 33, m.get_string(1))


func test_her_car_is_a_box_car_with_another_ahead_of_it() -> void:
	assert_eq(Story.CARS[Story.HERS], &"ap_box")
	assert_eq(Story.CARS[Story.HERS + 1], &"ap_box")
	assert_eq(Story.HERS, Chase.HERS)
	assert_eq(Story.PITCH, Chase.PITCH)
	for i in Chase.VENTS:
		assert_eq(Story.CARS[i], &"ap_box", "a valve needs a roof")


func test_the_line_goes_round() -> void:
	var l: Node3D = autofree(Line.new())
	assert_eq(Line.STRIP * Line.STRIPS, 600.0)
	assert_eq(fposmod(300.0, Line.TRACK), 0.0)


func test_the_sky_goes_there_by_steps_and_comes_back() -> void:
	var sky: Node = autofree(preload("res://world/sky_rig.gd").new())
	sky.set("_current", {"sky_top": Color.RED, "light_energy": 0.4})
	sky.set("_desert", 0.5)
	var half: Color = sky.call("_as_seen")["sky_top"]
	sky.set("_desert", 1.0)
	assert_ne(half, sky.call("_as_seen")["sky_top"])
	assert_ne(half, Color.RED)
	sky.set("_desert", 0.0)
	assert_eq(sky.call("_as_seen")["sky_top"], Color.RED)


## Something in the town always says what there is to do, and nothing done says it again (owner 2026-12-24: "idk if there's more to do").
func test_what_there_is_to_do_is_lit() -> void:
	var done := {}
	var has := func(f: String) -> bool: return done.has(f)
	assert_eq(Story.to_do("lead", has).size(), 4, "the judge's three, and the salt")
	for f: String in ["apple_hats", "apple_weeds", "apple_photo"]:
		done[f] = true
	assert_has(Story.to_do("lead", has), Story.TO_NOON, "then high noon")
	assert_eq(Story.to_do("ready", has), [Story.TO_CAR] as Array[Vector2])
	for m: String in ["duel", "run", "cart", "roofs", "lever"]:
		assert_eq(Story.to_do(m, has).size(), 0, m)
	done["apple_done"] = true
	assert_does_not_have(Story.to_do("", has), Story.TO_TRAIN)
	done["apple_salt"] = true
	done["herd_done"] = true
	done["apple_dust"] = true
	for m: String in ["", "wait"]:
		assert_eq(Story.to_do(m, has), [Story.TO_TRAIN] as Array[Vector2], "all done: home")
