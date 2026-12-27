extends GutTest
## THE DOLL'S CAST GOES HOME (world/want_it.gd), however the story came to be over: left standing, they are missing from every
## later story that wants one of them (the cider race wants Apple Bloom).

const WantIt := preload("res://world/want_it.gd")


class FakeStory extends RefCounted:
	var flags := {}
	func has_flag(f: Variant) -> bool: return flags.has(str(f))
	func set_flag(f: Variant) -> void: flags[str(f)] = true
	func get_var(_k: Variant, d: Variant = null) -> Variant: return d
	func set_var(_k: Variant, _v: Variant) -> void: pass


class FakeState extends RefCounted:
	var story := FakeStory.new()


class FakeRanch extends Node3D:
	var _game_state := FakeState.new()


func test_over_while_they_wait_they_go() -> void:
	var ranch: FakeRanch = add_child_autofree(FakeRanch.new())
	var you := CharacterBody3D.new()
	ranch.add_child(you)
	var w: Node3D = WantIt.new()
	ranch.add_child(w)
	w.call("setup", ranch, you, func(_x: float, _z: float) -> float: return 0.0)
	w.call("_new_root")
	w.set("state", WantIt.WAIT)
	var kid := Node3D.new()
	(w.get("_root") as Node3D).add_child(kid)
	ranch._game_state.story.set_flag("lz_met")
	ranch._game_state.story.set_flag("lz_done")
	assert_true(w.call("done"))
	w.call("tick", 1, 14)
	await wait_physics_frames(3)
	assert_eq(int(w.get("state")), WantIt.CLOSED)
	assert_false(is_instance_valid(kid), "nopony is left standing there")
