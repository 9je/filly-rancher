extends GutTest
## The owner, 2026-12-26: "Apple bloom is invisible in her game" and, of Applejack's, "Apple bloom in way".
## Whoever's game is on is the one of her you see, whatever story stands up another; and nopony else is on its ground.
const PonyScene := preload("res://actors/pony/pony.tscn")
const CharGames := preload("res://char_games/registry.gd")
const EncountersScript := preload("res://actors/player/encounters.gd")
const HuntScript := preload("res://actors/player/hunt.gd")
const DT := 1.0 / 30.0

class World extends Node3D:
	func height_at(_x: float, _z: float) -> float:
		return 0.0
	func tree_near(_p: Vector3, _r: float) -> Vector3:
		return Vector3.INF


var w: World
var you: CharacterBody3D


func before_each() -> void:
	w = World.new()
	add_child_autofree(w)
	you = CharacterBody3D.new()
	w.add_child(you)
	you.global_position = Vector3(0, 0, 4)
	PonyTraits.night = true  # (Twilight and Night Light read till dusk.)


func after_each() -> void:
	PonyTraits.night = false


func _pony(id: String, at: Vector3) -> Pony:
	var p: Pony = PonyScene.instantiate()
	p.position = at
	w.add_child(p)
	p.setup(load("res://data/ponies/%s.tres" % id))
	return p


func _her_game(her: Pony, id: StringName) -> Node3D:
	var g := CharGames.make(id)
	g.set(&"pony", her)
	g.set(&"player", you)
	g.set(&"world", w)
	w.add_child(g)
	g.call("begin")
	for i in 400:
		g.call("_process_game", DT, 4.0)
		if bool(g.get(&"_show_live")):
			break
		if i > 60:
			await wait_physics_frames(1)  # (She walks to her things first.)
	return g


func _ids() -> Array:
	return Array(ResourceLoader.list_directory("res://char_games")).filter(func(f: String) -> bool: return f.ends_with(".gd")) \
		.map(func(f: String) -> String: return f.trim_suffix(".gd")).filter(func(id: String) -> bool:
			return ResourceLoader.exists("res://data/ponies/%s.tres" % id) and CharGames.has_game(StringName(id)))


func test_every_pony_is_there_in_her_own_game() -> void:
	var ids := _ids()
	assert_gt(ids.size(), 35)
	for id: String in ids:
		var her := _pony(id, Vector3(0, 0, -2))
		var g: Node3D = await _her_game(her, StringName(id))
		assert_true(bool(g.get(&"_show_live")), id + ": her show is on")
		assert_true(StageActor.out_there(get_tree(), StringName(id)), id + ": a story of hers waits")
		# One that did not wait, and one that puts her away by hand.
		var other := StageActor.new()
		other.id = StringName(id)
		other.body = Node3D.new()
		other.add_child(other.body)
		w.add_child(other)
		other.only_one()
		StageActor.put_away(her)
		StageActor.one_each(get_tree(), you.global_position, false)
		assert_ne(her.process_mode, Node.PROCESS_MODE_DISABLED, id + ": she is not put away in the middle of it")
		assert_false(her.has_meta(StageActor.AWAY), id)
		assert_false(other.body.visible, id + ": it is the other who waits")
		g.free()
		StageActor.one_each(get_tree(), you.global_position, false)
		assert_false(StageActor.at_her_game(her), id + ": and it is over")
		other.free()
		StageActor.one_each(get_tree(), you.global_position, false)
		assert_true(her.process_mode != Node.PROCESS_MODE_DISABLED, id + ": she is back")
		her.free()


## YOU WALK OFF IN THE MIDDLE OF HER SHOW, AND THE PICTURE COMES WITH YOU (Q16, played 2027-01-02). The show waits for you to come
## back, and its camera waited too: 25 s of Carrot Top from 26 m off, and no button by anypony you stood beside.
func test_her_camera_lets_go_of_you_when_you_walk_off() -> void:
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.global_position = Vector3(0, 2, 9)
	cam.make_current()
	var her := _pony("carrottop", Vector3(0, 0, -2))
	var g := CharGames.make(&"carrottop")
	for k: Array in [[&"pony", her], [&"player", you], [&"world", w], [&"rig", Node3D.new()]]:
		g.set(k[0], k[1])
	w.add_child(g.get(&"rig"))
	w.add_child(g)
	g.call("begin")
	for i in 400:
		g.call("_process_game", DT, 4.0)
		if g.get(&"_lens") != null and bool(g.get(&"_show_live")) and i > 60:
			break
		if i > 60:
			await wait_physics_frames(1)
	assert_not_null(g.get(&"_lens"), "her show has the picture")
	you.global_position = Vector3(40, 0, 4)
	assert_true(g.call("far_from_it"))
	for i in 60:
		g.call("_process_game", DT, 42.0)
	assert_null(g.get(&"_lens"), "and lets go of it")
	assert_true(cam.current, "yours again")
	assert_eq(g.get(&"phase"), &"show", "the show itself waits for you")


## Her game never begins for one who is not there to be seen.
func test_nopony_hidden_begins_a_game() -> void:
	var hunt: Node = HuntScript.new()
	w.add_child(hunt)
	hunt.set_physics_process(false)
	var her := _pony("applebloom", Vector3(0, 0, -2))
	hunt.set("player", you)
	hunt.get("encounters").world = w
	hunt.set("ponies", func() -> Array: return [her])
	StageActor.put_away(her)
	hunt.call("tick", {}, DT)
	assert_false(hunt.get("encounters").active(her))
	StageActor.bring_back(her)
	hunt.call("tick", {}, DT)
	assert_true(hunt.get("encounters").active(her), "back, she waves you over")


func test_nopony_stands_in_a_game_that_is_on() -> void:
	var enc: Encounters = EncountersScript.new()
	w.add_child(enc)
	enc.set_physics_process(false)
	enc.player = you
	var aj := _pony("applejack", Vector3(0, 0, -2))
	var g: Node3D = await _her_game(aj, &"applejack")
	enc._games[aj.get_instance_id()] = g
	var mid: Vector3 = g.get(&"_arena_c")
	var bloom := _pony("applebloom", mid + Vector3(2, 0, 1))
	var hers := CharGames.make(&"applebloom")
	hers.set(&"pony", bloom)
	hers.set(&"player", you)
	hers.set(&"world", w)
	w.add_child(hers)
	enc._games[bloom.get_instance_id()] = hers
	var far := _pony("lyra", mid + Vector3(20, 0, 0))
	var led := _pony("bonbon", mid + Vector3(-1, 0, 0))
	led.state = Pony.State.FOLLOW
	var spot := mid + Vector3(-2, 0, 0)
	var pinned := _pony("rarity", spot)
	pinned.set_meta(&"pinned", true)
	enc._keep_clear(1.0)
	assert_false(enc.active(bloom), "her tree and her crate are put away")
	assert_true(enc.active(aj))
	assert_true(bloom.is_dashing(), "and off she goes")
	assert_gt(Vector2(bloom._dash_point.x - mid.x, bloom._dash_point.z - mid.z).length(), 9.0, "right off the ground of it")
	assert_false(far.is_dashing())
	assert_false(led.is_dashing(), "one you lead stays with you")
	assert_true(pinned.is_dashing())
	enc._char_end(aj)
	enc._keep_clear(1.0)
	assert_eq(pinned._dash_point, spot, "who keeps a spot goes back to it")
