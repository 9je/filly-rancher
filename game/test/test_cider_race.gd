extends GutTest
## THE CIDER RACE (world/cider_race.gd): the field's own measure, which way the machine looks, whose turn it is, and
## who turns the press.

const CiderRaceScript := preload("res://world/cider_race.gd")
const Calendar := preload("res://systems/story_calendar.gd")
const GameProps := preload("res://world/game_props.gd")
const GalaFolk := preload("res://world/gala_folk.gd")


class Valley extends Node3D:
	var sent: Array = []
	func _delivered_named_ids() -> Array:
		return sent


func _race(sent: Array = []) -> Node3D:
	var v := Valley.new()
	v.sent = sent
	add_child_autofree(v)
	var s: Node3D = CiderRaceScript.new()
	v.add_child(s)
	s.call("setup", v, null, func(_x: float, _z: float) -> float: return 0.0)
	return s


func test_the_field_measures_there_and_back() -> void:
	for p: Vector2 in [Vector2.ZERO, Vector2(-10, -3), Vector2(12.5, 7)]:
		var w: Vector2 = CiderRaceScript.flat_of(p)
		assert_almost_eq(CiderRaceScript.field_of(Vector3(w.x, 0, w.y)), p, Vector2(0.001, 0.001))


## Its nose in the field's measure is where the model's -z points in the world.
func test_its_nose_is_where_the_model_looks() -> void:
	var s := _race()
	for yaw: float in [0.0, 0.7, 2.0, -1.9]:
		s.set("_yaw", yaw)
		var n: Vector2 = s.call("nose")
		var w := -(Basis(Vector3.UP, yaw).z)
		assert_almost_eq(Vector3(-n.y, 0, n.x), w, Vector3.ONE * 0.001, "yaw %s" % yaw)


func test_it_turns_to_what_it_drives_at() -> void:
	var s := _race()
	s.set("_at", Vector2.ZERO)
	for to: Vector2 in [Vector2(8, 3), Vector2(-7, -6), Vector2(0, 8)]:
		s.set("_at", Vector2.ZERO)
		for i in 200:
			s.call("_drive", to, 0.0, 3.0, 0.05)
		assert_gt((s.call("nose") as Vector2).dot(to.normalized()), 0.999, "looks at %s" % to)


func test_trees_stand_apart_and_in_the_field() -> void:
	var all: Array = CiderRaceScript.MINE + CiderRaceScript.THEIRS
	for i in all.size():
		assert_true(absf(all[i].x) <= CiderRaceScript.HALF.x and absf(all[i].y) <= CiderRaceScript.HALF.y)
		for j in i:
			assert_gt(all[i].distance_to(all[j]), 3.4, "%s and %s" % [all[i], all[j]])


func test_who_turns_the_press() -> void:
	assert_eq(_race().call("partner"), &"applejack")
	assert_eq(_race(["applejack"]).call("partner"), &"applebloom")
	assert_eq(_race(["applejack", "applebloom"]).call("partner"), &"", "nopony you sent")


func test_it_has_a_morning_of_its_own() -> void:
	var c := Calendar.of(&"cider_race")
	assert_eq(int(c.day), CiderRaceScript.FIRST_DAY)
	assert_lt((String(c.card)).length(), 40)


func test_the_brothers_and_the_press_are_there() -> void:
	for id: StringName in [&"cr_press", &"cr_vest", &"cr_boater", &"cr_mustache", &"imp_squeezy", &"sw_fence"]:
		assert_true(ResourceLoader.exists("res://assets/models/games/%s.glb" % id), id)
	var p := GameProps.make(&"cr_press")
	assert_not_null(p.find_child("Screw", true, false))
	p.free()
	assert_true(GalaFolk.LOOKS.has("flim") and GalaFolk.LOOKS.has("flam"))
