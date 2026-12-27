extends GutTest
## The canon ponies' scenes in the game (encounters/canon_spots.gd, actors/player/canon_scenes.gd):
## every staged scene has a pony, a spot and a trigger, and the trigger keeps its rules.

const CanonSpots := preload("res://encounters/canon_spots.gd")
const CanonScenesScript := preload("res://actors/player/canon_scenes.gd")
const HuntScript := preload("res://actors/player/hunt.gd")


func test_every_scene_file_has_a_spot() -> void:
	var scenes := {}
	for id: StringName in CanonSpots.ids():
		scenes[String(CanonSpots.entry(id)["scene"])] = id
	for f in DirAccess.get_files_at("res://encounters/scenes"):
		if not f.ends_with(".gd") or f.begins_with("_") or f in ["derpy_opening.gd", "mayor_intro.gd"]:
			continue
		assert_true(scenes.has(f.get_basename()), "%s has no canon spot" % f)


func test_every_spot_names_a_pony_and_a_scene_that_load() -> void:
	for id: StringName in CanonSpots.ids():
		assert_not_null(load("res://data/ponies/%s.tres" % String(id)), "%s has no pony data" % id)
		var e := CanonSpots.entry(id)
		var script := load("res://encounters/scenes/%s.gd" % String(e["scene"])) as GDScript
		assert_not_null(script, "%s's scene loads" % id)
		assert_true(_has_run(script), "%s's scene has run()" % id)
		var yd := CanonSpots.you_dir(id)
		assert_almost_eq(yd.length(), 1.0, 0.001, "%s faces a real way" % id)


func _has_run(script: GDScript) -> bool:
	for m: Dictionary in script.get_script_method_list():
		if m["name"] == "run":
			return true
	return false


func test_one_spot_each_and_far_apart() -> void:
	var ids := CanonSpots.ids()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: Vector2 = CanonSpots.entry(ids[i])["spot"]
			var b: Vector2 = CanonSpots.entry(ids[j])["spot"]
			assert_gt(a.distance_to(b), CanonSpots.TRIGGER_RADIUS * 2.0,
				"%s and %s are too close to trigger apart" % [ids[i], ids[j]])


func test_flags_are_per_pony() -> void:
	assert_eq(CanonSpots.flag(&"fluttershy"), "cine_fluttershy")
	assert_eq(CanonSpots.flag(CanonSpots.DERPY), "cine_derpyhooves")


func test_the_hunt_hands_canon_ponies_to_their_scenes() -> void:
	var hunt: Node = HuntScript.new()
	add_child_autofree(hunt)
	assert_not_null(hunt.get("canon"), "the hunt has the canon scenes")
	var pony := Node3D.new()
	autofree(pony)
	assert_false(hunt.get("canon").handles(pony), "a plain pony is the trust rules'")
	pony.set_meta(&"canon_id", &"fluttershy")
	assert_true(hunt.get("canon").handles(pony), "a pinned canon pony is her scene's")


func test_a_busy_scene_never_triggers_twice() -> void:
	var c: Node = CanonScenesScript.new()
	add_child_autofree(c)
	c.set("busy", true)
	var pony := Node3D.new()
	autofree(pony)
	pony.set_meta(&"canon_id", &"fluttershy")
	c.call("tick", pony, 1.0)
	assert_true(bool(c.get("busy")))


class BusyRanch:
	extends Node3D
	var story := true
	func mid_story() -> bool:
		return story


class HerScenes:
	extends "res://actors/player/canon_scenes.gd"
	var at: Node
	func _ranch() -> Node:
		return at


## "E Applejack" stood over her in the middle of the parade, and pressed it did nothing (2026-12-27).
func test_while_a_story_is_on_she_is_held_and_not_after() -> void:
	var ranch := BusyRanch.new()
	add_child_autofree(ranch)
	var c := HerScenes.new()
	c.at = ranch
	add_child_autofree(c)
	var pony := Node3D.new()
	autofree(pony)
	pony.set_meta(&"canon_id", &"applejack")
	assert_true(c.held(pony))
	ranch.story = false
	assert_false(c.held(pony))
