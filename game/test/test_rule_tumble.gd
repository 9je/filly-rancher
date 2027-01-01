extends GutTest
## The watch's rule for Tumble (systems/watch/rule_tumble.gd): each wrong thing made to happen and said, and an ordinary
## walk beside you not.

const Watch := preload("res://systems/watch/watch.gd")
const Rule := preload("res://systems/watch/rule_tumble.gd")
const Interaction := preload("res://world/interaction.gd")


class Hud:
	extends Node
	var card := ""
	func prompt_text() -> String: return card


class Folk:
	extends Node
	var t: Node3D
	func npc(_id: StringName) -> Node3D: return t
	func is_talking() -> bool: return false
	func _display_name(_id: StringName) -> String: return "Tumble"


class Farm:
	extends Node3D
	var boot_done := true
	var player: CharacterBody3D = null
	var _world: Object = null
	var people: Node
	var hunt: Object = null
	var act3: Object = null
	var _on_offer := {}
	var others: Array[Dictionary] = []
	var menu := ""
	func blocking_menu() -> String: return menu
	func at_a_game() -> bool: return hunt != null
	func interaction_candidates() -> Array[Dictionary]: return others


class FakeGames:
	extends RefCounted
	var _games := {}


class FakeHunt:
	extends RefCounted
	var encounters := FakeGames.new()


class Game:
	extends Node3D
	var phase := &"play"
	var won := false
	var pony: Node3D
	var _arena_c := Vector3.ZERO
	func arena_size() -> float: return 6.0
	func waiting() -> bool: return false


var farm: Farm
var tumble: Node3D
var hud: Hud
var w: Node
var cam: Camera3D


func before_each() -> void:
	farm = Farm.new()
	farm.player = CharacterBody3D.new()
	farm.add_child(farm.player)
	hud = Hud.new()
	hud.name = "HUD"
	farm.add_child(hud)
	tumble = Node3D.new()
	farm.add_child(tumble)
	var folk := Folk.new()
	folk.t = tumble
	farm.people = folk
	farm.add_child(folk)
	cam = Camera3D.new()
	farm.add_child(cam)
	add_child_autofree(farm)
	cam.position = Vector3(0, 2, 6)
	cam.make_current()
	tumble.position = Vector3(2.5, 0, 0)
	w = Watch.new()
	w.set("ranch", farm)
	farm.add_child(w)
	w.set_process(false)
	(w.get("rules") as Array).clear()
	w.call("add_rule", Rule.new())


## `step`: called before each look.
func _run(secs: float, step := Callable()) -> void:
	for i in int(secs * 60.0):
		await get_tree().physics_frame
		if step.is_valid():
			step.call()
		w.call("_process", 1.0 / 60.0)


func _said() -> Array:
	return (w.get("_open") as Dictionary).keys().filter(func(k: Array) -> bool: return bool(w.get("_open")[k].told)).map(func(k: Array) -> String: return k[1])


func test_beside_you_and_running_after_you_nothing_is_said() -> void:
	await _run(1.0)
	await _run(1.5, func() -> void:
		farm.player.position.z -= 10.0 / 60.0
		cam.position.z -= 10.0 / 60.0
		tumble.position.z -= 9.0 / 60.0)
	assert_eq(_said(), [])


func test_a_jump_to_beside_you() -> void:
	tumble.position = Vector3(0, 0, 30)
	await _run(0.2)
	tumble.position = Vector3(1.5, 0, 0)
	await _run(0.1)
	assert_eq(_said(), ["Tumble jumped to beside you"])


func test_a_jump_into_you() -> void:
	tumble.position = Vector3(0, 0, 30)
	await _run(0.2)
	tumble.position = Vector3(0.1, 0, 0)
	await _run(0.1)
	assert_eq(_said(), ["Tumble jumped into you"])
	await _run(1.0)
	assert_has(_said(), "Tumble stands in you")


func test_a_jump_in_the_picture_and_one_behind_it() -> void:
	tumble.position = Vector3(0, 0, 30)
	await _run(0.2)
	tumble.position = Vector3(4, 0, 22)
	await _run(0.1)
	assert_eq(_said(), [], "behind the lens and far off nobody sees it")
	tumble.position = Vector3(1, 0, -9)
	await _run(0.1)
	assert_eq(_said(), ["Tumble jumped where you see it"])


func test_running_at_you() -> void:
	tumble.position = Vector3(0, 0, -5)
	await _run(0.6, func() -> void: tumble.position.z = minf(-0.7, tumble.position.z + 9.0 / 60.0))
	assert_eq(_said(), ["Tumble runs at you"])


func test_e_is_not_hers_with_something_nearer() -> void:
	farm._on_offer = Interaction.candidate(Interaction.Kind.TALK, 2.5, "Tumble")
	hud.card = "E: talk to Tumble"
	tumble.position = Vector3(1.8, 0, -1.8)
	await _run(1.0)
	assert_eq(_said(), [], "nothing else about")
	farm.others = [Interaction.candidate(Interaction.Kind.MAILBOX, 1.2)] as Array[Dictionary]
	await _run(1.0)
	assert_eq(_said(), ["Tumble has E and something else is nearer"])


func test_a_card_that_says_her_name_for_nothing() -> void:
	hud.card = "E: talk to Tumble"
	tumble.position = Vector3(1.8, 0, 9)
	await _run(0.5)
	var said := _said()
	assert_has(said, "the card says Tumble and E does nothing")
	assert_has(said, "the card says Tumble and she is out of the picture")


func test_between_the_lens_and_you() -> void:
	tumble.position = Vector3(0, 0, 2)
	await _run(0.8)
	assert_eq(_said(), [])
	await _run(0.5)
	assert_eq(_said(), ["Tumble between the lens and you"])


## A menu lies over the picture: who stands where behind it is nobody's business. (A talk is no menu.)
func test_under_a_menu_she_is_in_nobodys_way() -> void:
	tumble.position = Vector3(0, 0, 2)
	farm.menu = "PauseMenu"
	await _run(1.5)
	assert_eq(_said(), [])
	farm.menu = "talk"
	await _run(1.3)
	assert_eq(_said(), ["Tumble between the lens and you"])


func test_on_the_ground_of_a_game() -> void:
	var g := Game.new()
	g.pony = tumble
	farm.add_child(g)
	farm.hunt = FakeHunt.new()
	farm.hunt.encounters._games[1] = g
	tumble.position = Vector3(8, 0, 0)
	await _run(2.0)
	assert_eq(_said(), [], "at its edge she may watch")
	tumble.position = Vector3(5.8, 0, -0.2)
	for i in 30:
		tumble.position.x = 8.0 - i * 0.1
		await _run(0.02)
	await _run(2.0)
	assert_eq(_said(), ["Tumble on the ground of a game"])
