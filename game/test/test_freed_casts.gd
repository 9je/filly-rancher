extends GutTest
## Playtest 2026-12-07, THE RELEASE CRASHES: the guide cast Tumble's sighting (a wild pony) with
## `as Node3D` before checking she was still alive. When she had wandered off and freed herself,
## a debug build logged "Trying to cast a freed object" every frame and a release build read
## freed memory and died, silently, on Windows and Linux. Casts now go through Alive.or_null().
const RanchScript := preload("res://world/ranch.gd")


class FakeHappenings extends Node:
	var sighting: Variant = null


func test_alive_or_null_hands_back_only_the_living() -> void:
	var n := Node3D.new()
	assert_eq(Alive.or_null(n), n)
	n.free()
	assert_null(Alive.or_null(n), "a freed object comes back null")
	assert_null(Alive.or_null(n) as Node3D, "and so casting it is safe")
	assert_null(Alive.or_null(null))


## A debug build cannot show the crash (it turns the bad cast into a logged error and a null), so
## the guide is exercised for the null it must return; the release crash itself was caught with a
## symbolized release build (DECISIONS.md 2026-12-08).
func test_the_guide_lets_go_of_a_sighting_who_has_been_freed() -> void:
	var ranch: Node = RanchScript.new()
	var hap := FakeHappenings.new()
	var pony := Node3D.new()
	hap.sighting = pony
	ranch.set("happenings", hap)
	pony.free()
	assert_null(ranch.call("_guide_sighting"))
	hap.free()
	ranch.free()
