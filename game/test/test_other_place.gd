extends GutTest
## systems/clear_shot.gd other_place(): the lens goes round a piece of the set for a face, and only then.
const ClearShotScript := preload("res://systems/clear_shot.gd")
var place: Node3D


func before_each() -> void:
	place = add_child_autofree(Node3D.new())


func _her() -> StageActor:
	return StageActor.spawn(place, &"pinkiepie", Vector3.ZERO, 180.0)


func _slab(at: Vector3, size := Vector3(0.9, 2.4, 0.1)) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	(m.mesh as BoxMesh).size = size
	place.add_child(m)
	m.global_position = at
	return m


func _ask(cam: Vector3, look: Vector3) -> Dictionary:
	return ClearShotScript.new(get_tree()).other_place([cam, cam, cam], [look])


func test_a_clear_shot_is_left_alone() -> void:
	var f := _her().face_point()
	_slab(f + Vector3(2.0, 0, 1.0))
	assert_eq(_ask(f + Vector3(0, 0.2, 4.0), f), {})


func test_a_slab_before_her_face_is_gone_round() -> void:
	var f := _her().face_point()
	_slab(f + Vector3(0, 0, 2.0))
	var cam := f + Vector3(0, 0.2, 4.0)
	var way := _ask(cam, f)
	assert_ne(way, {})
	if way.is_empty():
		return
	var to := ClearShotScript.placed(cam, f, way)
	assert_eq(_ask(to, f), {}, "and from there she is seen")
	assert_almost_eq(Vector2(to.x - f.x, to.z - f.z).length(), 4.0, 0.01, "no nearer, when it need not be")


func test_a_shot_of_a_thing_is_left_alone() -> void:
	_her()
	_slab(Vector3(6, 1, 2.0))
	assert_eq(_ask(Vector3(6, 1, 4), Vector3(6, 1, 0)), {})


func test_walled_in_it_stays_where_it_was_put() -> void:
	var f := _her().face_point()
	_slab(f, Vector3(3.0, 5.0, 3.0))
	assert_eq(_ask(f + Vector3(0, 0.2, 4.0), f), {})


func test_a_cave_she_is_in_is_gone_round_too() -> void:
	var f := _her().face_point()
	var c := ClearShotScript.new(get_tree())
	var rock := _slab(f + Vector3(0, 0, 2.0))
	var cam := f + Vector3(0, 0.2, 4.0)
	c._around = cam
	c._when = Engine.get_process_frames()
	c._set = [[AABB(f - Vector3(5, 5, 5), Vector3(10, 10, 10)), rock, -1]]
	assert_ne(c.other_place([cam, cam, cam], [f]), {})
	c._set = [[AABB(f + Vector3(-0.5, -1, 1.9), Vector3(1, 2.4, 0.2)), rock, -1]]
	assert_eq(c.other_place([cam, cam, cam], [f]), {}, "a post steps out by itself")


## The Mayor at her window was taken out of the picture of her window. One of the town's in the same place does go.
func test_whom_a_scene_stood_there_stays_in_its_picture() -> void:
	for own: bool in [false, true]:
		var who: Npc = (load("res://encounters/scenes/mayor_intro.gd") as Script).call("make_mayor", self, Vector3(-0.3, 0, 4.0), null)
		autofree(who)
		who.set_physics_process(false)
		who.global_position = Vector3(-0.3, 0, 4.0)
		if not own:
			who.add_to_group(Npc.GROUP)
		await wait_process_frames(2)
		var clear: RefCounted = (load("res://systems/clear_shot.gd") as Script).new(get_tree())
		clear.call("begin", [Vector3(0, 1.0, 8.0)], [Vector3(0, 1.0, 0)], true)
		assert_eq(who.visible, own, "stood there by the scene: %s" % own)
		clear.call("restore")
		assert_true(who.visible, "back after the shot")
		who.remove_from_group(Npc.GROUP)
		remove_child(who)
