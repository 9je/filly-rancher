extends GutTest
## SOMEPONY OUT OF THE PICTURE (encounters/stage_actor.gd): all of her or none, and always back again.
## Owner, 2026-12-24: "a Pinkie cutscene where her body was gone, and some other things that was gone".


class Body extends Npc:
	func _ready() -> void:
		pass
	func _physics_process(_d: float) -> void:
		pass


func _pony(at: Vector3) -> Npc:
	var n := Body.new()
	add_child_autofree(n)
	n.global_position = at
	for part: Array in [["body", 0.5], ["mane", 2.6]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.6, 0.6, 0.6)
		m.mesh = b
		m.name = part[0]
		n.add_child(m)
		m.position.y = part[1]
	return n


func test_a_pony_in_the_way_goes_whole() -> void:
	var n := _pony(Vector3(0, 0, 5))
	var hidden := StageActor.clear_view(self, [Vector3(0, 0.5, 10)], Vector3(0, 0.5, 0), [], 0.1)
	assert_false(n.visible, "she is away")
	for part in ["body", "mane"]:
		assert_true((n.get_node(part) as Node3D).visible, "%s is still on her" % part)
	StageActor.restore_set(hidden)
	assert_true(n.visible)
	assert_eq(n.process_mode, Node.PROCESS_MODE_INHERIT)


func test_who_the_camera_looks_at_stays() -> void:
	var n := _pony(Vector3(0, 0, 0.6))
	StageActor.restore_set(StageActor.clear_view(self, [Vector3(0, 0.5, 10)], Vector3(0, 0.5, 0), [], 0.1))
	var hidden := StageActor.clear_view(self, [Vector3(0, 0.5, 10)], Vector3(0, 0.5, 0), [], 0.1)
	assert_true(n.visible)
	assert_true((n.get_node(^"body") as Node3D).visible)
	StageActor.restore_set(hidden)


func test_a_story_that_puts_her_away_during_a_film_gives_her_back() -> void:
	var n := _pony(Vector3.ZERO)
	var film := StageActor.clear_set(self, Vector3.ZERO, 5.0)
	StageActor.put_away(n)
	StageActor.restore_set(film)
	assert_false(n.visible, "the story still has her")
	StageActor.bring_back(n)
	assert_true(n.visible, "and then she is back")
	assert_eq(n.process_mode, Node.PROCESS_MODE_INHERIT)


func test_the_other_way_round() -> void:
	var n := _pony(Vector3.ZERO)
	var film := StageActor.clear_set(self, Vector3.ZERO, 5.0)
	StageActor.put_away(n)
	StageActor.bring_back(n)
	assert_false(n.visible, "the film still has her")
	StageActor.restore_set(film)
	assert_true(n.visible)


func test_shown_by_somepony_else_she_is_not_lost() -> void:
	var n := _pony(Vector3.ZERO)
	StageActor.put_away(n)
	n.visible = true
	StageActor.put_away(n)
	assert_false(n.visible)
	StageActor.bring_back(n)
	assert_true(n.visible)


func test_a_scene_that_ended_early_is_put_back() -> void:
	var n := _pony(Vector3.ZERO)
	var film := StageActor.clear_set(self, Vector3.ZERO, 5.0)
	StageActor.mind_the_set(true, 60.0)
	assert_false(n.visible, "the film is on")
	StageActor.mind_the_set(false, 1.0)
	assert_false(n.visible, "between two shots")
	StageActor.mind_the_set(false, StageActor.FORGOTTEN)
	assert_true(n.visible)
	StageActor.restore_set(film)
	assert_true(n.visible, "asked twice")


func test_every_story_puts_her_away_the_same_way() -> void:
	for f in DirAccess.get_files_at("res://world"):
		if f.ends_with(".gd"):
			var s := FileAccess.get_file_as_string("res://world/" + f)
			assert_false(s.contains("_doubles.append([p, p.visible"), f)


## A pony in a pen, as far as only_one() asks.
class Penned extends Pony:
	var data_ := PonyData.new()
	func _init() -> void:
		for part: Node in [Node3D.new(), Area3D.new()]:
			part.name = "Visuals" if get_child_count() == 0 else "DetectionArea"
			add_child(part)
	func _ready() -> void:
		add_to_group(&"pony_body")
	func _physics_process(_d: float) -> void:
		pass
	func _process(_d: float) -> void:
		pass
	func get_data() -> PonyData:
		return data_
	func is_stock() -> bool:
		return false


func test_there_is_one_of_her() -> void:
	var hers := Penned.new()
	hers.data_.id = &"pinkiepie"
	add_child_autofree(hers)
	var other := Penned.new()
	other.data_.id = &"lyra"
	add_child_autofree(other)
	var a := StageActor.new()
	a.id = &"pinkiepie"
	add_child(a)
	a.only_one()
	assert_false(hers.visible, "she is at the oven, not in her pen")
	assert_true(other.visible)
	assert_true(StageActor.out_there(get_tree(), &"pinkiepie"))
	assert_false(StageActor.out_there(get_tree(), &"lyra"))
	a.queue_free()
	await wait_physics_frames(2)
	assert_true(hers.visible, "and home again")
	assert_false(StageActor.out_there(get_tree(), &"pinkiepie"))
