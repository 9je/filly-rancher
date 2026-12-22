extends GutTest
## A bark with a take is spoken; one without is only a bubble (ui/bark.gd).
const Bark := preload("res://ui/bark.gd")


class Mare extends Node3D:
	var acting: PonyActing = null
	var heard := 0
	func get_data() -> Resource:
		var d := PonyData.new()
		d.id = &"pinkiepie"
		return d
	func talk(env: PackedFloat32Array) -> void:
		heard = env.size()


func test_the_words_name_the_take() -> void:
	assert_eq(Bark.take_for(&"trixie", "Ta-da! Another!"), "res://assets/audio/voice/proof/trixie/say_ta_da_another.wav")
	assert_eq(Bark.take_for(&"rarity", "The WORST. POSSIBLE. THING!"),
		"res://assets/audio/voice/proof/rarity/say_the_worst_possible_thing.wav")


func test_she_says_what_she_has_a_take_for() -> void:
	var her: Mare = add_child_autofree(Mare.new())
	Bark.pop(her, "Nopony recorded this.")
	assert_null(her.get_node_or_null(^"BarkVoice"))
	Bark.pop(her, "Peek-a-boo! Tag me!")
	assert_not_null(her.get_node_or_null(^"BarkVoice"))
	assert_gt(her.heard, 20, "her mouth has the line")
