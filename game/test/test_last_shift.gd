extends GutTest
## THE LAST SHIFT (world/last_shift.gd): can each thing be got under its press, and is each its own puzzle?

const Shift := preload("res://world/last_shift.gd")
const Works := preload("res://world/rainbow_factory.gd")
const Night := preload("res://world/last_night.gd")


## The share of a round in which setting it down works, for press `i` at its own hurry.
func _share(thing: StringName, i: int) -> float:
	var whole := Works.BEAT * 5.0
	var good := 0
	for k in 300:
		var now := whole * 3.0 + whole * k / 300.0
		var bite := ceilf((now - i * Works.BEAT) / whole + 0.0001) * whole + i * Works.BEAT
		var off := Shift.gone_by(thing, Works.belt_at(bite) - Works.belt_at(now), (bite - now) / Shift.HURRY[i]) - Shift.MARK
		good += int(Shift.caught(off, thing))
	return good / 300.0


func test_each_can_be_done_and_not_by_luck() -> void:
	for i in Shift.CREW.size():
		for t: StringName in [Shift.CREW[i].thing, &"jar"]:
			var s := _share(t, i)
			assert_between(s, 0.12, 0.5, "%s: %.2f of the time" % [t, s])


func test_the_cabinet_is_not_seen_when_it_changes_its_mind() -> void:
	for k in 200:
		var a := k * 0.02
		if absf(Shift.gone_by(&"cabinet", a + 0.02, 0.0) - Shift.gone_by(&"cabinet", a, 0.0)) > 0.5:
			assert_true(Shift.hidden(&"cabinet", a) and Shift.hidden(&"cabinet", a + 0.02))


func test_it_gives_you_a_start_and_then_comes() -> void:
	assert_eq(Night.maw_at(Night.HEAD_START), Night.SWALLOW_FROM)
	# From the belt's end to the door is some 67 m: at your ordinary pace, just.
	assert_gt(Night.maw_at(67.0 / 5.2), Night.DOOR_Z)
