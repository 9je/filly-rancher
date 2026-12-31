extends GutTest
## The valley's dread stays in the valley: Cloudsdale and Appleloosa keep their colors on the last day too (world_tone.gd).

class Rig:
	extends Node
	var far := 0.0
	var last := {}

	func far_off() -> float:
		return far

	func set_tone(g: Dictionary) -> void:
		last = g


func test_the_dread_does_not_travel() -> void:
	var tone := WorldTone.new()
	add_child_autofree(tone)
	var rig := Rig.new()
	add_child_autofree(rig)
	tone.sky_rig = rig
	tone.snap(1.0)
	assert_almost_eq(float(rig.last.saturation), 0.7, 0.001, "at home it is what it was")
	rig.far = 1.0
	tone.snap(1.0)
	assert_eq(rig.last, WorldTone.grade(0.0), "out there, none of it")
	rig.far = 0.0
	tone.snap(1.0)
	assert_almost_eq(float(rig.last.saturation), 0.7, 0.001, "and home again")


func test_the_sky_says_how_far() -> void:
	var rig: Script = load("res://world/sky_rig.gd")
	assert_true(rig.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == "far_off"))
