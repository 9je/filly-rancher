extends GutTest
## SOMEPONY COMES OVER (world/coming_over.gd): only when there has been no game for a while and you are on your way, the nearest
## first, each once a day, ahead of you and never on top of you; and no game is begun by it.

const Over := preload("res://world/coming_over.gd")


class Her extends CharacterBody3D:
	var data := PonyData.new()
	var to := Vector3.INF
	var hops := 0
	func get_data() -> PonyData: return data
	func dash_to(p: Vector3, _s: float) -> void: to = p
	func is_dashing() -> bool: return to != Vector3.INF
	func play_action(_a: StringName) -> void: hops += 1


class Enc extends Node:
	var on: Array = []
	var away: Array = []
	func has_char_game(_p: Node3D) -> bool: return true
	func under_way(p: Node3D) -> bool: return on.has(p)
	func _fenced_off(_p: Node3D) -> bool: return false
	func put_away_waving(p: Node3D) -> void: away.append(p)


class FakeHunt extends Node:
	var encounters := Enc.new()
	var all: Array = []
	func winnable() -> Array: return all


class FakeSpawner extends Node:
	var room := true
	func ground_for(_p: Node3D, at: Vector3, _w: float) -> Vector3: return at if room else Vector3.INF
	func footing_near(at: Vector3, _w: float) -> Vector3: return at if room else Vector3.INF


class Beam extends Node:
	var room := true
	func has_follow_room() -> bool: return room


class Again extends Node:
	var her: Node3D
	func waiting() -> Node3D: return her


class FakeRanch extends Node3D:
	var hunt := FakeHunt.new()
	var spawner := FakeSpawner.new()
	var game := false
	var free := true
	func at_a_game() -> bool: return game
	func mid_story() -> bool: return false
	func scene_free() -> bool: return free
	func room_for_a_game() -> bool: return free
	func blocking_menu() -> String: return ""
	var more := Again.new()
	func rematch() -> Node: return more
	func _exit_tree() -> void: more.free()


class You extends CharacterBody3D:
	var beam := Beam.new()
	func _init() -> void: add_child(beam)
	func get_magic_beam() -> Node: return beam


var ranch: FakeRanch
var over: Node


func before_each() -> void:
	ranch = add_child_autofree(FakeRanch.new())
	ranch.add_child(ranch.hunt)
	ranch.hunt.add_child(ranch.hunt.encounters)
	ranch.add_child(ranch.spawner)
	var you := You.new()
	ranch.add_child(you)
	over = Over.new()
	ranch.add_child(over)
	over.call("setup", ranch, you)
	over.call("tick", 0, 1)
	over.set_physics_process(false)


func _her(id: String, at: Vector3) -> Her:
	var h := Her.new()
	h.data.id = StringName(id)
	ranch.add_child(h)
	h.global_position = at
	ranch.hunt.all.append(h)
	return h


func test_the_nearest_first_and_each_once_a_day() -> void:
	var far := _her("lyra", Vector3(40, 0, 0))
	var near := _her("carrottop", Vector3(20, 0, 0))
	_her("caramel", Vector3(5, 0, 0))
	_her("bonbon", Vector3(120, 0, 0))
	assert_eq(over.call("wanted"), [near, far], "not her you are beside, nor from across the valley")
	over.call("begin", near, Vector3(0, 0, -24))
	assert_eq(near.to, Vector3(0, 0, -24))
	assert_true(near.has_meta(&"coming_over"), "her things wait till she is there")
	assert_eq(over.call("wanted"), [far])
	over.call("tick", 0, 2)
	assert_eq((over.call("wanted") as Array).size(), 2, "tomorrow she may again")


func test_when_she_is_there_her_game_may_be_set_out() -> void:
	var h := _her("lyra", Vector3(20, 0, 0))
	over.call("begin", h, Vector3(0, 0, -24))
	over.call("_physics_process", 1.0)
	assert_true(h.has_meta(&"coming_over"))
	h.to = Vector3.INF
	over.call("_physics_process", 0.1)
	assert_false(h.has_meta(&"coming_over"))
	assert_eq(h.hops, 1)
	assert_true(over.call("on_now"), "nothing else crosses the road just now")
	over.set("since", 20.0)
	assert_false(over.call("on_now"))
	assert_null(over.get("her"))


func test_one_who_is_gone_is_let_go() -> void:
	var h := _her("lyra", Vector3(20, 0, 0))
	over.call("begin", h, Vector3(0, 0, -24))
	ranch.hunt.all.clear()
	h.free()
	over.call("_physics_process", 0.1)
	assert_null(over.get("her"))


func test_a_game_starts_the_wait_again() -> void:
	over.set("quiet", 70.0)
	ranch.game = true
	over.call("_physics_process", 0.1)
	assert_eq(over.get("quiet"), 0.0)


func test_a_game_under_way_is_nopony_to_call() -> void:
	var h := _her("lyra", Vector3(20, 0, 0))
	ranch.hunt.encounters.on.append(h)
	assert_eq(over.call("wanted"), [])


func test_she_is_there_before_you_are_past() -> void:
	(over.get("player") as CharacterBody3D).velocity = Vector3(0, 0, -7)
	var h := _her("lyra", Vector3(6, 0, -44))
	assert_eq(over.call("ground_for", h), Vector3(0, 0, -24))
	h.global_position = Vector3(40, 0, -30)
	assert_eq(over.call("ground_for", h), Vector3(0, 0, -36), "farther on, so that she makes it")
	h.global_position = Vector3(40, 0, 40)
	assert_eq(over.call("ground_for", h), Vector3.INF, "nopony runs after you")


func test_one_who_missed_you_may_come_once_more() -> void:
	var h := _her("lyra", Vector3(20, 0, 0))
	for i in 2:
		over.call("begin", h, Vector3(0, 0, -24))
		h.global_position = Vector3(60, 0, 0)
		h.to = Vector3.INF
		over.call("_physics_process", 0.1)
		assert_eq((over.get("had") as Array).has(&"lyra"), i == 1)


func test_she_turns_when_you_do() -> void:
	var you := over.get("player") as CharacterBody3D
	you.velocity = Vector3(0, 0, -7)
	var h := _her("lyra", Vector3(6, 0, -44))
	over.call("begin", h, Vector3(0, 0, -24))
	over.call("_physics_process", 1.1)
	assert_eq(h.to, Vector3(0, 0, -24), "you are still coming")
	you.velocity = Vector3(0, 0, 7)
	you.global_position = Vector3(0, 0, 0)
	h.global_position = Vector3(4, 0, 6)
	over.call("_physics_process", 1.1)
	assert_eq(h.to, Vector3(0, 0, 24), "you have turned round, and so has she")


func test_nopony_comes_to_a_full_line() -> void:
	over.get("player").get_magic_beam().set("room", false)
	over.set("quiet", 200.0)
	over.call("_physics_process", 1.1)
	assert_eq(over.get("why"), "a full line")
	assert_null(over.get("her"))


## (The fakes had the beam on the ranch, where there is none, and the rule was never kept: 2026-12-27.)
func test_what_it_asks_is_there() -> void:
	var theirs := {"res://world/ranch.gd": ["at_a_game", "mid_story", "scene_free", "room_for_a_game", "blocking_menu"],
		"res://actors/player/player.gd": ["get_magic_beam"], "res://actors/player/magic_beam.gd": ["has_follow_room"],
		"res://world/spawner.gd": ["ground_for"], "res://actors/pony/pony.gd": ["dash_to", "is_dashing", "play_action", "get_data"],
		"res://actors/player/encounters.gd": ["has_char_game", "under_way", "_fenced_off", "put_away_waving"],
		"res://actors/player/hunt.gd": ["winnable"]}
	for path: String in theirs:
		var has := (load(path) as Script).get_script_method_list().map(func(m: Dictionary) -> String: return m.name)
		for f: String in theirs[path]:
			assert_true(has.has(f), "%s has %s" % [path, f])


func test_the_first_of_a_day_comes_sooner() -> void:
	var h := _her("lyra", Vector3(0, 0, -44))
	var you := over.get("player") as CharacterBody3D
	you.velocity = Vector3(0, 0, -7)
	over.set("quiet", 40.0)
	over.set("_ask", 0.0)
	over.set("_day_t", 200.0)
	over.call("_physics_process", 0.1)
	assert_eq(over.get("why"), "", "forty seconds in the middle of a day is not long")
	over.set("_day_t", 60.0)
	over.set("_ask", 0.0)
	over.call("_physics_process", 0.1)
	assert_eq(over.get("why"), "standing", "in the morning it is: she was asked for")
	assert_null(over.get("her"))
	assert_eq(h.to, Vector3.INF)


func test_two_come_by_night_and_no_more() -> void:
	(over.get("player") as CharacterBody3D).velocity = Vector3(0, 0, -7)
	over.call("tick", 3, 1)
	for i in 3:
		over.set("quiet", 200.0)
		over.set("since", 200.0)
		over.set("_ask", 0.0)
		over.call("_physics_process", 0.1)
		assert_eq(over.get("why"), "night" if i == 2 else "standing")
		over.call("begin", _her("p%d" % i, Vector3(200, 0, 0)), Vector3(0, 0, -24))
		over.set("her", null)
	over.call("tick", 0, 2)
	assert_eq(over.get("_tonight"), 0)


## Day 11 on one save, 2026-12-30: whoever was left stood 64 to 141 m off, and nopony came.
func test_with_nopony_round_here_one_from_afar_comes_out_of_your_sight() -> void:
	var you := over.get("player") as CharacterBody3D
	you.velocity = Vector3(0, 0, -5)
	var ahead := _her("lyra", Vector3(0, 0, -100))
	var behind := _her("bonbon", Vector3(20, 0, 110))
	assert_eq(over.call("wanted"), [])
	assert_eq(over.call("wanted", true), [behind], "not her you may be looking at")
	var set_out: Array = over.call("from_afar", behind)
	assert_eq(set_out.size(), 2)
	assert_lt(set_out[1].z, -20.0, "to where you are going")
	assert_between(Vector2(set_out[0].x, set_out[0].z).length(), 26.0, 45.0)
	assert_true(over.call("_seen", set_out[1]))
	assert_false(over.call("_seen", set_out[0]), "and from where you are not looking")
	assert_eq(ahead.global_position, Vector3(0, 0, -100), "she stays where she is")


func test_one_of_yours_who_is_out_for_another_go_comes_too() -> void:
	var h := _her("lyra", Vector3(30, 0, 0))
	h.set_meta(&"plays_again", true)
	assert_eq(over.call("wanted"), [], "she has had hers")
	ranch.hunt.all.clear()
	ranch.more.her = h
	assert_eq(over.call("wanted"), [h])
