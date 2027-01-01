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


## She has said her piece and her mouth is put away (PonyActing.drop); then a scene plays by her, and the others
## in it look for whoever is talking.
func test_a_mouth_put_away_is_not_asked_if_it_talks() -> void:
	var lives: Array[Node] = []
	for i in 2:
		var b := PonyVisuals.build(load("res://data/ponies/octavia.tres"))
		add_child_autofree(b)
		var l: Node = (load("res://actors/pony/pony_life.gd") as GDScript).call("attach", b, b, null)
		lives.append(l)
	var sk := lives[0].get_parent() as Skeleton3D
	(lives[1].get(&"mover") as Node3D).global_position = sk.global_basis.z.normalized() * 2.0
	var mouth := PonyActing.new()
	lives[1].set(&"_acting", mouth)
	mouth.free()
	var cin := Cinematic.shared(get_tree())
	cin.playing = true
	var who: Variant = lives[0].call("_whom", lives[0].get_parent())
	cin.playing = false
	assert_eq(who, lives[1].get(&"mover"), "she looks at the one before her all the same")
	assert_eq(get_errors().map(func(e: Variant) -> String: return str(e.code) + str(e.rationale)).filter(func(t: String) -> bool:
		return t.contains("freed")), [], "nothing that is gone is touched")
