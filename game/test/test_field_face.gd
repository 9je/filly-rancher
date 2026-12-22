extends GutTest
## Ponies near you wear the cutscenes' faces out in the valley (Pony._field_face).
const PONY := preload("res://actors/pony/pony.tscn")


func _pony(id: String, at: Vector3) -> Node3D:
	var p: Node3D = PONY.instantiate()
	p.call("setup", load("res://data/ponies/%s.tres" % id))
	add_child_autofree(p)
	p.global_position = at
	return p


func test_near_wears_it_far_drops_it() -> void:
	var you := Node3D.new()
	add_child_autofree(you)
	var p := _pony("pinkiepie", Vector3(3, 0, 0))
	p.set("_player", you)
	p.set("detail", 0)
	p.call("show_face", &"grin", 5.0)
	var a: PonyActing = p.get("_acting")
	assert_not_null(a, "near you she has a real face")
	assert_eq(a.face_name, &"grin")
	p.call("play_action", &"hop")
	assert_eq(a.face_name, &"grin", "a hop does not take a face that was asked for")
	p.call("show_face", &"grin", 0.0)
	p.call("play_action", &"sad")
	assert_eq(a.face_name, &"sad", "an action brings its own")
	you.global_position = Vector3(40, 0, 0)
	p.call("_update_mood")
	assert_null(p.get("_acting"), "far off she puts it away")


func test_every_action_and_mood_names_a_face() -> void:
	var consts: Dictionary = (load("res://actors/pony/pony.gd") as GDScript).get_script_constant_map()
	for m: String in ["ACTION_FACES", "MOOD_FACES"]:
		for f: StringName in (consts[m] as Dictionary).values():
			assert_true(PonyActing.FACES.has(f), "%s: %s" % [m, f])
