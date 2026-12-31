extends GutTest
## The Salt & Cider (world/salt_bar.gd): what can be known without a town round it.

const Bar := preload("res://world/salt_bar.gd")
const Story := preload("res://world/apple_story.gd")
const DT := 1.0 / 60.0


## Stood through all the licks by somepony who presses `lag` seconds late, past `slack` of a lean.
func _stand(lag: float, slack: float, dt := DT) -> Dictionary:
	var falls := 0
	var first := -1.0
	for n in Bar.ROUNDS:
		var s := Vector2.ZERO
		var seen: Array[float] = []
		var t := 0.0
		while t < Bar.ROUND_SECS:
			t += dt
			seen.append(s.x)
			var x := seen[maxi(0, seen.size() - 1 - int(lag / dt))]
			var key := 0.0 if slack > 1.0 else -signf(x) if absf(x) > slack else 0.0
			s = Bar.step(s.x, s.y, key, Bar.air_at(t, n), dt)
			if absf(s.x) >= 1.0:
				falls += 1
				if first < 0.0:
					first = t
				s = Vector2.ZERO
	return {"falls": falls, "first": first}


func test_a_slow_hoof_still_stands() -> void:
	for lag: float in [0.1, 0.2, 0.3]:
		for slack: float in [0.15, 0.3]:
			assert_lte(int(_stand(lag, slack).falls), 1, "lag %.1f slack %.2f" % [lag, slack])
	assert_lte(int(_stand(0.25, 0.25, 1.0 / 30.0).falls), 1, "at 30 frames a second")


func test_doing_nothing_does_not_win_and_is_not_over_at_once() -> void:
	var r := _stand(0.0, 2.0)
	assert_gt(int(r.falls), 1)
	assert_gt(float(r.first), 1.0)


func test_a_key_always_beats_the_salt() -> void:
	assert_gt(Bar.PUSH, Bar.TIP + (Bar.SALTY[-1] as float), "held against the worst lean, it comes back")


func test_few_words_and_none_twice() -> void:
	var said: Array = Bar.WON + Bar.LOST
	for t: String in said:
		assert_lt(t.length(), 33, t)
		assert_eq(said.count(t), 1)
	assert_false(FileAccess.get_file_as_string("res://world/salt_bar.gd").contains(char(0x2014)))


func test_her_hooves_stay_put_when_she_leans() -> void:
	var t: Transform3D = Bar._sheared(Transform3D.IDENTITY, 1.0)
	assert_almost_eq((t * Vector3(0.2, 0, -0.4)).distance_to(Vector3(0.2, 0, -0.4)), 0.0, 0.001)
	assert_gt((t * Vector3(0, 1.5, 0)).x, 0.4)


func test_what_it_uses_is_there() -> void:
	assert_true(ResourceLoader.exists("res://data/ponies/%s.tres" % Bar.KEEP))
	var rx := RegEx.create_from_string("snd\", \"([a-z0-9_]+)\"")
	for m in rx.search_all(FileAccess.get_file_as_string("res://world/salt_bar.gd")):
		var id := m.get_string(1)
		assert_true(ResourceLoader.exists("res://assets/audio/scenes/%s.wav" % Story.SOUNDS.get(id, "apple/" + id)), id)


## A story with only what the bar asks of it.
class Town extends Node3D:
	var inside := true
	var o := Vector3.ZERO
	func at(x: float, z: float, up := 0.0) -> Vector3:
		return Vector3(x, up, z)


class Tale extends Node3D:
	var town := Town.new()
	var player := CharacterBody3D.new()
	var mode := "lead"
	var _busy := false
	var flags := {}
	func here() -> Vector2:
		return Vector2(player.position.x, player.position.z)
	func flag(f: String) -> bool:
		return flags.has(f)
	func _init() -> void:
		add_child(town)
		add_child(player)


func test_when_he_offers() -> void:
	var tale: Tale = add_child_autofree(Tale.new())
	var bar: Node3D = Bar.new()
	tale.add_child(bar)
	bar.call("setup", tale)
	bar.set_process(false)
	var stand := StageActor.new()
	stand.set_process(false)
	bar.add_child(stand)
	bar.set("keep", stand)
	tale.player.global_position = Vector3(Bar.YOU.x, 0.33, Bar.YOU.y)
	assert_eq(bar.call("offer"), "lick the salt")
	for m: String in ["run", "ready", "roofs", "cart", "duel", "hello"]:
		tale.mode = m
		assert_eq(bar.call("offer"), "", m)
	tale.mode = "wait"
	tale._busy = true
	assert_eq(bar.call("offer"), "")
	tale._busy = false
	tale.flags["apple_lick"] = true
	assert_eq(bar.call("offer"), "take on the barkeep")
	tale.flags["apple_salt_try"] = true
	assert_eq(bar.call("offer"), "lick the salt")
	tale.player.global_position = Vector3(-13.7, 0.33, 2.2)
	assert_eq(bar.call("offer"), "take on the barkeep")
	# Where somepony stops who has walked up to the bar (played: one in three stood here with nothing to press).
	tale.player.global_position = Vector3(-12.55, 0.33, 3.4)
	assert_eq(bar.call("offer"), "take on the barkeep")
	bar.set("_floored", 3.0)
	assert_eq(bar.call("offer"), "", "he is on the floor")
	bar.set("_floored", 0.0)
	tale.player.global_position = Vector3(0, 0.33, 2.2)
	assert_eq(bar.call("offer"), "")


## He falls all the way and gets up all the way, with no step in between.
func test_he_gets_up_as_smoothly_as_he_is_flat() -> void:
	assert_true(Bar._fallen(0.0).is_equal_approx(Transform3D.IDENTITY))
	var was: Vector3 = Bar._fallen(1.0) * Vector3(0, 1.5, 0)
	for i in range(1, 67):
		var now: Vector3 = Bar._fallen(smoothstep(0.0, 1.0, 1.0 - i / 66.0)) * Vector3(0, 1.5, 0)
		assert_lt(now.distance_to(was), 0.08)
		was = now


## The bar catches her once: she comes well back from the edge by herself, and never in one frame.
func test_the_bar_pushes_her_back() -> void:
	var s := Vector2(0.97, -Bar.SAVE)
	var least := 1.0
	for i in 60:
		var n := Bar.step(s.x, s.y, 0.0, Bar.SALTY[-1], DT)
		assert_lt(absf(n.x - s.x), 0.09)
		s = n
		least = minf(least, s.x)
	assert_lt(least, 0.55)
