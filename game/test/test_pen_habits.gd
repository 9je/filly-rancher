extends GutTest
## WHAT THEY DO AT HOME (world/pen_habits.gd): every pony you can keep has something of her own, made of things that exist, and
## when she is wanted she is let go of at once.

const Habits := preload("res://world/pen_habits.gd")
const GameProps := preload("res://world/game_props.gd")


class FakePony extends Node3D:
	var scene_hold := false
	var posed := false
	var scene_pose: StringName = &""
	var pen_patch := Vector3.INF
	var visuals := Node3D.new()
	var held := false
	var acts := 0
	var data := {"id": &"applejack"}
	func _ready() -> void: add_child(visuals)
	func get_data() -> Variant: return data
	func is_held() -> bool: return held
	func is_following() -> bool: return false
	func is_leaving() -> bool: return false
	func wander_to(_p: Vector3) -> void: pass
	func face(_d: Vector3) -> void: pass
	func play_action(_c: StringName) -> bool:
		acts += 1
		return true


class Inst extends RefCounted:
	var uid: StringName


class FakePen extends Node3D:
	var them := {}
	func ponies() -> Array: 
		return them.keys().map(func(k: StringName) -> Inst:
			var i := Inst.new()
			i.uid = k
			return i)
	func body_for(uid: StringName) -> Node3D: return them[uid]


class FakeSlot extends Node:
	var pen: Node3D
	func get_built() -> Node3D: return pen


class FakeRanch extends Node3D:
	var slot := FakeSlot.new()
	func _plot_slots() -> Array: return [slot]
	func _exit_tree() -> void: slot.free()


var ranch: FakeRanch
var pen: FakePen
var h: Node3D
var you: Node3D


func before_each() -> void:
	ranch = add_child_autofree(FakeRanch.new())
	pen = FakePen.new()
	ranch.add_child(pen)
	ranch.slot.pen = pen
	you = Node3D.new()
	ranch.add_child(you)
	you.global_position = Vector3(0, 0, 8)
	h = Habits.new()
	ranch.add_child(h)
	h.call("setup", ranch, you)
	h.set_process(false)
	h.call("tick", 1, 1)


func _put(id: StringName, at: Vector3) -> FakePony:
	var p := FakePony.new()
	p.data = {"id": id}
	pen.add_child(p)
	p.global_position = at
	p.pen_patch = at
	pen.them[id] = p
	return p


func _run(secs: float) -> void:
	for i in int(secs * 20.0):
		h.call("_process", 0.05)
		if i % 20 == 0:
			await get_tree().process_frame


func test_every_pony_there_is_has_one() -> void:
	for f in DirAccess.get_files_at("res://data/ponies"):
		var id := StringName(f.get_basename().replace(".tres", ""))
		if f.ends_with(".tres") and id != &"lightningdust":
			assert_true(Habits.has(id), "%s has nothing of her own" % id)


func test_every_thing_exists() -> void:
	for id: StringName in Habits.OF:
		var prop: StringName = Habits.OF[id][0]
		if prop != &"":
			assert_true(ResourceLoader.exists("res://assets/models/games/%s.glb" % prop), "%s: %s" % [id, prop])


func test_each_of_them_can_be_done_and_put_away() -> void:
	for id: StringName in Habits.OF:
		if id in [&"octavia", &"lyra"]:
			continue  # (Those take a real body: pen_habits_book.gd.)
		var p := _put(id, Vector3(2.0, 0, 0))
		h.call("begin", p, pen)
		await _run(3.0)
		assert_true(p.scene_hold, "%s is at it" % id)
		h.call("end_all")
		assert_false(p.scene_hold)
		pen.them.clear()
		p.queue_free()


func test_two_in_a_pen_at_most_and_friends_together() -> void:
	_put(&"applejack", Vector3(2, 0, 0))
	_put(&"twilight", Vector3(-2, 0, 0))
	_put(&"moondancer", Vector3(0, 0, 2))
	h.get("_again")[pen.them[&"applejack"].get_instance_id()] = 0.5
	await _run(1.0)
	var ids: Array = (h.get("at_it") as Array).map(func(d: Dictionary) -> StringName: return d.id)
	assert_eq(ids.size(), 2)
	assert_true(ids.has(&"twilight") and ids.has(&"moondancer"), str(ids))


func test_lifted_she_is_let_go_of_at_once() -> void:
	var p := _put(&"maudpie", Vector3(2, 0, 0))
	h.call("begin", p, pen)
	await _run(1.0)
	assert_true(p.scene_hold)
	p.held = true
	h.call("_process", 0.05)
	assert_false(p.scene_hold)
	assert_eq(p.scene_pose, &"")


func test_nopony_does_it_at_night_or_with_you_far_off() -> void:
	var p := _put(&"maudpie", Vector3(2, 0, 0))
	you.global_position = Vector3(0, 0, 60)
	await _run(2.0)
	assert_false(p.scene_hold)
	you.global_position = Vector3(0, 0, 8)
	h.call("tick", 3, 1)
	await _run(2.0)
	assert_false(p.scene_hold)
