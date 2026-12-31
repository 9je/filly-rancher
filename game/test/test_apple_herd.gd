extends GutTest
## The herd at noon (world/apple_herd.gd, world/buffalo.gd): what it pays, where they run, and what a pie does.

const Herd := preload("res://world/apple_herd.gd")
const Buffalo := preload("res://world/buffalo.gd")


func test_it_pays_for_the_fed_and_the_bales_and_him() -> void:
	assert_eq(Herd.worth(0, 0, false, true), 0)
	assert_gt(Herd.worth(16, 5, true, true), Herd.worth(16, 5, false, true))
	assert_gt(Herd.worth(16, 5, true, true), Herd.worth(16, 2, true, true))
	assert_lte(Herd.worth(16, 5, true, true), 110, "no more than the other games of a day")
	assert_lt(Herd.worth(16, 5, true, false), Herd.worth(8, 3, false, true), "a repeat is a fifth")


func test_they_come_round_the_clock_and_down_a_lane() -> void:
	for lane: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		for weave: float in [-1.9, 0.0, 1.9]:
			for z in range(36, 43):
				assert_gt(absf(Herd.lane_x(lane, z, weave)), 4.6, "through the clock tower at z %d" % z)
			for z in range(-4, 20):
				assert_lt(absf(Herd.lane_x(lane, z, weave)), 6.0, "into the porches")
		assert_almost_eq(Herd.lane_x(lane, 0.0, 0.0), lane, 0.01)


func test_every_lane_can_be_reached_from_behind_the_bales() -> void:
	for row: Array in Herd.WAVES:
		assert_lt(absf(float(row[2])), Herd.HALF + Herd.WIDE)
	var was := -1.0
	for row: Array in Herd.WAVES:
		assert_gt(float(row[0]), was, "in order")
		was = row[0]


func test_a_face_that_is_down_gets_no_pie() -> void:
	var b: Node3D = autofree(Buffalo.make(&"bf_bark", 1.0))
	b.set("low", 1.0)
	assert_false(Herd.is_up({"kind": "low", "n": b}))
	b.set("low", 0.0)
	assert_true(Herd.is_up({"kind": "low", "n": b}))
	assert_false(Herd.is_up({"kind": "chief", "n": b}), "his mouth is shut")
	b.set("gape", 1.0)
	assert_true(Herd.is_up({"kind": "chief", "n": b}))


func test_one_of_them_has_all_its_parts_and_can_lick() -> void:
	for id: StringName in Buffalo.KINDS + [&"bf_chief", &"bf_heart"]:
		var b: Node3D = add_child_autofree(Buffalo.make(id, 1.0))
		b.set("pace", 8.0)
		b.set("licking", true)
		b.set("gape", 1.0)
		await wait_process_frames(3)
		assert_true((b.get("_parts") as Dictionary).has_all(["Body", "Head", "LegFL", "LegFR", "LegBL", "LegBR"]), id)
		assert_gt(b.global_position.z - (b.call("face") as Vector3).z, 1.0, "%s looks along -z" % id)


func test_every_bark_is_short() -> void:
	for f: String in ["res://world/apple_herd.gd"]:
		var re := RegEx.create_from_string("(?:pop\\([^\"]*|_bark\", )\"([^\"]+)\"")
		for m in re.search_all(FileAccess.get_file_as_string(f)):
			assert_lt(m.get_string(1).length(), 33, m.get_string(1))
	for h: String in Herd.HECKLES:
		assert_lt(h.length(), 33, h)


func test_the_hay_tower_stands_on_itself_and_grows_a_bale_at_a_time() -> void:
	const Hay := preload("res://world/apple_hay.gd")
	assert_eq(Hay.how_many(0), Hay.LEAST)
	assert_eq(Hay.how_many(3), Hay.LEAST + 3)
	assert_eq(Hay.how_many(99), Hay.MOST)
	for i in range(6, Hay.MOST):
		var a: Vector3 = Hay.slot(i)[0]
		var b: Vector3 = Hay.slot(i - 1)[0]
		assert_almost_eq(a.y - b.y, Hay.TALL, 0.001)
		assert_lt(Vector2(a.x - b.x, a.z - b.z).length(), 0.6, "bale %d lies on nothing" % i)
	for t: String in Hay.SAYS:
		assert_lt(t.length(), 33, t)
	for z in range(20, 30):
		for lane: float in [-4.0, 4.0]:
			assert_gt(absf(Herd.lane_x(lane, z, 1.9) - Hay.SPOT.x), 3.0, "the herd runs through it")


class Tosser extends Node3D:
	var an: AnimationPlayer
	func get_animation_player() -> AnimationPlayer: return an


## Somepony who throws as fast as she may sees every throw through, and her legs never cut in on it.
func test_a_throw_is_seen_through() -> void:
	var you := Tosser.new()
	add_child_autofree(you)
	you.an = AnimationPlayer.new()
	you.add_child(you.an)
	var lib := AnimationLibrary.new()
	for id: StringName in [&"idle", &"trot", &"rear"]:
		var a := Animation.new()
		a.length = 1.4
		lib.add_animation(id, a)
	you.an.add_animation_library(&"", lib)
	you.an.play(&"rear", 0.0, 1.4 * Herd.SEEN / Herd.AGAIN_IN)
	var t := 0.0
	while Herd.throwing(you.an) and t < 2.0:
		you.an.advance(1.0 / 60.0)
		t += 1.0 / 60.0
	assert_between(t, Herd.AGAIN_IN - 0.05, Herd.AGAIN_IN + 0.02)
	you.an.play(&"trot")
	assert_false(Herd.throwing(you.an))
