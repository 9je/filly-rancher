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


class DashPony:
	extends Node3D
	var quirk: StringName = &"escapee"
	var dashed_to := Vector3.INF

	func dash_to(at: Vector3, _speed: float) -> void:
		dashed_to = at


func _at(where: Vector3, pinned := false) -> DashPony:
	var p := DashPony.new()
	add_child_autofree(p)
	p.global_position = where
	if pinned:
		p.set_meta(&"pinned", true)
	return p


## G2 (owner playtest 2026-12-20): two ponies in one spot ran their games on top of each
## other. One game at a time within GAME_SPACING: the second waits, and steps out of the way.
func test_no_two_games_start_on_top_of_each_other() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var a := _at(Vector3.ZERO)
	var b := _at(Vector3(3.0, 0.0, 0.0))
	var far := _at(Vector3(EncountersScript.GAME_SPACING + 4.0, 0.0, 0.0))
	enc.tick(a, 5.0, 0.1)
	assert_true(enc.active(a), "the first pony's game starts")
	enc.tick(b, 5.0, 0.1)
	assert_false(enc.active(b), "the one beside her waits her turn")
	assert_ne(b.dashed_to, Vector3.INF, "and steps out of the way")
	var off := Vector2(b.dashed_to.x - a.global_position.x, b.dashed_to.z - a.global_position.z).length()
	assert_almost_eq(off, EncountersScript.GAME_SPACING, 0.01, "to a game's spacing off")
	enc.tick(far, 5.0, 0.1)
	assert_true(enc.active(far), "a pony a game's spacing away starts hers")
	enc.call("_release", a)
	enc.tick(b, 5.0, 0.1)
	assert_true(enc.active(b), "with the first game over, the waiting pony starts hers")


func test_a_pinned_pony_waits_but_never_moves() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var a := _at(Vector3.ZERO)
	var pinned := _at(Vector3(2.0, 0.0, 0.0), true)
	enc.tick(a, 5.0, 0.1)
	enc.tick(pinned, 5.0, 0.1)
	assert_false(enc.active(pinned))
	assert_eq(pinned.dashed_to, Vector3.INF, "her spot is her scene's")


class WavingGame:
	extends Node3D
	var pony: Node3D
	var begun := false

	var done := false

	func waiting() -> bool:
		return not begun


## Filmed 2026-12-22: Derpy stood silent beside you because Milky Way, 15 m off, had a game made
## whose show had not begun. The pony you stand by goes before one who is only waving.
func test_the_pony_beside_you_goes_before_one_who_only_waves() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var you := Node3D.new()
	add_child_autofree(you)
	enc.set("player", you)
	var waving := _at(Vector3(14.0, 0.0, 0.0))
	var here := _at(Vector3(3.0, 0.0, 0.0))
	var g := WavingGame.new()
	g.pony = waving
	add_child(g)
	(enc.get("_games") as Dictionary)[waving.get_instance_id()] = g
	g.begun = true
	assert_true(enc.wait_turn(here), "a game under way is not cut off")
	assert_true(enc.under_way(waving))
	g.begun = false
	assert_false(enc.under_way(waving), "waving is not playing: a full line still stops her")
	assert_false(enc.wait_turn(here), "one who only waves is no reason to wait")
	assert_false(enc.active(waving))


## Filmed 2026-12-22 (days_film.gd): two ponies' games ran on the same grass. The second holds hers
## until the first is over, or until you stand with her, well away from the other.
func test_a_second_game_waits_for_the_first() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var you := Node3D.new()
	add_child_autofree(you)
	enc.set("player", you)
	var playing := _at(Vector3(9.0, 0.0, 0.0))
	var next := _at(Vector3(-4.0, 0.0, 0.0))
	var g := WavingGame.new()
	g.pony = playing
	g.begun = true
	add_child(g)
	(enc.get("_games") as Dictionary)[playing.get_instance_id()] = g
	assert_true(enc.hold_for_other(next, 4.0, 5.0), "still beside the first: hers goes on")
	playing.global_position = Vector3(20.0, 0.0, 0.0)
	assert_true(enc.hold_for_other(next, 4.0, 0.5), "a moment is not a choice")
	assert_false(enc.hold_for_other(next, 4.0, 2.0), "you stood with her: her turn")
	assert_false(enc.active(playing), "and the first is put away")


## Filmed 2026-12-22: with one game on, a second pony waving and a third nearer than her, the second
## one's game was torn down and made again every frame.
func test_a_waving_pony_is_not_put_away_for_one_who_must_wait_anyway() -> void:
	var enc: Encounters = EncountersScript.new()
	add_child_autofree(enc)
	var you := Node3D.new()
	add_child_autofree(you)
	enc.set("player", you)
	var on := _at(Vector3(-8.0, 0.0, 0.0))
	var waving := _at(Vector3(12.0, 0.0, 0.0))
	var third := _at(Vector3(4.0, 0.0, 0.0))
	for p in [on, waving]:
		var g := WavingGame.new()
		g.pony = p
		g.begun = p == on
		add_child_autofree(g)
		(enc.get("_games") as Dictionary)[p.get_instance_id()] = g
	assert_true(enc.wait_turn(third))
	assert_true(enc.active(waving), "left alone")
