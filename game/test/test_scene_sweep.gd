extends GutTest
## What a scene's clean-up may free (CanonScenes.sweep). It once freed five of the ranch's own stories after
## the Mayor's welcome, and the ranch went on calling them: the shipped game died (owner, 2026-12-24).

const Scenes := preload("res://actors/player/canon_scenes.gd")

const WORLD := """extends Node3D
var one: Node3D = null
var list: Array[Node3D] = []
var table := {}
var gone: Node3D = null
"""


func _world() -> Node3D:
	var s := GDScript.new()
	s.source_code = WORLD
	s.reload()
	var w: Node3D = s.new()
	add_child_autofree(w)
	return w


func _put(w: Node3D) -> Node3D:
	var n := Node3D.new()
	w.add_child(n)
	return n


func test_what_the_world_holds_stays_and_loose_props_go() -> void:
	var w := _world()
	var old := _put(w)
	var before := Scenes.snapshot(w)
	var one := _put(w)
	w.set("one", one)
	var in_list := _put(w)
	(w.get("list") as Array).append(in_list)
	var in_table := _put(w)
	(w.get("table") as Dictionary)["x"] = in_table
	var tagged := _put(w)
	tagged.set_meta(Scenes.STAYS, true)
	var dead := _put(w)
	w.set("gone", dead)
	dead.free()  # a variable whose node is already gone must not trip it
	var prop := _put(w)
	var sound := AudioStreamPlayer.new()
	w.add_child(sound)
	assert_eq(Scenes.sweep(w, before), 2)
	await wait_process_frames(2)
	for n: Variant in [old, one, in_list, in_table, tagged]:
		assert_true(is_instance_valid(n))
	assert_false(is_instance_valid(prop))
	assert_false(is_instance_valid(sound))


## The real ranch, its stories built in the middle of a scene, as on a new game.
func test_the_ranchs_stories_outlive_the_welcome() -> void:
	var r: Node = (load("res://world/ranch.tscn") as PackedScene).instantiate()
	add_child_autofree(r)
	await wait_physics_frames(4)
	(r.get("_kept_stories") as Array).clear()
	var before := Scenes.snapshot(r)
	var stories: Array = r.call("kept_stories")
	assert_eq(stories.size(), 5)
	Scenes.sweep(r, before)
	await wait_process_frames(2)
	for k: Variant in stories:
		assert_true(is_instance_valid(k))
	# And if one is ever lost, the ranch builds them again rather than call it.
	(stories[2] as Node).free()
	var again: Array = r.call("kept_stories")
	assert_eq(again.size(), 5)
	for k: Variant in again:
		assert_true(is_instance_valid(k))
	assert_false(bool(r.call("mid_story")))
