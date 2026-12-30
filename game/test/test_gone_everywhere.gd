extends GutTest
## WHOEVER IS GONE IS GONE EVERYWHERE (ranch.gd _gone_named_ids, encounters/stage_actor.gd gone): sent, taken by the Collectors
## and not brought out, or lost on the big night. The Collectors' own stood in the crowds next day, and those lost that
## night stood in the grass.

const Night := preload("res://world/night_heist.gd")
const Calendar := preload("res://systems/story_calendar.gd")
const Hurricane := preload("res://world/hurricane.gd")
const AppleMov := preload("res://encounters/visits/applejack_applemov.gd")
const Happenings := preload("res://world/happenings.gd")
const SpawnerScript := preload("res://world/spawner.gd")


class Tale extends RefCounted:
	var vars := {}
	func get_var(id: String, d: Variant = null) -> Variant: return vars.get(id, d)
	func has_flag(_id: String) -> bool: return true


class State extends RefCounted:
	var story := Tale.new()


class Valley extends Node3D:
	var _game_state := State.new()
	var gone: Array = []
	var owned: Array = []
	func _gone_named_ids() -> Array: return gone
	func _delivered_named_ids() -> Array: return []
	func _owned_named_ids() -> Array: return owned


class Body extends CharacterBody3D:
	var data: PonyData
	func get_data() -> PonyData: return data


func test_the_ranch_counts_the_taken_and_the_lost() -> void:
	var ranch: Object = (load("res://world/ranch.gd") as GDScript).new()
	var gs: Object = (load("res://systems/game_state.gd") as GDScript).new()
	ranch.set("_game_state", gs)
	var story: Object = gs.get("story")
	story.call("set_var", "delivered_ids", ["trixie"])
	story.call("set_var", "taken_ids", ["lyra", "bonbon"])
	story.call("set_var", "heist_out", ["lyra"])
	story.call("set_var", "heist_gone", ["minuette"])
	assert_eq(ranch.call("_gone_named_ids"), ["trixie", "bonbon", "minuette"])
	assert_eq(ranch.call("_not_in_the_wild"), ["trixie", "bonbon", "minuette", "lyra"])
	ranch.call("free")
	if gs is Node:
		gs.call("free")


func test_nopony_gone_flies_or_looks_in_at_a_gate() -> void:
	var v := Valley.new()
	add_child_autofree(v)
	assert_eq(AppleMov.asks(v), &"carrottop")
	v.gone = ["carrottop", "lyra", "cloudchaser", "rainbowdash"]
	assert_eq(AppleMov.asks(v), &"bonbon")
	var h := Hurricane.new()
	v.add_child(h)
	h.set("ranch", v)
	var c: Dictionary = h.call("cast")
	for id: String in v.gone:
		assert_false((c.lead + c.back + c.wings).has(StringName(id)), id)


## "A grey pegasus with a mail bag crash-lands by your mailbox", two days after Derpy was sent.
func test_nothing_happens_by_somepony_who_is_gone() -> void:
	var v := Valley.new()
	add_child_autofree(v)
	var h := Happenings.new()
	autofree(h)
	h.set("ranch", v)
	assert_true(h.call("_introduced", &"derpyhooves"))
	v.gone = ["derpyhooves"]
	assert_false(h.call("_introduced", &"derpyhooves"))


## Rainbow Dash, lost on the big night, stood by her balloon the next day. With none of the three left nopony flies it.
func test_whoever_was_lost_does_not_fly_you_to_las_pegasus() -> void:
	var v := Valley.new()
	add_child_autofree(v)
	var s: Node3D = (load("res://world/vegas_story.gd") as GDScript).new()
	autofree(s)
	s.set("ranch", v)
	assert_eq(s.call("guide_id"), &"rainbowdash")
	v.gone = ["rainbowdash"]
	assert_eq(s.call("guide_id"), &"applejack")
	v.gone = ["rainbowdash", "applejack", "fluttershy"]
	assert_eq(s.call("guide_id"), &"")


func test_the_card_does_not_name_her() -> void:
	var here := func(_id: StringName) -> bool: return false
	var gone := func(_id: StringName) -> bool: return true
	for s in Calendar.ORDER:
		assert_eq(Calendar.card(s.id, here), String(s.card))
		var words := Calendar.card(s.id, gone)
		assert_lt(words.length(), 33)
		if s.has("her"):
			assert_ne(words, String(s.card))
			assert_true(ResourceLoader.exists("res://data/ponies/%s.tres" % s.her))
	assert_eq(Calendar.card(&"rainbow_run", gone), "A cloud, behind your house")


## Flitter was in the pens of Sunny Acres and on her stage in Las Pegasus the same night.
func test_nopony_is_in_there_who_is_somewhere_else() -> void:
	var up: Array = Night.who([], [])
	for id: StringName in [&"flitter", &"lightningdust", &"braeburn", &"marblepie"]:
		assert_false(up.has(id), id)
	assert_eq(Night.who([], [], ["flitter"])[0], &"flitter", "but if they took her")


func test_whoever_is_gone_does_not_stand_in_the_grass() -> void:
	var s: Node3D = SpawnerScript.new()
	autofree(s)
	var got: Array[CharacterBody3D] = []
	for id: String in ["lyra", "bonbon"]:
		var b := Body.new()
		b.data = load("res://data/ponies/%s.tres" % id)
		add_child_autofree(b)
		got.append(b)
	s.set("_spawned", got.duplicate())
	s.set("gone_ids", func() -> Array: return ["lyra"])
	assert_eq(s.call("strike_gone"), 1)
	assert_true(got[0].is_queued_for_deletion())
	assert_eq(s.call("get_spawned"), [got[1]])
