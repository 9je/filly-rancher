extends GutTest
## THE MAGIC DUEL (world/magic_duel.gd, duel_play.gd): nopony who was sent is in it, no part of it can go on for ever, nopony
## leaves the field, and what is put on her, and on you, comes off.

const Duel := preload("res://world/magic_duel.gd")
const Play := preload("res://world/duel_play.gd")
const Calendar := preload("res://systems/story_calendar.gd")


class FakeStory extends RefCounted:
	var flags := {}
	var vars := {}
	func has_flag(f: Variant) -> bool: return flags.has(str(f))
	func set_flag(f: Variant) -> void: flags[str(f)] = true
	func get_var(k: Variant, d: Variant = null) -> Variant: return vars.get(str(k), d)
	func set_var(k: Variant, v: Variant) -> void: vars[str(k)] = v


class FakeState extends RefCounted:
	var story := FakeStory.new()



class FakeRanch extends Node3D:
	var _game_state := FakeState.new()
	var sent: Array = []
	func _delivered_named_ids() -> Array: return sent


var ranch: FakeRanch
var you: CharacterBody3D
var w: Node3D


func before_each() -> void:
	ranch = add_child_autofree(FakeRanch.new())
	you = CharacterBody3D.new()
	var v := Node3D.new()
	v.name = "Visuals"
	you.add_child(v)
	ranch.add_child(you)
	w = Duel.new()
	ranch.add_child(w)
	w.call("setup", ranch, you, func(_x: float, _z: float) -> float: return 0.0)


func _gone_are(ids: Array) -> void:
	ranch.sent = ids


func test_the_gone_list_is_read() -> void:
	_gone_are(["trixie"])
	assert_eq((w.call("_gone") as Array).size(), 1)


func test_without_her_there_is_no_duel() -> void:
	assert_false(w.call("sent_off"))
	_gone_are(["trixie"])
	assert_true(w.call("sent_off"))


func test_without_twilight_somepony_else_stands_there() -> void:
	assert_eq(w.call("foe_id"), &"twilight")
	_gone_are(["twilight"])
	assert_eq(w.call("foe_id"), &"starlightglimmer")
	assert_false(w.call("sent_off"))
	_gone_are(["twilight", "starlightglimmer"])
	assert_true(w.call("sent_off"))


func test_nopony_who_was_sent_is_on_the_list() -> void:
	var sent := ["twilight", "applejack", "rainbowdash", "pinkiepie", "pokeypierce", "sweetiebelle"]
	_gone_are(sent)
	for row: Array in w.call("_cast_list"):
		assert_false(sent.has(String(row[1])), "%s" % [row])


func test_its_day_is_the_calendars() -> void:
	var rows := Calendar.ORDER.filter(func(r: Dictionary) -> bool: return StringName(r.id) == &"magic_duel")
	assert_eq(rows.size(), 1)
	assert_eq(int(rows[0].day), Duel.D_FIRST_DAY)


func test_the_glass_is_where_you_can_reach_it() -> void:
	for z: float in Play.THIN:
		var at: Vector2 = Play._wall(z)
		assert_true(Play.H_ROOM.grow(1.5).has_point(at), "%s" % at)
		assert_gt(at.distance_to(Play.TANK), Play.TANK_R + 1.5)


func test_the_glass_gets_thinner() -> void:
	var p: Node3D = w.get("dp")
	p.set("_t", 0.0)
	assert_eq(float(p.call("hard")), Play.HARD)
	p.set("_t", 70.0)
	assert_lt(float(p.call("hard")), Play.HARD * 0.6)


func test_you_stay_on_the_field() -> void:
	var p: Node3D = w.get("dp")
	for room: Rect2 in [Play.D_ROOM, Play.H_ROOM, Play.T_ROOM]:
		for at: Vector2 in [Vector2(-200, 0), Vector2(0, -200), Vector2(200, 200), Play.TANK]:
			var k: Vector2 = p.call("_keep", at, room)
			assert_true(room.grow(0.01).has_point(k), "%s in %s" % [k, room])
			assert_gt(k.distance_to(Play.TANK), Play.TANK_R - 0.01)


func test_the_amulet_fills() -> void:
	var a: float = w.call("fullness")
	ranch._game_state.story.set_var("duel_n", 1)
	_gone_are(["a", "b", "c"])
	assert_gt(float(w.call("fullness")), a)
	_gone_are(range(40))
	assert_lte(float(w.call("fullness")), 1.0)
