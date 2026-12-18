extends GutTest
## The personality scenes (game/actors/player/encounters.gd, docs/ENCOUNTERS.md): which quirk
## gets which scene, and which need a tree. The scenes themselves are looked at in clips
## (game/scenes/test/encounter_clip.gd), not asserted here.

const EncountersScript := preload("res://actors/player/encounters.gd")


class FakePony:
	extends Node3D
	var quirk: StringName = &""


func _pony(q: StringName) -> Node3D:
	var p := FakePony.new()
	p.quirk = q
	autofree(p)
	return p


func test_each_quirk_has_its_scene() -> void:
	var want := {&"showoff": EncountersScript.Kind.RACE, &"escapee": EncountersScript.Kind.SEEK,
		&"glutton": EncountersScript.Kind.BUCK, &"skittish": EncountersScript.Kind.CREEP,
		&"sleepy": EncountersScript.Kind.TIPTOE, &"loner": EncountersScript.Kind.FLOWER,
		&"social": EncountersScript.Kind.NONE, &"night_owl": EncountersScript.Kind.NONE,
		&"sparkler": EncountersScript.Kind.NONE}
	for q: StringName in want:
		assert_eq(EncountersScript.kind_for(_pony(q)), int(want[q]), String(q))


func test_tree_scenes_need_the_valley() -> void:
	# No world (the old map): the glutton and the sleepyhead fall back to the trust ring; the
	# others play anywhere.
	var enc: Encounters = autofree(EncountersScript.new())
	assert_false(enc.handles(_pony(&"glutton")))
	assert_false(enc.handles(_pony(&"sleepy")))
	assert_true(enc.handles(_pony(&"skittish")))
	assert_true(enc.handles(_pony(&"loner")))
	assert_true(enc.handles(_pony(&"showoff")))
	assert_false(enc.handles(_pony(&"social")))
