extends GutTest
## rule_overlap.gd sees two in one another and two of one pony, and leaves alone two who stand by each other or are meant to touch.

const Watch := preload("res://systems/watch/watch.gd")
const Bodies := preload("res://systems/watch/pony_bodies.gd")


class Farm:
	extends Node3D
	var boot_done := true
	var player: CharacterBody3D = null
	var _world: Object = null
	func blocking_menu() -> String: return ""
	func at_a_game() -> bool: return false


var _w: Node


func _farm() -> Node3D:
	var f := Farm.new()
	add_child_autofree(f)
	f.player = CharacterBody3D.new()
	f.add_child(f.player)
	f.player.position = Vector3(6, 0, 0)
	_w = Watch.new()
	_w.set("ranch", f)
	f.add_child(_w)
	_w.set_process(false)
	# (Its own rule only: the others ask things of a ranch that this farm is not.)
	_w.rules.clear()
	_w._wait.clear()
	_w.add_rule((load("res://systems/watch/rule_overlap.gd") as GDScript).new())
	return f


func _pony(f: Node3D, id: String, at: Vector3, yaw := 0.0) -> Pony:
	var p: Pony = (load("res://actors/pony/pony.tscn") as PackedScene).instantiate()
	p.setup(load("res://data/ponies/%s.tres" % id))
	f.add_child(p)
	p.set_physics_process(false)
	p.position = at
	p.visuals.rotation.y = yaw
	return p


func _bad(secs := 1.5) -> int:
	await wait_process_frames(2)
	for i in int(secs * 60.0):
		_w.call("_process", 1.0 / 60.0)
	return int(_w.count.overlap)


func test_two_in_one_another() -> void:
	var f := _farm()
	_pony(f, "octavia", Vector3.ZERO)
	_pony(f, "lyra", Vector3(0.2, 0, 0.3), 1.2)
	assert_eq(await _bad(), 1)


func test_not_for_a_moment_only() -> void:
	var f := _farm()
	_pony(f, "octavia", Vector3.ZERO)
	_pony(f, "lyra", Vector3(0.2, 0, 0.3), 1.2)
	assert_eq(await _bad(0.4), 0)


func test_side_by_side_and_nose_to_nose_is_well() -> void:
	var f := _farm()
	_pony(f, "octavia", Vector3.ZERO)
	_pony(f, "lyra", Vector3(0.75, 0, 0))
	_pony(f, "bonbon", Vector3(0, 0, -2.0), PI)
	assert_eq(await _bad(), 0)


func test_a_hug_says_so() -> void:
	var f := _farm()
	var a := _pony(f, "octavia", Vector3.ZERO)
	var b := _pony(f, "lyra", Vector3(0.3, 0, 0.1))
	a.set_meta(Bodies.MEANT, b)
	assert_eq(await _bad(), 0)


func test_two_of_one_pony() -> void:
	var f := _farm()
	_pony(f, "octavia", Vector3.ZERO)
	var b := _pony(f, "octavia", Vector3(-20, 0, 0))
	assert_eq(await _bad(), 1)
	b.hide()
	assert_eq(int(_w.count.overlap), 1)


func test_drifters_may_look_alike() -> void:
	var f := _farm()
	for i in 2:
		var p := _pony(f, "octavia", Vector3(i * 5.0, 0, 0))
		p.set_stock(PonyGenerator.generate(5).to_dict())
	assert_eq(await _bad(), 0)


## A TOWNSPONY PAINTED ON SOMEBODY'S BODY IS NOT THAT SOMEBODY, nor are two of the stock ponies one pony: most of the "two of X" lines.
func test_a_painted_body_does_not_carry_its_donors_name() -> void:
	var body := PonyVisuals.build(load("res://data/ponies/cheerilee.tres"))
	add_child_autofree(body)
	var o := Bodies.one(body)
	assert_eq(Bodies.name_of(o), &"cheerilee", "herself, set down as she is")
	var look := PonyLook.new()
	look.donor = &"cheerilee"
	PonyPaint.apply(body, look)
	assert_eq(Bodies.name_of(o), &"", "painted, she is somepony else")
	for id in ["octavia", "twilight", "kerfuffle"]:
		var dir := "hidden" if id == "kerfuffle" else "ponies"
		var one := PonyVisuals.build(load("res://data/%s/%s.tres" % [dir, id]))
		add_child_autofree(one)
		assert_eq(Bodies.name_of(Bodies.one(one)), StringName(id), "in her own look she is herself")
	var stock := PonyVisuals.build(load("res://data/hidden/stock_bold.tres"))
	add_child_autofree(stock)
	assert_eq(Bodies.name_of(Bodies.one(stock)), &"", "one of the crowd")
