extends GutTest
## TUMBLE RUNS, SHE DOES NOT FLASH (owner: "a teleporting mess"; systems/watch/rule_tumble.gd): her jumps go no faster than she
## runs and never come down on you, and what else takes E comes before her, news or none.

const FollowScript := preload("res://actors/npc/companion_follow.gd")
const NpcScript := preload("res://actors/npc/npc.gd")
const PeopleScript := preload("res://world/people.gd")
const TalkScript := preload("res://systems/talk_library.gd")


func test_a_jump_never_lands_on_him() -> void:
	var clear := func(_p: Vector3) -> bool: return true
	for far: float in [1.0, 4.0, 8.0, 13.0]:
		var f := FollowScript.new()
		var at := Vector3(far, 0, 0)
		f.land(at)
		var to := f.leap_to(Vector3.ZERO, at, clear)
		if to != Vector3.INF:
			assert_gte(to.distance_to(at), FollowScript.LAND_OFF - 0.01, "from %.0f m" % far)


func test_a_long_jump_takes_longer() -> void:
	var n: CharacterBody3D = NpcScript.new()
	add_child_autofree(n)
	n.set_physics_process(false)
	n.call("_start_leap", n.global_position + Vector3(12, 0, 0))
	var was := n.global_position
	var most := 0.0
	var ticks := 0
	while bool(n.call("_leaping", 1.0 / 60.0)) and ticks < 300:
		most = maxf(most, Vector2(n.global_position.x - was.x, n.global_position.z - was.z).length() * 60.0)
		was = n.global_position
		ticks += 1
	assert_gt(ticks, 30)
	assert_lt(most, FollowScript.TOP, "no faster than she runs")


func test_a_hop_that_ends_by_him_is_an_easy_one() -> void:
	var him := Node3D.new()
	add_child_autofree(him)
	him.position = Vector3(6, 0, 0)
	var n: CharacterBody3D = NpcScript.new()
	add_child_autofree(n)
	n.set_physics_process(false)
	n.set_mode_follow(him)
	n.call("_start_leap", Vector3(3.4, 0, 0))
	var was := n.global_position
	var most := 0.0
	for i in 200:
		if not bool(n.call("_leaping", 1.0 / 60.0)):
			break
		most = maxf(most, Vector2(n.global_position.x - was.x, n.global_position.z - was.z).length() * 60.0)
		was = n.global_position
	assert_between(most, 3.0, 5.6)


func test_she_gives_way_at_e_with_news_too() -> void:
	var world := Node3D.new()
	add_child_autofree(world)
	var player := CharacterBody3D.new()
	world.add_child(player)
	var people: People = PeopleScript.new()
	people.player = player
	people.context_provider = func() -> Dictionary:
		return {"chapter": 0, "path": "", "flags": {"invited": true, "tumble_joined": true}, "counts": {}, "name": "Juniper", "tumble": "Tumble"}
	people.presence = func(id: StringName) -> bool: return id == &"tumble"
	world.add_child(people)
	people.populate()
	var t: Npc = people.npc(&"tumble")
	assert_not_null(t)
	t.global_position = Vector3(1.5, 0, 0)
	assert_true(people.has_news(&"tumble"), "she has something to tell")
	for mode in 2:
		if mode == 1:
			t.set_mode_stand(t.global_position)
		var got := people.candidates(Vector3.ZERO)
		if not got.is_empty():
			assert_true(bool(got[0].get("companion", false)), "and steps aside for whatever else is in reach")
	assert_gt(people.candidates(Vector3.ZERO).size(), 0)


## Under the pause menu nothing of hers goes on: a timer made without `false` runs there.
func test_her_timers_stop_with_the_game() -> void:
	for path: String in ["res://char_games/tumble_helper.gd", "res://world/people.gd"]:
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.contains("create_timer("):
				assert_true(line.contains(", false)"), "%s: %s" % [path, line.strip_edges()])
